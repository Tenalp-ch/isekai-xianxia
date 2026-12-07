extends Area2D

func _ready() -> void:
	body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node) -> void:
	if body.is_in_group("player"):
		print("进入特殊区域，准备开启爬塔！")
		
		var current_scene = get_tree().current_scene
		print("当前的主场景名字是：", current_scene.name) # ⚠️ 打印当前场景名字
		
		if current_scene.has_method("open_tower_ui"):
			print("✅ 找到方法了，正在呼叫大地图！")
			current_scene.open_tower_ui()
		else:
			print("❌ 拦截：当前场景找不到 open_tower_ui 这个方法！")
