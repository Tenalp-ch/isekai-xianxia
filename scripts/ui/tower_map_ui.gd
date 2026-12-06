extends CanvasLayer
signal tower_exited # ⚠️ 新增信号，用于通知大地图解除冻结

const NODE_BUTTON_SCENE = preload("res://scenes/ui/tower_node.tscn")
@onready var map_area: Control = $Control
var node_instances = {}

func _ready() -> void:
	generate_map()

func generate_map() -> void:
	# 1. 清理旧的 UI
	for child in map_area.get_children():
		child.queue_free()
	
	# 2. 画线
	for conn in TowerManager.connections:
		var line = Line2D.new()
		line.add_point(TowerManager.map_data[conn[0]])
		line.add_point(TowerManager.map_data[conn[1]])
		line.width = 4
		line.default_color = Color(1, 1, 1, 0.3) # 半透明线
		map_area.add_child(line)
	
	# 3. 生成节点按钮
	for id in TowerManager.map_data:
		var btn = NODE_BUTTON_SCENE.instantiate()
		map_area.add_child(btn)
		btn.position = TowerManager.map_data[id] - Vector2(25, 25)
		btn.custom_minimum_size = Vector2(50, 50)
		btn.pressed.connect(_on_node_selected.bind(id))
		node_instances[id] = btn

	update_available_nodes()

func update_available_nodes() -> void:
	for id in node_instances:
		var btn = node_instances[id]
		btn.disabled = true
		btn.modulate = Color(0.5, 0.5, 0.5) # 默认灰色
		
		# 已经完成的节点：亮起绿色
		if id in TowerManager.completed_nodes:
			btn.modulate = Color(0.2, 1.0, 0.2)
			
	# 激活当前可以点击的节点
	for id in node_instances:
		if TowerManager.can_select_node(id):
			node_instances[id].disabled = false
			node_instances[id].modulate = Color(1.0, 1.0, 1.0) # 白色高亮

func _on_node_selected(target_id: String) -> void:
	# ⚠️ 强行拦截：如果不能选，直接return，什么都不做
	if not TowerManager.can_select_node(target_id):
		print("该节点当前不可选！")
		return
		
	# 可以选，才更新状态并进入战斗
	TowerManager.advance_node(target_id)
	print("准备前往节点：", target_id, " 并开始战斗！")
	get_tree().change_scene_to_file("res://scenes/ui/battle_scene.tscn")


func _on_button_pressed() -> void:
	tower_exited.emit()
	pass # Replace with function body.
