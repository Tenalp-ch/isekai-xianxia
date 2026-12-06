extends CharacterBody2D

# --- 核心参数 ---
@export var speed: float = 100.0  # 像素RPG移动速度

# --- 节点引用 ---
# 注意：这里的名字必须和你场景树里的节点名字完全对应，区分大小写！
@onready var sprite: Sprite2D = $Sprite2D 
@onready var interaction_area: Area2D = $InteractionArea

# --- 状态变量 ---
var nearby_interactable: Node = null # 当前靠近的可交互物体

func _ready() -> void:
	# 连接交互区域的信号
	interaction_area.body_entered.connect(_on_body_entered)
	interaction_area.body_exited.connect(_on_body_exited)

func _physics_process(_delta: float) -> void:
	# 1. 获取输入方向（自动归一化，斜向不会变快）
	var direction: Vector2 = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	
	# 2. 设置速度
	velocity = direction * speed
	
	# 3. 翻转精灵朝向（根据水平输入）
	if direction.x != 0:
		sprite.flip_h = direction.x < 0
	
	# 4. 核心移动方法：自动处理碰撞与滑动
	move_and_slide()

# --- 交互检测逻辑 ---
func _on_body_entered(body: Node) -> void:
	# 如果进入范围的物体有 interact() 方法，就记录下来
	if body.has_method("interact"):
		nearby_interactable = body
		print("进入交互范围，按 E（或空格）互动") # 调试用，之后可以换成UI提示

func _on_body_exited(body: Node) -> void:
	# 离开范围时清空记录
	if body == nearby_interactable:
		nearby_interactable = null
		print("离开交互范围")

# --- 交互输入逻辑 ---
func _unhandled_input(event: InputEvent) -> void:
	# 只有当按下按键，且附近有物体时才触发
	if event.is_action_pressed("ui_accept") and nearby_interactable:
		nearby_interactable.interact()
		# 告诉系统：这个按键我处理过了，UI层不要再处理了
		get_viewport().set_input_as_handled()
# 冻结玩家（禁止移动和交互）
func freeze_player() -> void:
	set_physics_process(false)
	$InteractionArea.monitoring = false # 关闭交互检测
	hide() # 隐藏玩家图片

# 解冻玩家（恢复移动）
func unfreeze_player() -> void:
	set_physics_process(true)
	$InteractionArea.monitoring = true
	show()
