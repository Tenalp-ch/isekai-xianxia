extends Node2D

const TOWER_UI_SCENE = preload("res://scenes/ui/tower_map_ui.tscn")
var tower_ui_instance: CanvasLayer = null

func _ready() -> void:
	var player = get_tree().get_first_node_in_group("player")
	if player:
		player.unfreeze_player()

func open_tower_ui() -> void:
	print("👉 1. 成功进入 open_tower_ui 函数")
	
	if tower_ui_instance: 
		print("❌ 拦截：tower_ui_instance 已经有值了，说明之前生成过！")
		return 
	
	print("👉 2. 准备重置进度并实例化 UI")
	
	
	tower_ui_instance = TOWER_UI_SCENE.instantiate()
	add_child(tower_ui_instance)
	print("👉 3. UI 成功添加到场景树")
	
	var player = get_tree().get_first_node_in_group("player")
	if player: 
		player.freeze_player()
		print("👉 4. 玩家已冻结")
	else:
		print("❌ 找不到玩家，检查一下玩家有没有加入 player 组")
	
	tower_ui_instance.tower_exited.connect(_on_tower_exited)

func _on_tower_exited() -> void:
	print("👉 大地图：收到退出爬塔信号，准备解冻玩家！") # ⚠️ 确认有没有这句
	if tower_ui_instance:
		tower_ui_instance.queue_free()
		tower_ui_instance = null
		
	var player = get_tree().get_first_node_in_group("player")
	if player: 
		player.unfreeze_player()
