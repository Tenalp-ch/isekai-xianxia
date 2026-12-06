extends Area2D

func _ready() -> void:
	body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node) -> void:
	if body.is_in_group("player"):
		# 如果已经在爬塔了，就不重复触发
		if TowerManager.is_tower_active:
			return
			
		print("进入特殊区域，准备开启爬塔！")
		TowerManager.reset_progress() # 重置并开启状态
		
		# 实例化弹出爬塔UI
		var tower_ui = preload("res://scenes/ui/tower_map_ui.tscn").instantiate()
		get_tree().current_scene.add_child(tower_ui)
		
		# 暂停玩家移动
		body.set_physics_process(false)
