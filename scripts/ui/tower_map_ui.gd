extends CanvasLayer

# 退出爬塔的信号（交给大地图 playground 处理）
signal tower_exited

@onready var map_area: Control = $Control
var node_instances = {}
var active_battle_instance: Control = null

# 预加载节点按钮场景
const NODE_BUTTON_SCENE = preload("res://scenes/ui/tower_node.tscn")

func _ready() -> void:
	# 1. 让全局管理器生成 7x15 的 DAG 网格数据（种子填0表示每局随机）
	TowerManager.generate_tower_map(0) 
	
	# 2. 根据数据渲染 UI
	generate_map_ui()

# ================= 渲染地图与节点 =================
func generate_map_ui() -> void:
	for child in map_area.get_children():
		child.queue_free()
		
	# 屏幕尺寸 960x540，X间距给 110，Y间距给 28
	var x_spacing = 110
	var y_spacing = 28
	var start_x = 480 - (3 * x_spacing) # 屏幕中心(480)减去中心列的偏移
	var start_y = 500 # 底部留一点边距
	
	# 1. 画线
	for node_id in TowerManager.map_nodes:
		var node_data = TowerManager.map_nodes[node_id]
		var start_pos = Vector2(start_x + node_data["col"] * x_spacing, start_y - node_data["row"] * y_spacing)
		
		for child_id in node_data["children"]:
			if TowerManager.map_nodes.has(child_id):
				var child_data = TowerManager.map_nodes[child_id]
				var end_pos = Vector2(start_x + child_data["col"] * x_spacing, start_y - child_data["row"] * y_spacing)
				
				var line = Line2D.new()
				line.add_point(start_pos)
				line.add_point(end_pos)
				line.width = 3
				line.default_color = Color(0.8, 0.8, 0.8, 0.3)
				map_area.add_child(line)
				
	# 2. 画节点
	for node_id in TowerManager.map_nodes:
		var node_data = TowerManager.map_nodes[node_id]
		var pos = Vector2(start_x + node_data["col"] * x_spacing, start_y - node_data["row"] * y_spacing)
		
		var btn = NODE_BUTTON_SCENE.instantiate()
		map_area.add_child(btn)
		
		btn.custom_minimum_size = Vector2(24, 24)
		btn.position = pos - Vector2(12, 12) 
		
		var type = node_data["type"]
		match type:
			TowerManager.RoomType.BATTLE:
				btn.modulate = Color(0.4, 0.6, 1.0)
			TowerManager.RoomType.ELITE:
				btn.modulate = Color(1.0, 0.3, 0.3)
			TowerManager.RoomType.TREASURE:
				btn.modulate = Color(1.0, 0.8, 0.2)
			TowerManager.RoomType.REST:
				btn.modulate = Color(0.3, 1.0, 0.3)
			TowerManager.RoomType.BOSS:
				btn.modulate = Color(0.8, 0.2, 0.8)
				
		btn.pressed.connect(_on_node_selected.bind(node_id))
		node_instances[node_id] = btn
		
	update_available_nodes()
func update_available_nodes() -> void:
	for id in node_instances:
		var btn = node_instances[id]
		btn.disabled = true
		btn.modulate.a = 0.2 # 不能走的节点：透明度极低（显得很暗）
		
		# 已经走过的节点：变纯灰
		if id in TowerManager.completed_nodes:
			btn.modulate = Color(0.3, 0.3, 0.3)
			
	# 激活当前可以点击的节点
	for id in node_instances:
		if TowerManager.can_select_node(id):
			node_instances[id].disabled = false
			node_instances[id].modulate.a = 1.0 # 恢复原本的亮度

# ================= 点击节点进入战斗 =================
func _on_node_selected(target_id: String) -> void:
	if not TowerManager.can_select_node(target_id):
		print("该节点当前不可选！")
		return
		
	# 推进全局进度
	TowerManager.advance_node(target_id)
	
	# 召唤战斗界面
	start_battle()

# ================= 召唤战斗界面（叠加态） =================
func start_battle() -> void:
	# 实例化战斗场景
	var battle_scene = preload("res://scenes/ui/battle_scene.tscn").instantiate()
	
	# 创建一个最高层级的 CanvasLayer 盖住爬塔UI
	var battle_layer = CanvasLayer.new()
	battle_layer.layer = 20
	get_tree().current_scene.add_child(battle_layer) # 挂到大地图根节点，防止被禁用
	battle_layer.add_child(battle_scene)
	
	active_battle_instance = battle_scene
	
	# 隐藏并禁用当前爬塔界面的处理
	self.visible = false
	self.process_mode = Node.PROCESS_MODE_DISABLED
	
	# 监听战斗结束信号
	battle_scene.battle_finished.connect(_on_battle_finished)

# ================= 战斗结束回调 =================
func _on_battle_finished(is_victory: bool) -> void:
	# 1. 连层带战斗一起销毁
	if active_battle_instance:
		active_battle_instance.get_parent().queue_free() 
		active_battle_instance = null
		
	# 2. 恢复爬塔界面的显示和运行
	self.visible = true
	self.process_mode = Node.PROCESS_MODE_INHERIT
	
	if is_victory:
		# 获取当前节点的数据，判断是不是 Boss
		var current_node_data = TowerManager.map_nodes[TowerManager.current_node_id]
		if current_node_data["type"] == TowerManager.RoomType.BOSS:
			print("地下城通关！退出爬塔。")
			tower_exited.emit() # 通知大地图解除冻结
		else:
			# 普通关卡打赢，刷新节点，继续爬塔
			update_available_nodes()
			print("战斗胜利，请选择下一个节点。")
	else:
		# 战斗失败
		print("战斗失败！被逐出地下城。")
		tower_exited.emit() # 失败直接退出爬塔

# ================= 撤退按钮逻辑 =================
func _on_exit_button_pressed() -> void:
	print("👉 玩家点击了撤退按钮！")
	tower_exited.emit() # 发送信号给大地图
