extends Node2D


func _ready() -> void:
	# 1. 生成玩家
	var player_scene = preload("res://scenes/characters/player.tscn")
	var player = player_scene.instantiate()
	
	# 先赋一次坐标
	if GameState.has_saved_position:
		player.global_position = GameState.last_world_position
		print("📥 [大世界加载] 准备恢复到: ", GameState.last_world_position)
	else:
		player.global_position = Vector2(500, 300)
		
	# 必须加入场景树
	add_child(player)
	
	# ⚠️ 核心防错：等待一帧物理计算后，再强制把玩家拉回目标位置
	# 这能防止人物因为出生点刚好在墙里，被游戏引擎直接弹飞出去
	await get_tree().physics_frame 
	if GameState.has_saved_position:
		player.global_position = GameState.last_world_position
		if player.has_node("Camera2D"):
			player.get_node("Camera2D").reset_smoothing()
		print("✅ [大世界加载] 坐标恢复完毕: ", player.global_position)

	# 2. 生成 HUD
	var hud_scene = preload("res://scenes/ui/HUD.tscn") 
	add_child(hud_scene.instantiate())
