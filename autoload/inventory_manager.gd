extends Node

# 新增：背包更新时发出信号
signal inventory_changed

var items: Dictionary = {}

func add_item(item_data: ItemData, amount: int = 1) -> void:
	if not item_data: return
	
	if items.has(item_data):
		items[item_data] += amount
	else:
		items[item_data] = amount
		
	print("背包更新：捡到了 ", item_data.name, " x", amount)
	
	# 新增：告诉所有监听者，数据变了
	inventory_changed.emit()
func _ready() -> void:
	# ... 之前的测试代码 ...
	
	# 发 5 颗萝卜种子
	var seed_data = load("res://data/items/turnip_seed.tres")
	if seed_data:
		add_item(seed_data, 5)
	# 临时测试：开局送一把剑和一个盾，方便进战斗测试
	var sword = load("res://data/items/wood_sword.tres")
	var shield = load("res://data/items/wood_shield.tres")
	if sword and shield:
		add_item(sword, 2)  # 送两把剑
		add_item(shield, 1) # 送一个盾
# 移除物品
func remove_item(item_data: ItemData, amount: int = 1) -> void:
	if not items.has(item_data): return
	
	items[item_data] -= amount
	if items[item_data] <= 0:
		items.erase(item_data) # 数量归零就彻底删除
		
	inventory_changed.emit() # 通知 UI 刷新
