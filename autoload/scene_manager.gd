extends Node

var fade_rect: ColorRect

func _ready() -> void:
	# 1. 动态创建一个全屏的 CanvasLayer 和 黑色遮罩
	var canvas = CanvasLayer.new()
	canvas.layer = 100 # 层级设到最高，盖住所有UI
	add_child(canvas)
	
	fade_rect = ColorRect.new()
	fade_rect.color = Color.BLACK
	fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE # 允许鼠标穿透
	fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT) # 铺满全屏
	canvas.add_child(fade_rect)
	
	# 游戏开始时，遮罩是透明的
	fade_rect.modulate.a = 0.0

# 核心切换场景方法
func change_scene(target_scene_path: String, spawn_point_name: String = "") -> void:
	# 1. 黑屏淡入 (0.5秒)
	var tween_in = create_tween()
	tween_in.tween_property(fade_rect, "modulate:a", 1.0, 0.5)
	await tween_in.finished 
	
	# 2. 切换场景
	get_tree().change_scene_to_file(target_scene_path)
	
	# 3. 等待两帧，确保新场景完全就绪
	await get_tree().process_frame
	await get_tree().process_frame
	
	# 4. 寻找玩家并位移
	if spawn_point_name != "":
		# 关键修复：把找玩家和位移的逻辑，推迟到当前帧结束后执行
		_move_player_to_spawn.call_deferred(spawn_point_name)
			
	# 5. 黑屏淡出 (0.5秒)
	var tween_out = create_tween()
	tween_out.tween_property(fade_rect, "modulate:a", 0.0, 0.5)

# 新增一个专门处理位移的函数
func _move_player_to_spawn(spawn_point_name: String) -> void:
	var current_scene = get_tree().current_scene
	if current_scene:
		var player = get_tree().get_first_node_in_group("player")
		var spawn_node = current_scene.get_node_or_null(spawn_point_name) as Node2D
		
		if player and spawn_node:
			player.global_position = spawn_node.global_position
			print("成功传送到出生点：", spawn_point_name)
		else:
			print("警告：找到了场景，但没找到玩家或出生点！")
