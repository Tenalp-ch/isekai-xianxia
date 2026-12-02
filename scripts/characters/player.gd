extends CharacterBody3D

@export var speed: float = 5.0
@export var rotation_speed: float = 10.0 
var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")

# ⚠️ 请确保这里是你红色方块的确切名字！
@onready var model: Node3D = $Sprite3D 

func _ready():
	# 游戏启动时检查节点有没有找对
	if model == null:
		print("❌ 报错：没找到模型节点，请检查名字是不是叫 CSGBox3D")
	else:
		print("✅ 模型节点连接成功")

func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= gravity * delta

	# 这里使用的是官方的动作名
	var input_dir := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	
	# 打印按键检测状态（防止输出刷屏，只在有输入时打印）
	if input_dir != Vector2.ZERO:
		print("🎮 检测到按键输入: ", input_dir)
	
	# 直接使用世界坐标系
	var direction := Vector3(input_dir.x, 0, input_dir.y).normalized()
	
	if direction != Vector3.ZERO:
		velocity.x = direction.x * speed
		velocity.z = direction.z * speed
		
		var target_rotation = atan2(direction.x, direction.z)
		# 只旋转红色方块
		if model:
			model.rotation.y = lerp_angle(model.rotation.y, target_rotation, rotation_speed * delta)
	else:
		velocity.x = move_toward(velocity.x, 0, speed)
		velocity.z = move_toward(velocity.z, 0, speed)

	move_and_slide()
