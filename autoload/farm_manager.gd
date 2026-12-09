extends Node

## 农田全局数据（单例）。
## tiles_data 结构：Vector2i(格子坐标) -> Dictionary
##   {
##     "tilled": bool,   # 是否已锄地
##     "watered": bool,  # 今天是否浇过水
##     "crop_id": String,# 作物 id，空字符串表示没种
##     "growth": int,    # 生长进度（浇水后的天数）
##   }

signal tile_updated(grid_pos: Vector2i)

const TILE_SIZE: int = 16
const MAX_GROWTH_STAGE: int = 3


## 耕地数据字典：Vector2i(格子坐标) -> Dictionary
var tiles_data: Dictionary = {}


func _ready() -> void:
	# 监听全局的每天流逝信号
	TimeManager.day_passed.connect(_on_day_passed)


# ================= 核心数据操作 =================

func get_tile_data(grid_pos: Vector2i) -> Dictionary:
	if not tiles_data.has(grid_pos):
		tiles_data[grid_pos] = _default_tile_data()

	# 兼容旧存档：缺字段时补默认值
	var data: Dictionary = tiles_data[grid_pos]
	var defaults := _default_tile_data()
	for key in defaults:
		if not data.has(key):
			data[key] = defaults[key]
	return data


## 只读查询：地块不存在时返回一份默认数据，但不会写进 tiles_data。
## 用于纯显示逻辑，避免一进家园就产生 100 条空地块存档。
func peek_tile_data(grid_pos: Vector2i) -> Dictionary:
	var data = tiles_data.get(grid_pos)
	if data is Dictionary:
		return data
	return _default_tile_data()


func till_tile(grid_pos: Vector2i) -> bool:
	var data := get_tile_data(grid_pos)
	if not data.tilled:
		data.tilled = true
		tile_updated.emit(grid_pos)
		return true
	return false


func water_tile(grid_pos: Vector2i) -> bool:
	var data := get_tile_data(grid_pos)
	if data.tilled:
		data.watered = true
		tile_updated.emit(grid_pos)
		return true
	return false


## 播种：只要求“已锄地 + 空地”，水可以种完再浇。
func plant_seed(grid_pos: Vector2i, seed_id: String) -> bool:
	var data := get_tile_data(grid_pos)
	if data.tilled and data.crop_id == "":
		data.crop_id = seed_id
		data.growth = 0
		tile_updated.emit(grid_pos)
		return true
	return false


## 收获：只有成熟作物才能收，返回作物 id（失败返回空字符串）。
func harvest(grid_pos: Vector2i) -> String:
	var data := get_tile_data(grid_pos)
	if data.crop_id != "" and data.growth >= MAX_GROWTH_STAGE:
		var harvested_crop: String = data.crop_id
		data.crop_id = ""
		data.growth = 0
		data.watered = false  # 收获后土地变干
		tile_updated.emit(grid_pos)
		return harvested_crop
	return ""


# ================= 时间流逝驱动 =================

func _on_day_passed(_day: int) -> void:
	for grid_pos in tiles_data:
		var data: Dictionary = tiles_data[grid_pos]

		# 如果有作物且浇过水，生长进度 +1
		if data.crop_id != "" and data.watered:
			if data.growth < MAX_GROWTH_STAGE:
				data.growth += 1

		# 每天开始，水分蒸发
		data.watered = false
		tile_updated.emit(grid_pos)


# ================= 存档支持 =================

func save_data() -> Dictionary:
	# Vector2i 不能直接转 JSON，需转为字符串 "x,y"
	var save_dict := {}
	for pos in tiles_data:
		save_dict[str(pos.x) + "," + str(pos.y)] = tiles_data[pos]
	return save_dict


func load_data(save_dict: Dictionary) -> void:
	tiles_data.clear()
	for key in save_dict:
		var parts: PackedStringArray = str(key).split(",")
		if parts.size() != 2:
			continue
		var pos := Vector2i(int(parts[0]), int(parts[1]))
		var raw = save_dict[key]
		if raw is Dictionary:
			tiles_data[pos] = raw
		# 用 get_tile_data 补全旧存档缺的字段
		get_tile_data(pos)
		tile_updated.emit(pos)


# ================= 内部工具 =================

func _default_tile_data() -> Dictionary:
	return {
		"tilled": false,
		"watered": false,
		"crop_id": "",
		"growth": 0,
	}


# 下面两个函数是早期独立存档用的，现在统一由 SaveManager 存档，保留兼容。
func save_game() -> void:
	var file = FileAccess.open("user://farm_save.json", FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(save_data()))
		file.close()


func load_game() -> void:
	if FileAccess.file_exists("user://farm_save.json"):
		var file = FileAccess.open("user://farm_save.json", FileAccess.READ)
		if file:
			var json = JSON.parse_string(file.get_as_text())
			file.close()
			if json is Dictionary:
				load_data(json)
