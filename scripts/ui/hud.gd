extends CanvasLayer

## 大世界 HUD。
## 显示：队长 HP/MP、金币、队伍人数/战力、时间与场景切换。
## 另外提供队伍面板入口（按钮或 T 键）。

const TEAM_PANEL_SCENE = preload("res://scenes/ui/team_panel.tscn")

@onready var hp_bar: ProgressBar = $ProgressBar
@onready var mp_bar: ProgressBar = $MPBar
@onready var gold_label: Label = $GoldLabel
@onready var team_label: Label = $TeamLabel
@onready var time_switch_btn: Button = $TimeSwitchBtn
@onready var team_btn: Button = $TeamBtn

var _team_panel: Node = null


func _ready() -> void:
	# ================= 1. 队伍 HP/MP =================
	TeamManager.team_changed.connect(_on_team_changed)
	TeamManager.vitals_changed.connect(_on_vitals_changed)
	_update_team_vitals()

	# ================= 2. 金币 =================
	PlayerStats.gold_changed.connect(_on_gold_changed)
	gold_label.text = "金币: " + str(PlayerStats.gold)

	# ================= 3. 队伍面板入口 =================
	team_btn.pressed.connect(_toggle_team_panel)
	_update_team_label()

	# ================= 4. 时间与传送 =================
	_update_time_display(TimeManager.current_day, TimeManager.current_hour, TimeManager.current_minute)
	TimeManager.time_changed.connect(_update_time_display)
	time_switch_btn.pressed.connect(_on_time_switch_pressed)


# ================= 回调 =================

func _on_gold_changed(current_gold: int) -> void:
	gold_label.text = "金币: " + str(current_gold)


func _on_team_changed() -> void:
	_update_team_label()
	_update_team_vitals()


func _on_vitals_changed() -> void:
	_update_team_vitals()


func _update_team_label() -> void:
	if team_label:
		team_label.text = "队伍 %d 人 · 战力 %d" % [
			TeamManager.member_ids.size(),
			TeamManager.get_team_power(),
		]


## HUD 的血条/蓝条显示队长；完整队伍状态在队伍面板里看。
func _update_team_vitals() -> void:
	if TeamManager.member_ids.is_empty():
		return
	var leader_id: String = TeamManager.member_ids[0]
	hp_bar.max_value = maxi(1, TeamManager.get_max_hp(leader_id))
	hp_bar.value = TeamManager.get_hp(leader_id)
	mp_bar.max_value = maxi(1, TeamManager.get_max_mp(leader_id))
	mp_bar.value = TeamManager.get_mp(leader_id)


# ================= 队伍面板 =================

func _toggle_team_panel() -> void:
	if BattleManager.is_battle_active():
		return

	if is_instance_valid(_team_panel):
		_team_panel.close()
		return

	var player = get_tree().get_first_node_in_group("player")
	# 商店/对话打开时玩家已经被冻结，避免叠加界面
	if player and not player.is_physics_processing():
		print("当前已有界面打开")
		return

	var scene := get_tree().current_scene
	if scene == null:
		return

	if player and player.has_method("freeze_player"):
		player.freeze_player()

	_team_panel = TEAM_PANEL_SCENE.instantiate()
	scene.add_child(_team_panel)
	_team_panel.closed.connect(_on_team_panel_closed)
	_team_panel.setup(scene.scene_file_path)


func _on_team_panel_closed() -> void:
	_team_panel = null
	var player = get_tree().get_first_node_in_group("player")
	if player and player.has_method("unfreeze_player"):
		player.unfreeze_player()


# ================= 时间/场景 =================

func _update_time_display(day: int, hour: int, minute: int) -> void:
	var time_str = "第 %d 天  %02d:%02d" % [day, hour, minute]
	var current_scene_path = get_tree().current_scene.scene_file_path

	if current_scene_path == "res://scenes/levels/home.tscn":
		time_switch_btn.text = time_str + " | 返回大世界"
	else:
		time_switch_btn.text = time_str + " | 进入洞天"


func _on_time_switch_pressed() -> void:
	var current_scene_path = get_tree().current_scene.scene_file_path

	if current_scene_path == "res://scenes/levels/home.tscn":
		get_tree().change_scene_to_file("res://scenes/levels/playground.tscn")
	else:
		var player = get_tree().get_first_node_in_group("player")
		if player:
			GameState.last_world_position = player.global_position
			GameState.has_saved_position = true
			print("💾 [记录成功] 记录大世界坐标: ", GameState.last_world_position)
		else:
			print("❌ [记录失败] 当前场景中找不到分组为 'player' 的节点！")

		get_tree().change_scene_to_file("res://scenes/levels/home.tscn")


# ================= 输入 =================

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed:
		if event.keycode == KEY_T:
			_toggle_team_panel()
			get_viewport().set_input_as_handled()
			return

		if event.keycode == KEY_F5 or event.keycode == KEY_F9:
			if BattleManager.is_battle_active():
				print("战斗中不能存读档")
				return
			if event.keycode == KEY_F5:
				SaveManager.save_game()
			if event.keycode == KEY_F9:
				SaveManager.load_game()
