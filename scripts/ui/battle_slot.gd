extends Panel

var item_in_slot: BattleItem = null
var is_occupied: bool = false # 是否被其他多格武器占用

# 判断能不能放
func _can_drop_data(at_position: Vector2, data: Variant) -> bool:
	if is_occupied or item_in_slot != null: 
		return false
		
	if data is BattleItem:
		# 如果是多格物品，需要检查它能不能放下（简单版：判断是否越界，暂不严谨检查右侧格子）
		return true
	return false

# 松手放下时
func _drop_data(at_position: Vector2, data: Variant) -> void:
	if data is BattleItem:
		item_in_slot = data
		data.reparent(self) 
		data.position = Vector2.ZERO 
		
		# ⚠️ 核心：根据装备的大小，拉伸图片并占据格子
		var size_data = data.my_data.grid_size
		data.size = Vector2(50 * size_data.x, 50 * size_data.y)
		
		print("放下了物品，占用格子数：", size_data)
