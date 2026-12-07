extends Panel

var item_in_slot: BattleItem = null
var is_occupied: bool = false # 是否被其他多格物品覆盖了

# 获取自己在网格里的编号
func get_slot_index() -> int:
	return get_index()

# 获取真正的战斗场景（通过分组来找，不再是 current_scene）
func get_battle_scene() -> Node:
	return get_tree().get_first_node_in_group("battle_scene")

# 判断能不能放
func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
	if is_occupied or item_in_slot != null: 
		return false
		
	if data is BattleItem:
		var target_size = data.my_data.grid_size
		var battle_scene = get_battle_scene()
		
		if battle_scene and battle_scene.has_method("can_place_item"):
			return battle_scene.can_place_item(get_slot_index(), target_size)
		return true
	return false

# 松手放下时
func _drop_data(_at_position: Vector2, data: Variant) -> void:
	if data is BattleItem:
		item_in_slot = data
		data.reparent(self) 
		data.position = Vector2.ZERO 
		data.size = Vector2(50 * data.my_data.grid_size.x, 50 * data.my_data.grid_size.y)
		
		var target_size = data.my_data.grid_size
		var start_index = get_slot_index()
		var battle_scene = get_battle_scene()
		
		if battle_scene:
			# ⚠️ 给旁边被覆盖的格子加锁
			for y in range(target_size.y):
				for x in range(target_size.x):
					var current_idx = start_index + x + (y * 4) # 4是列数
					var slot = battle_scene.get_node("PlayerGrid").get_child(current_idx)
					slot.is_occupied = true
					slot.modulate = Color(0.5, 0.5, 0.5) # 被占用的格子变暗
		
		print("物品放下，占据了 ", target_size.x * target_size.y, " 个格子！")
