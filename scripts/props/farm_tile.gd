extends Node2D

@onready var ground: Sprite2D = $GroundSprite
@onready var highlight: Sprite2D = $HighlightSprite
@onready var crop: Sprite2D = $CropSprite

var grid_pos: Vector2i

var color_dry = Color(0.4, 0.25, 0.1)
var color_wet = Color(0.2, 0.1, 0.0)

func init_tile(pos: Vector2i) -> void:
	grid_pos = pos
	global_position = Vector2(grid_pos.x * FarmManager.TILE_SIZE, grid_pos.y * FarmManager.TILE_SIZE)
	highlight.hide()
	update_visual()

# ⚠️ 新增：由外部（home.gd）控制它的高亮状态
func set_highlight(is_on: bool) -> void:
	if is_on:
		highlight.show()
		modulate = Color(1.2, 1.2, 1.2) # 整体提亮
	else:
		highlight.hide()
		modulate = Color.WHITE

func update_visual() -> void:
	var data = FarmManager.get_tile_data(grid_pos)
	
	if data.tilled:
		ground.show()
		ground.modulate = color_wet if data.watered else color_dry
	else:
		ground.hide()
		
	if data.crop_id != "":
		crop.show()
		var scale_factor = 0.2 + (data.growth * 0.2)
		crop.scale = Vector2(scale_factor, scale_factor)
		if data.growth >= FarmManager.MAX_GROWTH_STAGE:
			crop.modulate = Color(1, 0.8, 0.2)
		else:
			crop.modulate = Color(0.2, 0.8, 0.2)
	else:
		crop.hide()
