extends Node

signal hp_changed(current_hp: int, max_hp: int)
signal gold_changed(current_gold: int)

var max_hp: int = 100
var current_hp: int = 100
var gold: int = 0

func take_damage(amount: int) -> void:
	current_hp = max(0, current_hp - amount)
	hp_changed.emit(current_hp, max_hp)

func heal(amount: int) -> void:
	current_hp = min(max_hp, current_hp + amount)
	hp_changed.emit(current_hp, max_hp)
	print("回血成功！当前血量：", current_hp)

# 增加金币（amount 可以为负数表示扣钱），并保证金币不会小于 0
func add_gold(amount: int) -> void:
	gold = max(0, gold + amount)
	gold_changed.emit(gold)
	print("💰 金币变化：", amount, "，当前总金币：", gold)

var base_power: int = 30

# 动态计算玩家战力：装备数量也要计入
func get_player_power() -> int:
	var total_power = base_power
	for item in InventoryManager.items:
		var amount: int = InventoryManager.items[item]
		if item.damage > 0:
			total_power += 20 * amount
		if item.armor > 0:
			total_power += 10 * amount
	return total_power
