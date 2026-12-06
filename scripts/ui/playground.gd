extends Node2D

const TOWER_UI_SCENE = preload("res://scenes/ui/tower_map_ui.tscn")
var tower_ui_instance: CanvasLayer = null

func _ready() -> void:
	# 确保玩家解冻
	var player = get_tree().get_first_node_in_group("player")
	if player:
		player.unfreeze_player()
	
	# 如果处于爬塔状态，直接弹出 UI 并冻结玩家
	if TowerManager.is_tower_active:
		if player:
			player.freeze_player()
		open_tower_ui()

func open_tower_ui() -> void:
	if tower_ui_instance: return
	
	tower_ui_instance = TOWER_UI_SCENE.instantiate()
	add_child(tower_ui_instance)
	print("进入爬塔模式，玩家已冻结")
	
	# 连接爬塔UI的撤退信号
	tower_ui_instance.tower_exited.connect(_on_tower_exited)

func _on_tower_exited() -> void:
	# 只有玩家撤退或打Boss时，才彻底退出爬塔
	TowerManager.is_tower_active = false
	TowerManager.reset_progress()
	
	if tower_ui_instance:
		tower_ui_instance.queue_free()
		tower_ui_instance = null
		
	var player = get_tree().get_first_node_in_group("player")
	if player:
		player.unfreeze_player()
	print("退出爬塔模式，恢复大地图探索")
