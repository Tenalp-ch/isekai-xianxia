class_name BattleItem
extends TextureRect

var my_data: ItemData # 记录自己的物品数据
var current_cd: float = 0.0

func setup(data: ItemData):
	my_data = data
	texture = data.icon # 显示图片（如果没图片就是白块）

# 发起拖拽
func _get_drag_data(at_position):
	var preview = TextureRect.new()
	preview.texture = texture
	preview.size = size
	set_drag_preview(preview)
	return self
