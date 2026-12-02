extends CharacterBody3D

var player_node: Node3D = null

func _ready():
	# 等待一帧，确保场景全部加载完毕
	await get_tree().process_frame
	# 全局搜索名叫 Player 的节点
	player_node = get_tree().current_scene.find_child("Player", true, false)
	
	if player_node:
		print("✅ NPC 启动成功，已锁定玩家！")
	else:
		print("❌ 致命错误：找不到名字叫 Player 的节点！")

func _physics_process(delta: float) -> void:
	# 重力，防止悬空
	if not is_on_floor():
		velocity.y -= 9.8 * delta
	move_and_slide()
	
	# 如果找到了玩家
	if player_node:
		# 计算 NPC 到玩家的距离
		var distance = global_position.distance_to(player_node.global_position)
		
		# 只要距离小于 3 米，就认为玩家在身边
		if distance < 3.0:
			# 如果此时按下了 E 键
			if Input.is_action_just_pressed("interact"):
				print("👉 触发对话！准备弹 UI！")
				
				# 在场景中寻找 UI
				var ui = get_tree().current_scene.find_child("DialogueUI", true, false)
				if ui:
					# 找到了 UI，调用显示文本的函数
					ui.show_text("你好，少侠！这附近有山贼出没...")
				else:
					print("⚠️ 没找到 DialogueUI 节点，请检查关卡里有没有实例化 UI！")
