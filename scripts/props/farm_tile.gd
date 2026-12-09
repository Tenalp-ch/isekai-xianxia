extends Node2D

## 一块农田格子。
## 视觉：
##   GroundSprite   锄过的地（用物品图占位）
##   HighlightSprite 鼠标悬停高亮（没有贴图时在 _ready 里生成纯色占位）
##   CropSprite     作物（没有贴图时生成纯色占位，并按生长阶段缩放/变色）

@onready var ground: Sprite2D = $GroundSprite
@onready var highlight: Sprite2D = $HighlightSprite
@onready var crop: Sprite2D = $CropSprite

var grid_pos: Vector2i

var color_dry = Color(0.4, 0.25, 0.1)
var color_wet = Color(0.2, 0.1, 0.0)


func _ready() -> void:
	# 场景里暂时没有美术资源，用代码生成占位贴图，保证看得见
	if highlight.texture == null:
		highlight.texture = _make_placeholder_texture(Color(1.0, 1.0, 1.0, 0.35))
	if crop.texture == null:
		crop.texture = _make_placeholder_texture(Color(0.35, 0.8, 0.3, 1.0))


## 由 home.gd 在创建后调用，设置格子坐标。
## 注意：这里用 position（相对父节点）而不是 global_position，
## 这样以后在编辑器里移动 FarmArea 时整片农田会一起移动。
func init_tile(pos: Vector2i) -> void:
	grid_pos = pos
	position = Vector2(pos * FarmManager.TILE_SIZE)
	highlight.hide()
	update_visual()


## 由外部（home.gd）控制它的高亮状态
func set_highlight(is_on: bool) -> void:
	if is_on:
		highlight.show()
		modulate = Color(1.2, 1.2, 1.2)  # 整体提亮
	else:
		highlight.hide()
		modulate = Color.WHITE


func update_visual() -> void:
	var data := FarmManager.peek_tile_data(grid_pos)

	if data.tilled:
		ground.show()
		ground.modulate = color_wet if data.watered else color_dry
	else:
		ground.hide()

	if data.crop_id != "":
		crop.show()
		# 生长阶段 0~3，对应 40%~100% 大小
		var scale_factor = 0.4 + (data.growth * 0.2)
		crop.scale = Vector2(scale_factor, scale_factor)
		if data.growth >= FarmManager.MAX_GROWTH_STAGE:
			crop.modulate = Color(1, 0.8, 0.2)  # 成熟：偏黄
		else:
			crop.modulate = Color(0.2, 0.8, 0.2)  # 生长中：绿色
	else:
		crop.hide()


## 生成一张纯色贴图，作为没有美术资源时的占位。
func _make_placeholder_texture(color: Color) -> ImageTexture:
	var image := Image.create(FarmManager.TILE_SIZE, FarmManager.TILE_SIZE, false, Image.FORMAT_RGBA8)
	image.fill(color)
	return ImageTexture.create_from_image(image)
