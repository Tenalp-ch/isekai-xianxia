extends Node

signal hp_changed(current_hp: int, max_hp: int)

var max_hp: int = 100
var current_hp: int = 100

func take_damage(amount: int) -> void:
	current_hp = max(0, current_hp - amount)
	hp_changed.emit(current_hp, max_hp)

func heal(amount: int) -> void:
	current_hp = min(max_hp, current_hp + amount)
	hp_changed.emit(current_hp, max_hp)
	print("回血成功！当前血量：", current_hp)
