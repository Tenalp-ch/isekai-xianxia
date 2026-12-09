extends Node

## 存档管理（单例）。
## 存档格式：user://isekai_save.json
## 设计原则：
##   1. 背包只存物品 id + 数量，读档时按 id 找回 ItemData 资源；
##   2. 缺字段/旧存档尽量容错，不让一次坏档直接卡死游戏。

const SAVE_PATH := "user://isekai_save.json"
const ITEM_DIR := "res://data/items"
const DEFAULT_SCENE := "res://scenes/levels/playground.tscn"

## 物品 id -> ItemData，首次读档时建立，避免每次 load 都遍历目录。
var _item_index: Dictionary = {}
var _item_index_built: bool = false


# ================= 保存游戏 =================

func save_game() -> void:
	var scene := get_tree().current_scene
	if scene == null:
		push_warning("SaveManager：当前没有场景，无法存档")
		return

	var save_data := {
		"version": 1,
		"time": TimeManager.total_minutes,
		"scene": scene.scene_file_path,
		"game_state": {
			"last_pos_x": GameState.last_world_position.x,
			"last_pos_y": GameState.last_world_position.y,
			"has_saved": GameState.has_saved_position,
		},
		"player_stats": {
			"gold": PlayerStats.gold,
			"current_hp": PlayerStats.current_hp,
		},
		"inventory": _serialize_inventory(),
		"farm": FarmManager.save_data(),
		"team": TeamManager.save_data(),
	}

	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		push_error("保存失败，无法写入文件：%s" % SAVE_PATH)
		return

	file.store_string(JSON.stringify(save_data, "\t"))
	file.close()
	print("💾 游戏已保存：", SAVE_PATH)


# ================= 读取游戏 =================

func load_game() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		print("❌ 没有找到存档文件：", SAVE_PATH)
		return

	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		push_error("读档失败，无法打开文件：%s" % SAVE_PATH)
		return
	var json_text := file.get_as_text()
	file.close()

	var json := JSON.new()
	if json.parse(json_text) != OK:
		push_error("存档文件损坏：%s（第 %d 行）" % [SAVE_PATH, json.get_error_line()])
		return
	if json.data is not Dictionary:
		push_error("存档格式不正确：根节点不是 Dictionary")
		return

	var data: Dictionary = json.data

	# 1. 恢复时间
	TimeManager.total_minutes = float(data.get("time", 360.0))
	_recalculate_time(TimeManager.total_minutes)

	# 2. 恢复大世界坐标记录
	var game_state: Dictionary = data.get("game_state", {})
	GameState.last_world_position = Vector2(
		float(game_state.get("last_pos_x", 500.0)),
		float(game_state.get("last_pos_y", 300.0))
	)
	GameState.has_saved_position = bool(game_state.get("has_saved", false))

	# 3. 恢复玩家属性
	var stats: Dictionary = data.get("player_stats", {})
	PlayerStats.gold = max(0, int(stats.get("gold", 0)))
	PlayerStats.gold_changed.emit(PlayerStats.gold)
	PlayerStats.current_hp = clampi(int(stats.get("current_hp", PlayerStats.max_hp)), 0, PlayerStats.max_hp)
	PlayerStats.hp_changed.emit(PlayerStats.current_hp, PlayerStats.max_hp)

	# 4. 恢复背包
	_deserialize_inventory(data.get("inventory", {}))

	# 5. 恢复农田
	FarmManager.load_data(data.get("farm", {}))

	# 6. 恢复队伍配置与技能背包
	TeamManager.load_data(data.get("team", {}))

	# 7. 切回保存时的场景
	var scene_path := str(data.get("scene", DEFAULT_SCENE))
	if scene_path == "" or not ResourceLoader.exists(scene_path):
		scene_path = DEFAULT_SCENE
	print("🔄 正在读取存档并重返场景: ", scene_path)
	get_tree().change_scene_to_file(scene_path)


func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)


# ================= 背包序列化 =================

## 把 Resource 字典转成可以存为 JSON 的“id -> 数量”字典。
func _serialize_inventory() -> Dictionary:
	var inv_data := {}
	for item_data in InventoryManager.items:
		if item_data == null or item_data.id == "":
			push_warning("SaveManager：有物品没有 id，已跳过（不会写入存档）")
			continue
		inv_data[item_data.id] = InventoryManager.items[item_data]
	return inv_data


## 读档时通过 id 重新加载 ItemData。
## 不再假设“文件名 == id”，而是扫描 data/items 目录建立索引，
## 这样 wood_shield 这类 id 与文件名不一致的资源也能正确读回。
func _deserialize_inventory(inv_data: Dictionary) -> void:
	if inv_data is not Dictionary:
		push_warning("SaveManager：存档里的 inventory 不是字典，已跳过")
		return

	InventoryManager.items.clear()
	_build_item_index()

	for item_id in inv_data:
		var amount := int(inv_data[item_id])
		if amount <= 0:
			continue
		var data: ItemData = _item_index.get(str(item_id))
		if data == null:
			push_warning("SaveManager：找不到物品 id「%s」，已跳过" % str(item_id))
			continue
		InventoryManager.items[data] = amount

	InventoryManager.inventory_changed.emit()


## 建立 id -> ItemData 索引。
func _build_item_index() -> void:
	if _item_index_built:
		return
	_item_index_built = true
	_item_index.clear()

	var dir := DirAccess.open(ITEM_DIR)
	if dir == null:
		push_warning("SaveManager：打不开物品目录 ", ITEM_DIR)
		return

	for file_name in dir.get_files():
		if not file_name.ends_with(".tres"):
			continue
		var res = load(ITEM_DIR + "/" + file_name)
		if res is ItemData:
			if res.id != "":
				_item_index[res.id] = res
			else:
				push_warning("SaveManager：物品资源缺少 id：", file_name)


# ================= 内部辅助函数 =================

## 根据总分钟数重新推算天、时、分
func _recalculate_time(total_mins: float) -> void:
	var total_int := int(total_mins)
	TimeManager.current_day = (total_int / 1440) + 1  # 一天 1440 分钟
	var remainder := total_int % 1440
	TimeManager.current_hour = remainder / 60
	TimeManager.current_minute = remainder % 60
	TimeManager.time_changed.emit(
		TimeManager.current_day,
		TimeManager.current_hour,
		TimeManager.current_minute
	)
