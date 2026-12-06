extends Control

@onready var player_hp_bar: ProgressBar = $PlayerHP
@onready var enemy_hp_bar: ProgressBar = $EnemyHP
@onready var battle_log: RichTextLabel = $BattleLog
@onready var item_tray: HBoxContainer = $ItemTray 

var player_max_hp: int = 100
var player_hp: int = 100
var enemy_max_hp: int = 100
var enemy_hp: int = 100
var is_battle_over: bool = false
var enemy_attack_timer: float = 0.0

const BATTLE_SLOT_SCENE = preload("res://scenes/ui/battle_slot.tscn")
const BATTLE_ITEM_SCENE = preload("res://scenes/ui/battle_item.tscn")

func _ready() -> void:
	player_hp_bar.max_value = player_max_hp
	player_hp_bar.value = player_hp
	enemy_hp_bar.max_value = enemy_max_hp
	enemy_hp_bar.value = enemy_hp
	battle_log.text = "战斗开始！请把武器拖入左侧网格。\n"
	
	generate_grid_slots()
	
	# ⚠️ 新增：从全局背包加载物品！
	load_inventory_to_tray()

func generate_grid_slots() -> void:
	for i in range(16):
		var slot = BATTLE_SLOT_SCENE.instantiate()
		$PlayerGrid.add_child(slot)

# ⚠️ 核心升级：读取全局背包
func load_inventory_to_tray() -> void:
	# 遍历玩家背包里的所有物品
	for item_data in InventoryManager.items:
		var amount = InventoryManager.items[item_data]
		# 如果是装备（非消耗品），就生成到拖拽区
		if not item_data.is_consumable:
			for i in range(amount):
				var item_ui = BATTLE_ITEM_SCENE.instantiate()
				item_tray.add_child(item_ui)
				item_ui.setup(item_data)

# 每一帧的战斗计算
func _process(delta: float) -> void:
	if is_battle_over: return
	
	# 1. 玩家攻击
	var total_player_damage = 0
	for slot in $PlayerGrid.get_children():
		if "item_in_slot" in slot and slot.item_in_slot != null:
			var weapon = slot.item_in_slot
			if weapon.my_data.damage > 0:
				var current_cd = weapon.get_meta("current_cd", 0.0)
				current_cd += delta
				
				if current_cd >= weapon.my_data.attack_cooldown:
					current_cd = 0.0 
					total_player_damage += weapon.my_data.damage
					weapon.modulate = Color.RED
					create_tween().tween_property(weapon, "modulate", Color.WHITE, 0.2)
				
				weapon.set_meta("current_cd", current_cd)
	
	if total_player_damage > 0:
		enemy_hp -= total_player_damage
		enemy_hp_bar.value = enemy_hp
		battle_log.add_text("你的装备造成了 " + str(total_player_damage) + " 点伤害！\n")
		check_battle_end()

	# 2. 敌人攻击
	enemy_attack_timer += delta
	if enemy_attack_timer >= 2.0:
		enemy_attack_timer = 0.0
		
		var total_armor = 0
		for slot in $PlayerGrid.get_children():
			if "item_in_slot" in slot and slot.item_in_slot != null:
				total_armor += slot.item_in_slot.my_data.armor
		
		var raw_damage = randi_range(8, 15)
		var final_damage = max(1, raw_damage - total_armor)
		
		player_hp -= final_damage
		player_hp_bar.value = player_hp
		battle_log.add_text("敌人造成了 " + str(raw_damage) + " 点，护甲抵挡 " + str(total_armor) + "，实际受伤 " + str(final_damage) + "！\n")
		check_battle_end()

func check_battle_end() -> void:
	if enemy_hp <= 0 and not is_battle_over:
		is_battle_over = true
		battle_log.add_text("🎉 胜利！\n")
		
		await get_tree().create_timer(2.0).timeout
		
		if TowerManager.current_node_id == "boss":
			TowerManager.is_tower_active = false 
			TowerManager.reset_progress()
			battle_log.add_text("地下城通关！返回大地图...\n")
		else:
			battle_log.add_text("返回爬塔地图...\n")
			
		get_tree().change_scene_to_file("res://scenes/levels/playground.tscn")
