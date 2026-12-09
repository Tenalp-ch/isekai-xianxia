extends Node2D

## 家园（洞天）关卡。
## 负责：生成玩家、创建农田网格、处理锄地/浇水/播种/收获。
## 农田数据本身保存在 FarmManager 单例里，这里只负责输入和表现。

const PLAYER_SCENE = preload("res://scenes/characters/player.tscn")
const FARM_TILE_SCENE = preload("res://scenes/props/farm_tile.tscn")
const TURNIP_SEED = preload("res://data/items/turnip_seed.tres")
const TURNIP = preload("res://data/items/turnip.tres")

const FARM_SIZE: int = 10
const TOOL_NAMES: Array[String] = ["锄地", "浇水", "播种"]

@onready var tool_label: Label = $FarmUI/ToolLabel

var current_tool: int = 0
var hovered_tile: Node2D = null


func _ready() -> void:
	# ================= 1. 生成玩家 =================
	var player = PLAYER_SCENE.instantiate()
	player.global_position = Vector2(500, 300)  # 家园固定出生点
	add_child(player)

	# HUD 已经放在 home.tscn 的 HUDLayer 节点里，这里不要再生成，避免出现两个 HUD。

	# ================= 2. 生成农田网格 =================
	for x in FARM_SIZE:
		for y in FARM_SIZE:
			var tile = FARM_TILE_SCENE.instantiate()
			$FarmArea/TileGrid.add_child(tile)
			tile.init_tile(Vector2i(x, y))

	FarmManager.tile_updated.connect(_on_tile_updated)
	_update_tool_label()


func _process(_delta: float) -> void:
	# 每帧检测鼠标所在格子，控制高亮
	var grid_pos := _mouse_grid_pos()
	var found_tile: Node2D = _find_tile(grid_pos)

	if found_tile != hovered_tile:
		if hovered_tile:
			hovered_tile.set_highlight(false)
		hovered_tile = found_tile
		if hovered_tile:
			hovered_tile.set_highlight(true)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed:
		if event.keycode == KEY_1:
			_set_tool(0)
		elif event.keycode == KEY_2:
			_set_tool(1)
		elif event.keycode == KEY_3:
			_set_tool(2)

	if event is InputEventMouseButton and event.pressed:
		var grid_pos := _mouse_grid_pos()
		if event.button_index == MOUSE_BUTTON_LEFT:
			_interact_with_grid(grid_pos)
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			_harvest_at(grid_pos)


# ================= 工具与操作 =================

func _set_tool(tool_index: int) -> void:
	current_tool = tool_index
	_update_tool_label()


func _update_tool_label() -> void:
	if is_instance_valid(tool_label):
		tool_label.text = "工具：%s    [1] 锄地  [2] 浇水  [3] 播种  [右键] 收获" % TOOL_NAMES[current_tool]


func _interact_with_grid(grid_pos: Vector2i) -> void:
	if not _in_bounds(grid_pos):
		return

	match current_tool:
		0:
			FarmManager.till_tile(grid_pos)
		1:
			FarmManager.water_tile(grid_pos)
		2:
			_plant_seed(grid_pos)


## 播种前先检查背包里有没有种子，成功后再扣 1 颗。
func _plant_seed(grid_pos: Vector2i) -> void:
	var seed_count: int = InventoryManager.items.get(TURNIP_SEED, 0)
	if seed_count <= 0:
		print("❌ 没有萝卜种子了")
		return

	if FarmManager.plant_seed(grid_pos, "turnip"):
		InventoryManager.remove_item(TURNIP_SEED, 1)
		print("🌱 种下了 1 颗萝卜种子，剩余：", seed_count - 1)
	else:
		print("❌ 这块地还没锄，或者已经种了作物")


## 收获成熟作物（右键）。目前只有萝卜一种作物。
func _harvest_at(grid_pos: Vector2i) -> void:
	if not _in_bounds(grid_pos):
		return

	var crop_id := FarmManager.harvest(grid_pos)
	if crop_id == "":
		return

	if crop_id == "turnip":
		InventoryManager.add_item(TURNIP, 1)
		print("🌾 收获了 1 个萝卜")


# ================= 辅助函数 =================

## 鼠标位置 -> 农田格子坐标。必须减去 FarmArea 的偏移。
func _mouse_grid_pos() -> Vector2i:
	var local_pos: Vector2 = get_global_mouse_position() - $FarmArea.global_position
	return Vector2i(
		floori(local_pos.x / FarmManager.TILE_SIZE),
		floori(local_pos.y / FarmManager.TILE_SIZE)
	)


func _in_bounds(grid_pos: Vector2i) -> bool:
	return grid_pos.x >= 0 and grid_pos.x < FARM_SIZE \
		and grid_pos.y >= 0 and grid_pos.y < FARM_SIZE


func _find_tile(grid_pos: Vector2i) -> Node2D:
	for tile in $FarmArea/TileGrid.get_children():
		if tile.grid_pos == grid_pos:
			return tile
	return null


func _on_tile_updated(grid_pos: Vector2i) -> void:
	var tile := _find_tile(grid_pos)
	if tile:
		tile.update_visual()
