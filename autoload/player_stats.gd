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

# ⚠️ 新增：这就是你报错说找不到的函数
func add_gold(amount: int) -> void:
	gold += amount
	gold_changed.emit(gold)
	print("💰 获得金币：", amount, "，当前总金币：", gold)
var base_power: int = 30

# 动态计算玩家战力
func get_player_power() -> int:
	var total_power = base_power
	# 遍历背包，根据武器增加战力（假设物品里有 damage 属性）
	for item in InventoryManager.items:
		if item.damage > 0:
			total_power += 20
		# 装备了盾牌加防御
		if item.armor > 0:
			total_power += 10
	return total_power
