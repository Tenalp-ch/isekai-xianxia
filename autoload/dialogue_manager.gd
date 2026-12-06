extends Node

# 定义一个信号，UI 监听这个信号
signal start_dialogue(text: String)

# 提供给 NPC 调用的接口
func show_dialogue(text: String) -> void:
	start_dialogue.emit(text)
