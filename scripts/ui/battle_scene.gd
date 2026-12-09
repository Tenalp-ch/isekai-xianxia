extends Control

# ⚠️ 核心：必须发出这个信号，外面的 ARPG 世界才能知道战斗结束了！
signal battle_finished(is_victory: bool)

@onready var player_label: Label = $Label
@onready var enemy_label: Label = $Label2 # 假设你改了名字
@onready var grid: GridContainer = $PlayerGrid
@onready var item_tray: HBoxContainer = $ItemTray

const SLOT_SCENE = preload("res://scenes/ui/battle_slot.tscn")
const ITEM_SCENE = preload("res://scenes/ui/battle_item.tscn")

var player_hp: int = 100
var enemy_hp: int = 100
var is_battle_over: bool = false

func _ready():
	# 1. 生成 16 个格子 (4x4)
	for i in range(16):
		grid.add_child(SLOT_SCENE.instantiate())
		
	# 2. 把玩家背包里的武器全倒出来，放在底部的物品栏里
	for item_data in InventoryManager.items:
		if item_data.damage > 0: # 只把武器拿出来
			var item_ui = ITEM_SCENE.instantiate()
			item_tray.add_child(item_ui)
			item_ui.setup(item_data)
			
	# 刷新 UI 文字
	update_ui()

func _process(delta):
	if is_battle_over: return
	
	# ⚠️ 核心：自动战斗逻辑
	var total_damage = 0
	
	# 遍历玩家网格里的武器
	for slot in grid.get_children():
		if slot.item_in_slot != null:
			var item = slot.item_in_slot
			item.current_cd += delta
			
			# 冷却时间到了就攻击
			if item.current_cd >= item.my_data.attack_cooldown:
				item.current_cd = 0.0
				total_damage += item.my_data.damage
				
				# 视觉反馈：武器闪烁
				item.modulate = Color.RED
				create_tween().tween_property(item, "modulate", Color.WHITE, 0.1)
	
	# 敌人受到伤害
	if total_damage > 0:
		enemy_hp -= total_damage
		update_ui()
		check_end()
		
	# 怪物每 2 秒反击一次 (这里写死怪物伤害为 5)
	# 实际项目中，应该传入 MonsterData 来定义怪物属性
	var enemy_timer = get_meta("enemy_timer", 0.0) + delta
	set_meta("enemy_timer", enemy_timer)
	if enemy_timer >= 2.0:
		set_meta("enemy_timer", 0.0)
		player_hp -= 5
		update_ui()
		check_end()

func update_ui():
	player_label.text = "玩家HP: " + str(player_hp)
	enemy_label.text = "敌人HP: " + str(enemy_hp)

func check_end():
	if enemy_hp <= 0:
		is_battle_over = true
		await get_tree().create_timer(1.0).timeout
		battle_finished.emit(true) # 胜利
	elif player_hp <= 0:
		is_battle_over = true
		await get_tree().create_timer(1.0).timeout
		battle_finished.emit(false) # 失败
