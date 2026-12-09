extends Node2D

## 大世界关卡（主场景）。
## 职责：
##   1. 生成玩家，并恢复/初始化坐标；
##   2. 提供场景级交互入口（目前是商店）。
## HUD、背包、对话框等常驻 UI 都放在场景节点里，这里不再重复生成。

const PLAYER_SCENE = preload("res://scenes/characters/player.tscn")
const SHOP_SCENE = preload("res://scenes/ui/shop_ui.tscn")

## 当前打开的商店实例，用来防止重复打开。
var _shop_ui: Node = null


func _ready() -> void:
	# ================= 1. 生成玩家 =================
	var player = PLAYER_SCENE.instantiate()

	# 判断是否有存档坐标（从家园返回，或者读档）
	if GameState.has_saved_position:
		player.global_position = GameState.last_world_position
		print("📥 [大世界加载] 准备恢复到离开时的坐标: ", GameState.last_world_position)
	else:
		# 初次进入大世界的固定出生点
		player.global_position = Vector2(500, 300)
		print("ℹ️ [大世界加载] 初次进入，使用默认出生点")

	add_child(player)

	# 等待一帧物理计算后再把玩家拉回目标位置，防止出生点卡进墙里被弹飞
	await get_tree().physics_frame
	if GameState.has_saved_position:
		player.global_position = GameState.last_world_position
		if player.has_node("Camera2D"):
			player.get_node("Camera2D").reset_smoothing()
		print("✅ [大世界加载] 坐标恢复完毕: ", player.global_position)

	# 注意：HUD 已经在 playground.tscn 的 HUDLayer 节点里，不要再 add_child 一份。


# ================= 场景级交互 =================

## 打开商店。由 NPC 的 interact() 调用。
func open_shop() -> void:
	if is_instance_valid(_shop_ui):
		return

	var player = get_tree().get_first_node_in_group("player")
	if player and player.has_method("freeze_player"):
		player.freeze_player()

	_shop_ui = SHOP_SCENE.instantiate()
	add_child(_shop_ui)
	_shop_ui.tree_exited.connect(_on_shop_closed)


func _on_shop_closed() -> void:
	_shop_ui = null
