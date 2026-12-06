extends StaticBody2D

func interact() -> void:
	print("NPC触发了interact！") # 加上这句
	DialogueManager.show_dialogue("你好，旅行者。")
