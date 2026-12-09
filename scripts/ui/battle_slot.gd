extends Panel
var item_in_slot = null

# 接收拖拽判定
func _can_drop_data(at_position, data):
	if item_in_slot != null: return false
	if data is TextureRect: return true
	return false

# 放下物品
func _drop_data(at_position, data):
	item_in_slot = data
	data.reparent(self) # 把物品变成格子的子节点
	data.position = Vector2.ZERO
	data.size = Vector2(50, 50)
