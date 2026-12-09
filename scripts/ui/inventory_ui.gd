extends CanvasLayer

# 预加载物品格子场景
const ITEM_SLOT_SCENE = preload("res://scenes/ui/item_slot.tscn")

@onready var panel: Panel = $Panel
@onready var grid: GridContainer = $Panel/GridContainer

func _ready() -> void:
	panel.hide() # 游戏开始隐藏背包
	# 监听全局背包数据变化
	InventoryManager.inventory_changed.connect(_on_inventory_changed)

# 监听按键 B
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_B:
		panel.visible = not panel.visible
		
		# 如果是打开背包，就刷新一下内容
		if panel.visible:
			refresh_ui()

# 当背包数据变化时，如果背包开着，就实时刷新
func _on_inventory_changed() -> void:
	if panel.visible:
		refresh_ui()

# 核心刷新逻辑（重绘格子）
func refresh_ui() -> void:
	# 1. 清空当前所有的旧格子
	for child in grid.get_children():
		child.queue_free()
		
	# 2. 从全局背包读数据，重新生成
	for item_data in InventoryManager.items:
		var amount = InventoryManager.items[item_data]
		
		# 实例化格子
		var slot = ITEM_SLOT_SCENE.instantiate()
		grid.add_child(slot)
		
		# 填入数据
		slot.setup(item_data, amount)
		
		# ⚠️ 最关键的一步：连接格子的点击信号到本脚本的处理函数
		slot.slot_clicked.connect(_on_item_clicked)

# 处理点击物品的逻辑
func _on_item_clicked(data: ItemData) -> void:
	print("UI 接收到点击信号，准备消耗物品：", data.name)

	if not data.is_consumable:
		print("这个东西不能直接使用")
		return

	# 治疗类消耗品：给队伍里血量比例最低的成员使用（不局限于玩家单体）
	if data.heal_amount > 0:
		var target := TeamManager.get_lowest_hp_member()
		if target == "":
			print("队伍状态良好，不需要治疗")
			return

		TeamManager.set_hp(target, TeamManager.get_hp(target) + data.heal_amount)
		InventoryManager.remove_item(data, 1)
		print("对 ", target, " 使用了 ", data.name, "，回复 ", data.heal_amount, " 点生命")
	else:
		print("这个消耗品还没有配置使用效果")
