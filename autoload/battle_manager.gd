extends Node

## 战斗调度（单例）。
## 职责：
##   1. 在进入战斗前做“战力判定”：优势达到阈值直接秒杀；
##   2. 否则创建背包乱斗界面，并冻结/解冻玩家；
##   3. 战斗结束后统一发奖励、结算失败惩罚、清理世界怪物。
##
## 世界里的怪物（例如 slime.gd）只需要提供 encounter_id：
##   BattleManager.try_encounter("slime_pack", self, false)

signal battle_started(encounter_id: String)
signal battle_finished(victory: bool, encounter_id: String)
signal battle_escaped(encounter_id: String)

const BATTLE_SCENE_PATH := "res://scenes/battle/battle_brawl.tscn"
const TURNIP_SEED = preload("res://data/items/turnip_seed.tres")
const POTION_HP = preload("res://data/items/potion_hp.tres")

## 我方战力 >= 敌方战力 × 1.5 时直接秒杀。
const INSTANT_KILL_RATIO: float = 1.5

var _active: bool = false
var _cooldown: float = 0.0
var _encounter_id: String = ""
var _monster_node: Node = null
var _battle_ui: CanvasLayer = null


func _process(delta: float) -> void:
	if _cooldown > 0.0:
		_cooldown = max(0.0, _cooldown - delta)


# ================= 对外接口 =================

func is_battle_active() -> bool:
	return _active


## 返回我方/敌方战力比。敌方为 0 时返回一个很大值，避免除零。
func get_power_ratio(encounter_id: String) -> float:
	var enemy_power := BattleContent.encounter_power(encounter_id)
	if enemy_power <= 0:
		return 999.0
	return float(TeamManager.get_team_power()) / float(enemy_power)


func is_instant_kill(encounter_id: String) -> bool:
	return get_power_ratio(encounter_id) >= INSTANT_KILL_RATIO


## 触发一次遭遇。
## source：世界里的怪物节点（可为空，测试用）。
## initiated_by_player：只用于日志/提示文案。
## 返回 true 表示“已经处理”（秒杀或进入战斗）。
func try_encounter(encounter_id: String, source: Node = null, initiated_by_player: bool = true) -> bool:
	if _active or _cooldown > 0.0:
		return false

	if not BattleContent.ENCOUNTERS.has(encounter_id):
		push_warning("BattleManager：未知遭遇 id「%s」" % encounter_id)
		return false

	# 全员重伤时不能开战，先去队伍面板用药或回家休息
	if not TeamManager.can_fight():
		_show_toast("队伍全员重伤\n先回洞天休息，或在队伍面板使用血瓶")
		return false

	# 每次遭遇临时抽取怪物技能池，充能/预览/战斗都用同一套结果
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var rolled_monsters := BattleContent.roll_encounter_monsters(encounter_id, rng)
	var enemy_power := BattleContent.monsters_power(rolled_monsters)
	var team_power := TeamManager.get_team_power()

	if float(team_power) >= float(enemy_power) * INSTANT_KILL_RATIO:
		var rewards := roll_rewards(rolled_monsters)
		_apply_rewards(rewards)
		_kill_monster(source)
		var extra := ""
		if int(rewards.get("seeds", 0)) > 0:
			extra = "，种子 +%d" % int(rewards.get("seeds", 0))
		var who := "你主动出手" if initiated_by_player else "怪物扑了上来"
		_show_toast("⚔️ 战力碾压！%s，%s 被秒杀\n+%d 金币%s" % [who, _encounter_name(encounter_id), int(rewards.get("gold", 0)), extra])
		print("⚔️ [秒杀] %s 我方 %d vs 敌方 %d" % [encounter_id, team_power, enemy_power])
		return true

	print("🚨 [遭遇] %s 我方 %d vs 敌方 %d，进入背包乱斗" % [encounter_id, team_power, enemy_power])
	_start_battle(encounter_id, source, rolled_monsters)
	return true


## 掉落/奖励结算。战斗界面会先拿它显示结果，再由 BattleManager 真正发放。
func roll_rewards(monsters: Array) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.randomize()

	var gold := 0
	var seeds := 0
	var potions := 0

	for monster in monsters:
		if not monster is Dictionary:
			continue
		gold += int(monster.get("gold", 0))
		if rng.randf() < float(monster.get("seed_chance", 0.0)):
			seeds += 1
		if rng.randf() < 0.08:
			potions += 1

	return {"gold": gold, "seeds": seeds, "potions": potions}


# ================= 内部流程 =================

func _start_battle(encounter_id: String, source: Node, monsters: Array) -> void:
	var scene := get_tree().current_scene
	if scene == null:
		push_warning("BattleManager：没有当前场景，无法进入战斗")
		return

	_active = true
	_encounter_id = encounter_id
	_monster_node = source

	var player := _get_player()
	if player and player.has_method("freeze_player"):
		player.freeze_player()

	_battle_ui = CanvasLayer.new()
	_battle_ui.layer = 60
	scene.add_child(_battle_ui)

	var battle_scene = load(BATTLE_SCENE_PATH).instantiate()
	_battle_ui.add_child(battle_scene)
	battle_scene.finished.connect(_on_battle_finished)
	battle_scene.escaped.connect(_on_battle_escaped)
	battle_scene.setup(encounter_id, monsters)

	battle_started.emit(encounter_id)


func _on_battle_finished(victory: bool, rewards: Dictionary) -> void:
	if _battle_ui:
		_battle_ui.queue_free()
		_battle_ui = null

	if victory:
		_apply_rewards(rewards)
		_kill_monster(_monster_node)
	else:
		# HP/MP 已经在战斗结束时写回 TeamManager，这里不再额外扣血
		print("💀 [战败] 队伍重伤，需要休息或使用血瓶")

	var player := _get_player()
	if player and player.has_method("unfreeze_player"):
		player.unfreeze_player()

	var ended_encounter := _encounter_id
	_active = false
	_monster_node = null
	_encounter_id = ""
	# 胜利后怪物已死，短保护即可；战败时玩家还贴着怪，保护期长一点
	_cooldown = 3.0 if victory else 6.0

	battle_finished.emit(victory, ended_encounter)


## 玩家点“逃脱”：关掉战斗界面，不杀怪、不发奖励，给几秒安全期。
func _on_battle_escaped() -> void:
	if _battle_ui:
		_battle_ui.queue_free()
		_battle_ui = null

	var player := _get_player()
	if player and player.has_method("unfreeze_player"):
		player.unfreeze_player()

	var ended_encounter := _encounter_id
	_active = false
	_monster_node = null
	_encounter_id = ""
	_cooldown = 6.0

	_show_toast("已脱离战斗\n怪物仍在，安全期 6 秒")
	battle_escaped.emit(ended_encounter)


func _apply_rewards(rewards: Dictionary) -> void:
	var gold := int(rewards.get("gold", 0))
	var seeds := int(rewards.get("seeds", 0))
	var potions := int(rewards.get("potions", 0))

	if gold > 0:
		PlayerStats.add_gold(gold)
	if seeds > 0:
		InventoryManager.add_item(TURNIP_SEED, seeds)
	if potions > 0:
		InventoryManager.add_item(POTION_HP, potions)


func _kill_monster(source: Node) -> void:
	if not is_instance_valid(source):
		return
	if source.has_method("take_damage"):
		source.take_damage(9999)
	elif not source.is_queued_for_deletion():
		source.queue_free()


func _get_player() -> Node:
	return get_tree().get_first_node_in_group("player")


func _encounter_name(encounter_id: String) -> String:
	var encounter := BattleContent.get_encounter(encounter_id)
	return str(encounter.get("name", encounter_id))


## 屏幕顶部提示条（秒杀、奖励等）。
func _show_toast(text: String) -> void:
	var scene := get_tree().current_scene
	if scene == null:
		return

	var layer := CanvasLayer.new()
	layer.layer = 80
	scene.add_child(layer)

	var panel := PanelContainer.new()
	panel.position = Vector2(120, 62)
	panel.custom_minimum_size = Vector2(400, 0)
	layer.add_child(panel)

	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 13)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	panel.add_child(label)

	var tween := create_tween()
	tween.tween_interval(1.4)
	tween.tween_property(panel, "modulate:a", 0.0, 0.45)
	tween.finished.connect(layer.queue_free)
