extends Node

# 耕地数据字典：Vector2i(格子坐标) -> Dictionary
var tiles_data: Dictionary = {}

# 常量
const TILE_SIZE = 16
const MAX_GROWTH_STAGE = 3

func _ready() -> void:
	# 监听全局的每天流逝信号
	TimeManager.day_passed.connect(_on_day_passed)

# --- 核心数据操作 ---
func get_tile_data(grid_pos: Vector2i) -> Dictionary:
	if not tiles_data.has(grid_pos):
		tiles_data[grid_pos] = {
			"tilled": false,     # 是否已锄地
			"watered": false,    # 今天是否已浇水
			"crop_id": "",       # 种的什么作物
			"growth": 0,         # 生长进度 (天数)
		}
	return tiles_data[grid_pos]

func till_tile(grid_pos: Vector2i) -> bool:
	var data = get_tile_data(grid_pos)
	if not data.tilled:
		data.tilled = true
		emit_signal("tile_updated", grid_pos)
		return true
	return false

func water_tile(grid_pos: Vector2i) -> bool:
	var data = get_tile_data(grid_pos)
	if data.tilled:
		data.watered = true
		emit_signal("tile_updated", grid_pos)
		return true
	return false

func plant_seed(grid_pos: Vector2i, seed_id: String) -> bool:
	var data = get_tile_data(grid_pos)
	if data.tilled and data.crop_id == "" and data.watered:
		data.crop_id = seed_id
		data.growth = 0
		emit_signal("tile_updated", grid_pos)
		return true
	return false

func harvest(grid_pos: Vector2i) -> String:
	var data = get_tile_data(grid_pos)
	if data.crop_id != "" and data.growth >= MAX_GROWTH_STAGE:
		var harvested_crop = data.crop_id
		data.crop_id = ""
		data.growth = 0
		data.watered = false # 收获后地块可能变干
		emit_signal("tile_updated", grid_pos)
		return harvested_crop
	return ""

# --- 时间流逝驱动 ---
func _on_day_passed(_day: int) -> void:
	for grid_pos in tiles_data:
		var data = tiles_data[grid_pos]
		
		# 如果有作物且浇过水，生长进度+1
		if data.crop_id != "" and data.watered:
			if data.growth < MAX_GROWTH_STAGE:
				data.growth += 1
		
		# 每天开始，水分蒸发
		data.watered = false 
		emit_signal("tile_updated", grid_pos)

signal tile_updated(grid_pos: Vector2i)

# --- 存档支持 ---
func save_data() -> Dictionary:
	# Vector2i 不能直接转 JSON，需转为字符串 "x,y"
	var save_dict = {}
	for pos in tiles_data:
		save_dict[str(pos.x) + "," + str(pos.y)] = tiles_data[pos]
	return save_dict

func load_data(save_dict: Dictionary) -> void:
	tiles_data.clear()
	for key in save_dict:
		var parts = key.split(",")
		var pos = Vector2i(int(parts[0]), int(parts[1]))
		tiles_data[pos] = save_dict[key]
		emit_signal("tile_updated", pos)
func save_game() -> void:
	var file = FileAccess.open("user://farm_save.json", FileAccess.WRITE)
	file.store_string(JSON.stringify(save_data()))
	file.close()

func load_game() -> void:
	if FileAccess.file_exists("user://farm_save.json"):
		var file = FileAccess.open("user://farm_save.json", FileAccess.READ)
		var json = JSON.parse_string(file.get_as_text())
		if json:
			load_data(json)
