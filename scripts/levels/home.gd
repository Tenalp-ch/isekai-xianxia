extends Node2D

const FARM_TILE_SCENE = preload("res://scenes/props/farm_tile.tscn")

var current_tool: int = 0 
var hovered_tile: Node2D = null

func _ready() -> void:
	# ================= 1. 生成玩家 =================
	var player_scene = preload("res://scenes/characters/player.tscn")
	var player = player_scene.instantiate()
	player.global_position = Vector2(500, 300) # 家园固定出生点
	add_child(player)
	
	# ================= 2. 生成 HUD =================
	var hud_scene = preload("res://scenes/ui/HUD.tscn") 
	add_child(hud_scene.instantiate())
	
	# ================= 3. 生成农田网格 =================
	for x in range(10):
		for y in range(10):
			var tile = FARM_TILE_SCENE.instantiate()
			$FarmArea/TileGrid.add_child(tile)
			tile.init_tile(Vector2i(x, y))
			
	FarmManager.tile_updated.connect(_on_tile_updated)

# 每帧检测鼠标位置，控制高亮
func _process(_delta: float) -> void:
	var mouse_pos = get_global_mouse_position()
	var grid_pos = Vector2i(
		floor(mouse_pos.x / FarmManager.TILE_SIZE),
		floor(mouse_pos.y / FarmManager.TILE_SIZE)
	)
	
	var found_tile = null
	for tile in $FarmArea/TileGrid.get_children():
		if tile.grid_pos == grid_pos:
			found_tile = tile
			break
			
	if found_tile != hovered_tile:
		if hovered_tile:
			hovered_tile.set_highlight(false)
		hovered_tile = found_tile
		if hovered_tile:
			hovered_tile.set_highlight(true)

# 监听按键和鼠标点击
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed:
		if event.keycode == KEY_1: current_tool = 0
		if event.keycode == KEY_2: current_tool = 1
		if event.keycode == KEY_3: current_tool = 2
		
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		var mouse_pos = get_global_mouse_position()
		var grid_pos = Vector2i(
			floor(mouse_pos.x / FarmManager.TILE_SIZE),
			floor(mouse_pos.y / FarmManager.TILE_SIZE)
		)
		_interact_with_grid(grid_pos)

func _interact_with_grid(grid_pos: Vector2i) -> void:
	if grid_pos.x < 0 or grid_pos.x >= 10 or grid_pos.y < 0 or grid_pos.y >= 10:
		return
		
	if current_tool == 0:
		FarmManager.till_tile(grid_pos)
	elif current_tool == 1:
		FarmManager.water_tile(grid_pos)
	elif current_tool == 2:
		FarmManager.plant_seed(grid_pos, "turnip")

func _on_tile_updated(grid_pos: Vector2i) -> void:
	for tile in $FarmArea/TileGrid.get_children():
		if tile.grid_pos == grid_pos:
			tile.update_visual()
