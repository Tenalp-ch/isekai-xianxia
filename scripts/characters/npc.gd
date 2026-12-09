extends StaticBody2D

# 当玩家按空格交互时触发
func interact() -> void:
	print("打开了商人界面")
	
	# 获取主场景（playground）
	var current_scene = get_tree().current_scene
	if current_scene.has_method("open_shop"):
		current_scene.open_shop()

	# 锁住玩家移动
	var player = get_tree().get_first_node_in_group("player")
	if player:
		player.set_physics_process(false)
