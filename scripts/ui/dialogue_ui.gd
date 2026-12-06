extends CanvasLayer

# 严格对应你节点树里的名字
@onready var panel: ColorRect = $Panel
@onready var label: Label = $Panel/MarginContainer/Label

var is_dialogue_active: bool = false # 记录当前是否正在对话

func _ready() -> void:
	# 1. 游戏一开始，隐藏对话框
	panel.hide()
	
	# 2. 监听全局管理器的信号
	if DialogueManager:
		DialogueManager.start_dialogue.connect(_on_start_dialogue)
	else:
		print("错误：找不到 DialogueManager 自动加载，请检查项目设置！")

# 接收到信号时触发
func _on_start_dialogue(text: String) -> void:
	panel.show()
	label.text = text
	is_dialogue_active = true
	
	# （可选）做个简单的透明度动画，让对话框弹出来更平滑
	panel.modulate.a = 0.0
	var tween = create_tween()
	tween.tween_property(panel, "modulate:a", 1.0, 0.2)

# 监听按键，用来关闭对话框
func _unhandled_input(event: InputEvent) -> void:
	# 如果对话框开着，并且按下了交互键（空格/回车）
	if is_dialogue_active and event.is_action_pressed("ui_accept"):
		panel.hide()
		is_dialogue_active = false
		
		# 【极其重要】拦截这个输入信号，防止玩家关掉对话框的同时又立刻触发下一次对话！
		get_viewport().set_input_as_handled()
