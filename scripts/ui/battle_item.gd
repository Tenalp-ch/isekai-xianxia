class_name BattleItem # 必须要有这行，否则系统不认它
extends TextureRect

var my_data: ItemData

func setup(data: ItemData) -> void:
	my_data = data
	texture = data.icon
	custom_minimum_size = Vector2(50, 50)
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED

# 拖拽开始时，生成一个半透明跟随鼠标的图像
func _get_drag_data(at_position: Vector2) -> Variant:
	var preview = TextureRect.new()
	preview.texture = texture
	preview.size = size
	preview.modulate.a = 0.7
	set_drag_preview(preview)
	return self # 把自己传给格子
