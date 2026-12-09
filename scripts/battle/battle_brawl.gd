extends Control

## 背包乱斗战斗界面（场景版）。
## 布局：
##   - 左下：玩家 2 行 × 3 列站位网格，可拖动角色调整
##   - 右下：怪物 4 行 × 5 列站位网格
##   - 左上：玩家 4 名角色状态头像竖排
##   - 右上：怪物 2 列 × 4 行状态头像
##   - 背包/技能栏默认隐藏，点击角色/怪物在详情面板显示
##   - 战斗日志与逃脱按钮在顶栏；日志在结算时也能打开
##
## 战斗逻辑：技能按冷却触发、消耗 MP、HP/MP 持久化。

signal finished(victory: bool, rewards: Dictionary)
signal escaped

const SLOT_SCENE = preload("res://scenes/battle/battle_slot.tscn")
const SKILL_ICON_SCENE = preload("res://scenes/battle/skill_icon.tscn")
const FORMATION_SLOT_SCENE = preload("res://scenes/battle/formation_slot.tscn")
const UNIT_TOKEN_SCENE = preload("res://scenes/battle/unit_token.tscn")
const STATUS_AVATAR_SCENE = preload("res://scenes/battle/status_avatar.tscn")

const BATTLE_TIMEOUT: float = 60.0
const MP_STALL_TIME: float = 1.0
const PLAYER_COLUMNS: int = 3
const MONSTER_COLUMNS: int = 5
const MONSTER_GRID_CELLS: int = 20

enum Phase { PREP, BATTLE, RESULT }

var phase: int = Phase.PREP
var encounter_id: String = ""
var encounter: Dictionary = {}
var monsters: Array[Dictionary] = []
var team_ids: Array[String] = []

var speed: float = 1.0
var team_combatants: Array[Dictionary] = []
var monster_combatants: Array[Dictionary] = []
var combatants: Array[Dictionary] = []

var victory: bool = false
var rewards: Dictionary = {}
var finished_emitted: bool = false
var _escape_emitted: bool = false
var _elapsed: float = 0.0
var _rng := RandomNumberGenerator.new()

# ================= 界面引用 =================
@onready var _title_label: Label = $Margin/Root/TopBar/TitleLabel
@onready var _power_label: Label = $Margin/Root/TopBar/PowerLabel
@onready var _phase_label: Label = $Margin/Root/TopBar/PhaseLabel
@onready var _log_button: Button = $Margin/Root/TopBar/LogButton
@onready var _escape_button: Button = $Margin/Root/TopBar/EscapeButton
@onready var _speed_button: Button = $Margin/Root/TopBar/SpeedButton
@onready var _start_button: Button = $Margin/Root/TopBar/StartButton

@onready var _ally_status: VBoxContainer = $Margin/Root/Stage/AllyStatus
@onready var _enemy_status: GridContainer = $Margin/Root/Stage/EnemyStatus
@onready var _player_grid: GridContainer = $Margin/Root/Stage/PlayerGrid
@onready var _monster_grid: GridContainer = $Margin/Root/Stage/MonsterGrid
@onready var _center_hint: Label = $Margin/Root/Stage/CenterHint

@onready var _detail_panel: PanelContainer = $DetailPanel
@onready var _detail_title: Label = $DetailPanel/Root/TitleRow/DetailTitle
@onready var _detail_close: Button = $DetailPanel/Root/TitleRow/DetailClose
@onready var _detail_info: Label = $DetailPanel/Root/DetailInfo
@onready var _detail_grid: GridContainer = $DetailPanel/Root/DetailGrid
@onready var _detail_skill_label: Label = $DetailPanel/Root/DetailSkillLabel
@onready var _detail_skill_grid: GridContainer = $DetailPanel/Root/DetailSkillGrid
@onready var _detail_auto_equip: Button = $DetailPanel/Root/DetailAutoEquip
@onready var _detail_hint: Label = $DetailPanel/Root/DetailHint

@onready var _log_panel: PanelContainer = $LogPanel
@onready var _log_close: Button = $LogPanel/Root/TitleRow/LogClose
@onready var _log_text: RichTextLabel = $LogPanel/Root/LogText

@onready var _result_dim: ColorRect = $ResultDim
@onready var _result_panel: PanelContainer = $ResultPanel
@onready var _result_label: Label = $ResultPanel/ResultBox/ResultLabel
@onready var _result_back_button: Button = $ResultPanel/ResultBox/ResultBackButton

var _ally_avatars: Dictionary = {}       # character_id -> StatusAvatar
var _enemy_avatars: Dictionary = {}      # monster index -> StatusAvatar
var _player_tokens: Dictionary = {}      # character_id -> UnitToken
var _monster_tokens: Dictionary = {}     # monster index -> UnitToken

var _detail_kind: String = ""
var _detail_character: String = ""
var _detail_monster: int = -1


func _ready() -> void:
	_rng.randomize()
	_start_button.pressed.connect(_on_start_pressed)
	_speed_button.pressed.connect(_on_speed_pressed)
	_log_button.pressed.connect(_on_log_pressed)
	_escape_button.pressed.connect(_on_escape_pressed)
	_log_close.pressed.connect(_hide_log)
	_detail_close.pressed.connect(_hide_detail)
	_detail_auto_equip.pressed.connect(_on_detail_auto_equip)
	_result_back_button.pressed.connect(_on_result_back)

	_log("[color=#9fd6ff]备战：拖动角色调整站位；点击角色/怪物查看背包。[/color]")
	_log("战斗会消耗 MP；MP 不足会停止行动。顶栏可以开日志或逃脱。")
	if encounter_id != "":
		_refresh_all()


func setup(p_encounter_id: String, p_monsters: Array = []) -> void:
	encounter_id = p_encounter_id
	encounter = BattleContent.get_encounter(encounter_id)

	monsters.clear()
	if p_monsters.is_empty():
		monsters = BattleContent.roll_encounter_monsters(encounter_id, _rng)
	else:
		monsters.assign(p_monsters)

	team_ids.clear()
	team_ids.assign(TeamManager.member_ids)
	if is_node_ready():
		_refresh_all()


# ================= 总刷新 =================

func _refresh_all() -> void:
	if encounter_id == "":
		return

	encounter = BattleContent.get_encounter(encounter_id)
	if encounter.is_empty():
		push_warning("BattleBrawl：找不到遭遇「%s」" % encounter_id)
		return

	team_ids.clear()
	team_ids.assign(TeamManager.member_ids)

	_update_top_bar()
	_rebuild_ally_status()
	_rebuild_enemy_status()
	_rebuild_player_grid()
	_rebuild_monster_grid()
	_update_unit_visuals()
	_update_phase_ui()


func _update_top_bar() -> void:
	if encounter.is_empty():
		return
	var team_power := TeamManager.get_team_power()
	var enemy_power := BattleContent.monsters_power(monsters)
	var threshold := int(ceil(float(enemy_power) * BattleManager.INSTANT_KILL_RATIO))
	_title_label.text = "背包乱斗 · %s" % str(encounter.get("name", encounter_id))
	_power_label.text = "我 %d | 敌 %d | 秒 %d" % [team_power, enemy_power, threshold]


func _update_phase_ui() -> void:
	match phase:
		Phase.PREP:
			_phase_label.text = "备战中"
			_center_hint.text = "拖动角色调整站位 · 点击单位查看背包"
		Phase.BATTLE:
			_phase_label.text = "自动战斗中"
			_center_hint.text = "自动战斗 · 点击单位查看背包 · 日志可开关"
		Phase.RESULT:
			_phase_label.text = "战斗结束"
			_center_hint.text = "点击顶栏「日志」查看战斗记录"

	_start_button.visible = phase == Phase.PREP
	_speed_button.visible = phase == Phase.BATTLE
	_escape_button.visible = phase != Phase.RESULT
	_log_button.visible = true
	_result_dim.visible = phase == Phase.RESULT
	_result_panel.visible = phase == Phase.RESULT


# ================= 左上/右上状态头像 =================

func _rebuild_ally_status() -> void:
	_clear_children(_ally_status)
	_ally_avatars.clear()

	for character in BattleContent.get_all_characters():
		var character_id := str(character.get("id", ""))
		var active := TeamManager.member_ids.has(character_id)
		var hp := TeamManager.get_hp(character_id)
		var mp := TeamManager.get_mp(character_id)
		var max_hp := TeamManager.get_max_hp(character_id)
		var max_mp := TeamManager.get_max_mp(character_id)

		var combatant := _find_team_combatant(character_id)
		if not combatant.is_empty():
			hp = int(combatant.hp)
			mp = int(combatant.mp)
			max_hp = int(combatant.max_hp)
			max_mp = int(combatant.max_mp)

		var avatar = STATUS_AVATAR_SCENE.instantiate()
		avatar.custom_minimum_size = Vector2(66, 38)
		_ally_status.add_child(avatar)
		avatar.setup("player", character_id, -1, str(character.get("name", character_id)),
			active, character.get("color", Color.WHITE), hp, max_hp, mp, max_mp)
		avatar.clicked.connect(_on_unit_clicked)
		_ally_avatars[character_id] = avatar


func _rebuild_enemy_status() -> void:
	_clear_children(_enemy_status)
	_enemy_avatars.clear()

	for i in 8:
		if i < monsters.size():
			var monster := monsters[i]
			var hp := int(monster.get("max_hp", 1))
			var mp := int(monster.get("max_mp", 0))
			var max_hp := hp
			var max_mp := mp
			var combatant := _find_monster_combatant(i)
			if not combatant.is_empty():
				hp = int(combatant.hp)
				mp = int(combatant.mp)
				max_hp = int(combatant.max_hp)
				max_mp = int(combatant.max_mp)

			var avatar = STATUS_AVATAR_SCENE.instantiate()
			avatar.custom_minimum_size = Vector2(31, 36)
			_enemy_status.add_child(avatar)
			avatar.setup("monster", "", i, str(monster.get("name", "怪")),
				true, monster.get("color", Color.WHITE), hp, max_hp, mp, max_mp)
			avatar.clicked.connect(_on_unit_clicked)
			_enemy_avatars[i] = avatar
		else:
			var empty := Panel.new()
			empty.custom_minimum_size = Vector2(31, 36)
			empty.modulate = Color(1, 1, 1, 0.25)
			empty.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_enemy_status.add_child(empty)


# ================= 左下玩家站位网格 =================

func _rebuild_player_grid() -> void:
	_clear_children(_player_grid)
	_player_tokens.clear()

	var formation := TeamManager.get_formation()
	for cell in TeamManager.FORMATION_CELLS:
		var slot = FORMATION_SLOT_SCENE.instantiate()
		slot.custom_minimum_size = Vector2(42, 46)
		_player_grid.add_child(slot)
		slot.setup(cell, phase == Phase.PREP)
		slot.character_dropped.connect(_on_character_dropped)

		var character_id := str(formation[cell]) if cell < formation.size() else ""
		if character_id == "":
			continue

		var character := BattleContent.get_character(character_id)
		if character.is_empty():
			continue

		var hp := TeamManager.get_hp(character_id)
		var mp := TeamManager.get_mp(character_id)
		var max_hp := TeamManager.get_max_hp(character_id)
		var max_mp := TeamManager.get_max_mp(character_id)
		var combatant := _find_team_combatant(character_id)
		if not combatant.is_empty():
			hp = int(combatant.hp)
			mp = int(combatant.mp)
			max_hp = int(combatant.max_hp)
			max_mp = int(combatant.max_mp)

		var token = UNIT_TOKEN_SCENE.instantiate()
		token.custom_minimum_size = Vector2(42, 46)
		slot.add_child(token)
		token.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		token.setup("player", character_id, cell, str(character.get("name", character_id)),
			phase == Phase.PREP, character.get("color", Color.WHITE), hp, max_hp, mp, max_mp)
		token.clicked.connect(_on_unit_clicked)
		_player_tokens[character_id] = token


# ================= 右下怪物站位网格 =================

func _rebuild_monster_grid() -> void:
	_clear_children(_monster_grid)
	_monster_tokens.clear()

	for cell in MONSTER_GRID_CELLS:
		var slot = FORMATION_SLOT_SCENE.instantiate()
		slot.custom_minimum_size = Vector2(30, 30)
		_monster_grid.add_child(slot)
		slot.setup(cell, false)

		if cell >= monsters.size():
			continue

		var monster := monsters[cell]
		var hp := int(monster.get("max_hp", 1))
		var mp := int(monster.get("max_mp", 0))
		var max_hp := hp
		var max_mp := mp
		var combatant := _find_monster_combatant(cell)
		if not combatant.is_empty():
			hp = int(combatant.hp)
			mp = int(combatant.mp)
			max_hp = int(combatant.max_hp)
			max_mp = int(combatant.max_mp)

		var token = UNIT_TOKEN_SCENE.instantiate()
		token.custom_minimum_size = Vector2(30, 30)
		slot.add_child(token)
		token.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		token.setup("monster", "", cell, str(monster.get("name", "怪")),
			false, monster.get("color", Color.WHITE), hp, max_hp, mp, max_mp)
		token.clicked.connect(_on_unit_clicked)
		_monster_tokens[cell] = token


func _on_character_dropped(character_id: String, slot_index: int) -> void:
	if phase != Phase.PREP:
		return
	if TeamManager.move_member(character_id, slot_index):
		_rebuild_player_grid()
		_update_unit_visuals()
		if _detail_panel.visible:
			_open_detail("player", character_id, -1)


# ================= HP/MP 显示刷新 =================

func _update_unit_visuals() -> void:
	# 玩家
	for character in BattleContent.get_all_characters():
		var character_id := str(character.get("id", ""))
		var hp := TeamManager.get_hp(character_id)
		var mp := TeamManager.get_mp(character_id)
		var max_hp := TeamManager.get_max_hp(character_id)
		var max_mp := TeamManager.get_max_mp(character_id)
		var combatant := _find_team_combatant(character_id)
		if not combatant.is_empty():
			hp = int(combatant.hp)
			mp = int(combatant.mp)
			max_hp = int(combatant.max_hp)
			max_mp = int(combatant.max_mp)

		var avatar = _ally_avatars.get(character_id)
		if avatar:
			avatar.set_vitals(hp, max_hp, mp, max_mp)

		var token = _player_tokens.get(character_id)
		if token:
			token.set_vitals(hp, max_hp, mp, max_mp)

	# 怪物
	for i in monsters.size():
		var hp := int(monsters[i].get("max_hp", 1))
		var mp := int(monsters[i].get("max_mp", 0))
		var max_hp := hp
		var max_mp := mp
		var combatant := _find_monster_combatant(i)
		if not combatant.is_empty():
			hp = int(combatant.hp)
			mp = int(combatant.mp)
			max_hp = int(combatant.max_hp)
			max_mp = int(combatant.max_mp)

		var avatar = _enemy_avatars.get(i)
		if avatar:
			avatar.set_vitals(hp, max_hp, mp, max_mp)

		var token = _monster_tokens.get(i)
		if token:
			token.set_vitals(hp, max_hp, mp, max_mp)

	# 详情面板打开时同步数值
	if _detail_panel.visible:
		_refresh_detail_info()


# ================= 详情面板 =================

func _on_unit_clicked(kind: String, unit_id: String, index: int) -> void:
	# 再次点击同一个单位 = 关闭详情
	if _detail_panel.visible:
		if kind == "player" and _detail_kind == "player" and _detail_character == unit_id:
			_hide_detail()
			return
		if kind == "monster" and _detail_kind == "monster" and _detail_monster == index:
			_hide_detail()
			return
	_open_detail(kind, unit_id, index)


func _open_detail(kind: String, unit_id: String, index: int) -> void:
	_detail_kind = kind
	_detail_character = unit_id
	_detail_monster = index
	_detail_panel.visible = true

	_clear_children(_detail_grid)
	_clear_children(_detail_skill_grid)

	if kind == "player":
		var character := BattleContent.get_character(unit_id)
		if character.is_empty():
			return
		_detail_title.text = "%s · 战备" % str(character.get("name", unit_id))
		_detail_skill_label.visible = true
		_detail_skill_grid.visible = true
		_detail_auto_equip.visible = phase == Phase.PREP
		_detail_hint.text = "把技能拖进背包；右键格子移除。战斗中为只读。"

		var loadout := TeamManager.get_loadout(unit_id)
		var read_only := phase != Phase.PREP
		for i in TeamManager.BACKPACK_SLOTS:
			var slot = SLOT_SCENE.instantiate()
			_detail_grid.add_child(slot)
			slot.setup(unit_id, i, str(loadout[i]), read_only)
			slot.skill_dropped.connect(_on_detail_skill_dropped)
			slot.skill_removed.connect(_on_detail_skill_removed)

		var skills: Array = character.get("skills", [])
		for skill_id in skills:
			var icon = SKILL_ICON_SCENE.instantiate()
			_detail_skill_grid.add_child(icon)
			icon.setup(unit_id, str(skill_id), loadout.has(str(skill_id)))
			if read_only:
				icon.mouse_filter = Control.MOUSE_FILTER_IGNORE

	else:
		if index < 0 or index >= monsters.size():
			return
		var monster := monsters[index]
		_detail_title.text = "%s %d · 预设背包" % [str(monster.get("name", "怪物")), index + 1]
		_detail_skill_label.visible = false
		_detail_skill_grid.visible = false
		_detail_auto_equip.visible = false
		_detail_hint.text = "固定技能 + 随机技能池抽取结果，只读。"

		var monster_skills: Array = monster.get("skills", [])
		for i in TeamManager.BACKPACK_SLOTS:
			var skill_id := ""
			if i < monster_skills.size():
				skill_id = str(monster_skills[i])
			var slot = SLOT_SCENE.instantiate()
			_detail_grid.add_child(slot)
			slot.setup("", i, skill_id, true)

	_refresh_detail_info()


func _refresh_detail_info() -> void:
	if _detail_kind == "player" and _detail_character != "":
		var character := BattleContent.get_character(_detail_character)
		var hp := TeamManager.get_hp(_detail_character)
		var mp := TeamManager.get_mp(_detail_character)
		var max_hp := TeamManager.get_max_hp(_detail_character)
		var max_mp := TeamManager.get_max_mp(_detail_character)
		var combatant := _find_team_combatant(_detail_character)
		if not combatant.is_empty():
			hp = int(combatant.hp)
			mp = int(combatant.mp)
			max_hp = int(combatant.max_hp)
			max_mp = int(combatant.max_mp)

		var position := TeamManager.get_formation_index(_detail_character) + 1
		_detail_info.text = "%s  HP %d/%d  MP %d/%d\n战力 %d · 站位 %d/6" % [
			str(character.get("title", "")),
			hp, max_hp, mp, max_mp,
			BattleContent.character_power(_detail_character, TeamManager.get_loadout(_detail_character)),
			position,
		]
	elif _detail_kind == "monster" and _detail_monster >= 0 and _detail_monster < monsters.size():
		var monster := monsters[_detail_monster]
		var hp := int(monster.get("max_hp", 1))
		var mp := int(monster.get("max_mp", 0))
		var max_hp := hp
		var max_mp := mp
		var combatant := _find_monster_combatant(_detail_monster)
		if not combatant.is_empty():
			hp = int(combatant.hp)
			mp = int(combatant.mp)
			max_hp = int(combatant.max_hp)
			max_mp = int(combatant.max_mp)
		_detail_info.text = "HP %d/%d  MP %d/%d\n战力 %d · 背包 %d 件" % [
			hp, max_hp, mp, max_mp,
			BattleContent.monster_power(monster),
			(monster.get("skills", []) as Array).size(),
		]


func _hide_detail() -> void:
	_detail_panel.visible = false
	_detail_kind = ""
	_detail_character = ""
	_detail_monster = -1


func _on_detail_skill_dropped(character_id: String, slot_index: int, skill_id: String) -> void:
	if phase != Phase.PREP:
		return
	TeamManager.equip_skill(character_id, slot_index, skill_id)
	_open_detail("player", character_id, -1)
	_update_top_bar()
	_update_unit_visuals()


func _on_detail_skill_removed(character_id: String, slot_index: int) -> void:
	if phase != Phase.PREP:
		return
	TeamManager.clear_slot(character_id, slot_index)
	_open_detail("player", character_id, -1)
	_update_top_bar()
	_update_unit_visuals()


func _on_detail_auto_equip() -> void:
	if phase != Phase.PREP or _detail_kind != "player" or _detail_character == "":
		return
	TeamManager.auto_equip(_detail_character)
	_open_detail("player", _detail_character, -1)
	_update_top_bar()
	_update_unit_visuals()


# ================= 日志 =================

func _on_log_pressed() -> void:
	_log_panel.visible = not _log_panel.visible
	if _log_panel.visible:
		_log_text.scroll_to_line(maxi(0, _log_text.get_line_count() - 1))


func _hide_log() -> void:
	_log_panel.visible = false


# ================= 开战/逃脱/结算 =================

func _on_start_pressed() -> void:
	if phase != Phase.PREP:
		return
	if TeamManager.total_equipped() <= 0:
		_log("[color=#ffb060]至少给一名角色装备一个技能再开始。[/color]")
		return
	if not TeamManager.can_fight():
		_log("[color=#ff8080]队伍全员重伤，先回洞天休息或使用血瓶。[/color]")
		return

	_hide_detail()
	_hide_log()
	_build_combatants()
	phase = Phase.BATTLE
	_elapsed = 0.0
	_log("[color=#9fd6ff]战斗开始！[/color]")
	_refresh_all()
	_log("—— 自动战斗，技能按冷却触发；MP 不足会停止行动 ——")


func _on_escape_pressed() -> void:
	if phase == Phase.RESULT or _escape_emitted:
		return
	if phase == Phase.BATTLE:
		_persist_team_vitals()
	_escape_emitted = true
	escaped.emit()


func _on_result_back() -> void:
	if finished_emitted:
		return
	finished_emitted = true
	finished.emit(victory, rewards)


# ================= 战斗逻辑 =================

func _build_combatants() -> void:
	team_combatants.clear()
	monster_combatants.clear()
	combatants.clear()

	for character_id in team_ids:
		var character := BattleContent.get_character(character_id)
		var combatant := _make_combatant(character_id, character, true)
		combatant["character_id"] = character_id
		combatant.hp = TeamManager.get_hp(character_id)
		combatant.mp = TeamManager.get_mp(character_id)
		combatant.grid_index = TeamManager.get_formation_index(character_id)

		var loadout := TeamManager.get_loadout(character_id)
		for skill_id in loadout:
			if skill_id != "":
				combatant["items"].append(_make_item(skill_id))
		team_combatants.append(combatant)
		combatants.append(combatant)

	for i in monsters.size():
		var monster := monsters[i]
		var key := "monster_%d_%s" % [i, str(monster.get("id", "m"))]
		var combatant := _make_combatant(key, monster, false)
		combatant.grid_index = i
		for skill_id in monster.get("skills", []):
			combatant["items"].append(_make_item(str(skill_id)))
		monster_combatants.append(combatant)
		combatants.append(combatant)


func _make_combatant(key: String, data: Dictionary, is_player: bool) -> Dictionary:
	var max_hp := int(data.get("max_hp", 1))
	var max_mp := int(data.get("max_mp", 0))
	return {
		"key": key,
		"name": str(data.get("name", key)),
		"is_player": is_player,
		"max_hp": max_hp,
		"hp": max_hp,
		"max_mp": max_mp,
		"mp": max_mp,
		"shield": 0,
		"grid_index": 99,
		"items": [],
		"stalled_until": 0.0,
	}


func _make_item(skill_id: String) -> Dictionary:
	var data := BattleContent.get_skill(skill_id)
	var cooldown := float(data.get("cooldown", 1.0))
	return {
		"skill_id": skill_id,
		"cooldown": cooldown,
		"timer": cooldown * _rng.randf_range(0.35, 0.95),
		"mp_cost": BattleContent.skill_mp_cost(skill_id),
	}


func _process(delta: float) -> void:
	if phase != Phase.BATTLE:
		return

	var step := delta * speed
	_elapsed += step

	if _elapsed >= BATTLE_TIMEOUT:
		_log("[color=#ffb060]战斗超时，按剩余血量判定。[/color]")
		_end_battle(_side_hp_ratio(true) >= _side_hp_ratio(false))
		return

	for combatant in combatants:
		if int(combatant.hp) <= 0:
			continue
		if float(combatant.get("stalled_until", 0.0)) > _elapsed:
			continue

		for item in combatant["items"]:
			item.timer -= step
			var guard := 0
			while item.timer <= 0.0 and guard < 5:
				item.timer += float(item.cooldown)
				guard += 1
				_activate(combatant, item)
				if phase != Phase.BATTLE:
					return

	_update_unit_visuals()


func _activate(actor: Dictionary, item: Dictionary) -> void:
	var data := BattleContent.get_skill(str(item.skill_id))
	if data.is_empty():
		return

	var mp_cost := int(item.get("mp_cost", 0))
	if int(actor.mp) < mp_cost:
		item.timer = float(item.cooldown)
		actor["stalled_until"] = _elapsed + MP_STALL_TIME
		_log("[color=#ffb060]%s MP 不足，%s 停止行动[/color]" % [str(actor.name), str(data.name)])
		return

	if mp_cost > 0:
		actor.mp = int(actor.mp) - mp_cost

	var heal := int(data.get("heal", 0))
	var shield := int(data.get("shield", 0))
	var damage := int(data.get("damage", 0))

	if heal > 0:
		var target := _lowest_hp_ally(actor)
		if target.is_empty():
			return
		var before := int(target.hp)
		target.hp = mini(int(target.max_hp), int(target.hp) + heal)
		_log("%s 使用「%s」（MP -%d），治疗 %s +%d" % [
			str(actor.name), str(data.name), mp_cost, str(target.name), int(target.hp) - before,
		])
	elif shield > 0:
		actor.shield = int(actor.shield) + shield
		_log("%s 使用「%s」（MP -%d），获得 %d 点护盾" % [str(actor.name), str(data.name), mp_cost, shield])
	else:
		var target := _pick_enemy(actor)
		if target.is_empty():
			return
		var absorbed := mini(int(target.shield), damage)
		target.shield = int(target.shield) - absorbed
		var real_damage := damage - absorbed
		target.hp = maxi(0, int(target.hp) - real_damage)

		var shield_text := ""
		if absorbed > 0:
			shield_text = "（护盾挡 %d）" % absorbed
		_log("%s 使用「%s」（MP -%d）→ %s -%d%s" % [
			str(actor.name), str(data.name), mp_cost, str(target.name), real_damage, shield_text,
		])

		if int(target.hp) <= 0:
			_log("[color=#ff8080]%s 倒下了！[/color]" % str(target.name))

	_check_end()
	_update_unit_visuals()


func _check_end() -> void:
	if phase != Phase.BATTLE:
		return
	var team_alive := false
	for combatant in team_combatants:
		if int(combatant.hp) > 0:
			team_alive = true
			break
	var monsters_alive := false
	for combatant in monster_combatants:
		if int(combatant.hp) > 0:
			monsters_alive = true
			break
	if not monsters_alive:
		_end_battle(true)
	elif not team_alive:
		_end_battle(false)


func _persist_team_vitals() -> void:
	for combatant in team_combatants:
		var character_id := str(combatant.get("character_id", ""))
		if character_id != "":
			TeamManager.set_vitals(character_id, int(combatant.hp), int(combatant.mp))


func _end_battle(won: bool) -> void:
	if phase == Phase.RESULT:
		return
	_persist_team_vitals()
	_hide_detail()

	phase = Phase.RESULT
	victory = won
	speed = 1.0
	_speed_button.text = "1x"

	if won:
		rewards = BattleManager.roll_rewards(monsters)
		var lines := PackedStringArray()
		lines.append("战斗胜利！")
		lines.append("金币 +%d" % int(rewards.get("gold", 0)))
		if int(rewards.get("seeds", 0)) > 0:
			lines.append("萝卜种子 +%d" % int(rewards.get("seeds", 0)))
		if int(rewards.get("potions", 0)) > 0:
			lines.append("血瓶 +%d" % int(rewards.get("potions", 0)))
		lines.append("")
		lines.append("队伍 HP/MP 已保存\n顶栏「日志」仍可查看")
		_result_label.text = "\n".join(lines)
		_log("[color=#9fff9f]战斗胜利！[/color]")
	else:
		rewards = {}
		_result_label.text = "队伍重伤……\n战斗后的 HP/MP 已保存\n\n回洞天休息或使用血瓶吧。"
		_log("[color=#ff8080]队伍重伤……[/color]")

	_update_unit_visuals()
	_update_phase_ui()


func _on_speed_pressed() -> void:
	speed = 2.0 if speed < 2.0 else 1.0
	_speed_button.text = "%dx" % int(speed)


# ================= 目标选择 =================

func _find_team_combatant(character_id: String) -> Dictionary:
	for combatant in team_combatants:
		if str(combatant.get("character_id", "")) == character_id:
			return combatant
	return {}


func _find_monster_combatant(index: int) -> Dictionary:
	if index < 0 or index >= monster_combatants.size():
		return {}
	return monster_combatants[index]


## 站位影响目标：双方都优先打对面格子序号最小的存活单位（前排）。
func _pick_enemy(actor: Dictionary) -> Dictionary:
	var best: Dictionary = {}
	for combatant in combatants:
		if bool(combatant.is_player) == bool(actor.is_player):
			continue
		if int(combatant.hp) <= 0:
			continue
		if best.is_empty() or int(combatant.grid_index) < int(best.grid_index):
			best = combatant
	return best


func _lowest_hp_ally(actor: Dictionary) -> Dictionary:
	var best: Dictionary = {}
	var best_ratio := 2.0
	for combatant in combatants:
		if bool(combatant.is_player) != bool(actor.is_player):
			continue
		if int(combatant.hp) <= 0:
			continue
		var ratio := float(combatant.hp) / float(combatant.max_hp)
		if ratio < best_ratio:
			best_ratio = ratio
			best = combatant
	return best


func _side_hp_ratio(is_player: bool) -> float:
	var total := 0
	var total_max := 0
	var list := team_combatants if is_player else monster_combatants
	for combatant in list:
		total += maxi(0, int(combatant.hp))
		total_max += int(combatant.max_hp)
	if total_max <= 0:
		return 0.0
	return float(total) / float(total_max)


# ================= 小工具 =================

func _log(text: String) -> void:
	if _log_text == null:
		return
	_log_text.append_text(text + "\n")


func _clear_children(node: Node) -> void:
	for child in node.get_children():
		node.remove_child(child)
		child.queue_free()
