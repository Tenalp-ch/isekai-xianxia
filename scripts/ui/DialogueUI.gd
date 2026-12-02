extends CanvasLayer

@onready var dialogue_label = $Control/Label # 换成你 Label 的路径
@onready var bg = $Control/ColorRect

# 游戏开始时隐藏对话框
func _ready():
	bg.hide()
	dialogue_label.hide()

# 显示对话的函数
func show_text(text: String):
	bg.show()
	dialogue_label.show()
	dialogue_label.text = text
