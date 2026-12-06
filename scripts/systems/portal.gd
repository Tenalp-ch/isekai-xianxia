extends StaticBody2D

@export_file("*.tscn") var target_scene_path: String # 目标场景路径
@export var target_spawn_name: String # 目标出生点名字

# 玩家按空格触发的交互
func interact() -> void:
	if target_scene_path == "":
		print("错误：没有设置目标场景！")
		return
		
	print("准备传送至: ", target_scene_path)
	# 调用全局管理器切换场景
	SceneManager.change_scene(target_scene_path, target_spawn_name)
