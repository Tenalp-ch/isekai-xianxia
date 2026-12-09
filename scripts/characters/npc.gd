extends StaticBody2D

## 可交互 NPC。目前商人 NPC 只负责打开商店。
## 注意：冻结/解冻玩家由 open_shop() 内部处理；
## 如果场景没有 open_shop()，这里只提示，绝不冻结玩家，避免卡死。

func interact() -> void:
	var current_scene = get_tree().current_scene
	if current_scene and current_scene.has_method("open_shop"):
		current_scene.open_shop()
	else:
		push_warning("NPC：当前场景没有 open_shop()，无法打开商店")
