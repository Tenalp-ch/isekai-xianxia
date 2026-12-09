extends CanvasLayer

@onready var gold_label: Label = $Panel/GoldLabel
@onready var buy_list: VBoxContainer = $Panel/BuyList
@onready var sell_list: VBoxContainer = $Panel/SellList
@onready var close_btn: Button = $Panel/Button

# 预加载数据
const SEED_DATA = preload("res://data/items/turnip_seed.tres")
const CROP_DATA = preload("res://data/items/turnip.tres")

func _ready() -> void:
	# 连接金币变化信号，实时刷新
	PlayerStats.gold_changed.connect(_on_gold_changed)
	_update_gold_text()
	
	# 生成买卖按钮
	_generate_ui()
	
	# 关闭按钮
	close_btn.pressed.connect(_on_close_pressed)

func _update_gold_text() -> void:
	gold_label.text = "金币: " + str(PlayerStats.gold)

func _on_gold_changed(_current_gold: int) -> void:
	_update_gold_text()

func _generate_ui() -> void:
	# --- 1. 买种子 ---
	var buy_btn = Button.new()
	buy_btn.text = "买 萝卜种子 (10 金币)"
	buy_btn.pressed.connect(_on_buy_seed)
	buy_list.add_child(buy_btn)
	
	# --- 2. 卖萝卜 ---
	var sell_btn = Button.new()
	sell_btn.text = "卖 新鲜萝卜 (20 金币)"
	sell_btn.pressed.connect(_on_sell_crop)
	sell_list.add_child(sell_btn)

# 买种子逻辑
func _on_buy_seed() -> void:
	if PlayerStats.gold >= 10:
		PlayerStats.add_gold(-10) # 扣除金币
		InventoryManager.add_item(SEED_DATA, 1) # 加进背包
		print("🛒 买到了 1 颗萝卜种子！")
	else:
		print("❌ 金币不足！")

# 卖萝卜逻辑
func _on_sell_crop() -> void:
	if InventoryManager.items.has(CROP_DATA) and InventoryManager.items[CROP_DATA] > 0:
		InventoryManager.remove_item(CROP_DATA, 1) # 扣除背包里的萝卜
		PlayerStats.add_gold(20) # 增加金币
		print("💰 卖出了 1 个萝卜，获得 20 金币！")
	else:
		print("❌ 背包里没有萝卜可以卖！")

func _on_close_pressed() -> void:
	# 恢复玩家移动/交互，然后把商店自己从场景树里移除
	var player = get_tree().get_first_node_in_group("player")
	if player:
		if player.has_method("unfreeze_player"):
			player.unfreeze_player()
		else:
			player.set_physics_process(true)
	queue_free()


func _unhandled_input(event: InputEvent) -> void:
	# 支持 ESC 关闭商店；拦住输入，避免同一次按键又触发场景里的其他交互
	if event.is_action_pressed("ui_cancel"):
		_on_close_pressed()
		get_viewport().set_input_as_handled()
