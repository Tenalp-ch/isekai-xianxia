extends CharacterBody2D

@export var max_hp: int = 30
@export var monster_power: int = 20 # ⚠️ 新增：怪物的战力（史莱姆比较弱）
var current_hp: int

# ⚠️ 新增：预加载种子数据
const SEED_DATA = preload("res://data/items/turnip_seed.tres")

func _ready() -> void:
	current_hp = max_hp

func take_damage(amount: int) -> void:
	current_hp -= amount
	print("史莱姆受伤，剩余血量：", current_hp)
	
	modulate = Color.RED
	await get_tree().create_timer(0.1).timeout
	
	if current_hp > 0:
		modulate = Color.WHITE
	else:
		die()

func die() -> void:
	print("史莱姆死亡！")
	
	# ⚠️ 新增：50% 概率掉落种子
	var rng = RandomNumberGenerator.new()
	rng.randomize()
	if rng.randf() < 0.5: # 50% 概率
		InventoryManager.add_item(SEED_DATA, 1)
		print("✨ 史莱姆掉落了 1 颗萝卜种子！")
	
	var tween = create_tween()
	tween.tween_property(self, "scale", Vector2.ZERO, 0.2)
	await tween.finished
	
	queue_free()
