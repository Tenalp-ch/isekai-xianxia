extends CanvasLayer

# 节点引用
@onready var hp_bar: ProgressBar = $ProgressBar
@onready var gold_label: Label = $GoldLabel
@onready var time_switch_btn: Button = $TimeSwitchBtn

func _ready() -> void:
	# ================= 1. 血条初始化 =================
	hp_bar.max_value = PlayerStats.max_hp
	hp_bar.value = PlayerStats.current_hp
	PlayerStats.hp_changed.connect(_on_hp_changed)
	
	# ================= 2. 金币初始化 =================
	PlayerStats.gold_changed.connect(_on_gold_changed)
	gold_label.text = "金币: " + str(PlayerStats.gold)
	
	# ================= 3. 时间与传送按钮初始化 =================
	_update_time_display(TimeManager.current_day, TimeManager.current_hour, TimeManager.current_minute)
	TimeManager.time_changed.connect(_update_time_display)
	time_switch_btn.pressed.connect(_on_time_switch_pressed)

# ================= 核心回调逻辑 =================

func _on_hp_changed(current_hp: int, max_hp: int) -> void:
	hp_bar.max_value = max_hp
	hp_bar.value = current_hp

func _on_gold_changed(current_gold: int) -> void:
	gold_label.text = "金币: " + str(current_gold)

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
		# 从家园返回大世界
		get_tree().change_scene_to_file("res://scenes/levels/playground.tscn")
	else:
		# 从大世界进入家园
		var player = get_tree().get_first_node_in_group("player")
		if player:
			GameState.last_world_position = player.global_position
			GameState.has_saved_position = true
			print("💾 [记录成功] 记录大世界坐标: ", GameState.last_world_position)
		else:
			print("❌ [记录失败] 当前场景中找不到分组为 'player' 的节点！")
			
		get_tree().change_scene_to_file("res://scenes/levels/home.tscn")
