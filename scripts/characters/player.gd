extends CharacterBody2D

@export var speed: float = 100.0

@onready var sprite: Sprite2D = $Sprite2D
@onready var interaction_area: Area2D = $InteractionArea
@onready var attack_area: Area2D = $AttackArea

var nearby_interactable: Node = null
var is_attacking: bool = false
var original_attack_pos_x: float = 0.0

func _ready() -> void:
	# 记录攻击框的初始 X 坐标（用于翻转朝向）
	original_attack_pos_x = abs(attack_area.position.x)
	
	# 连接交互区域信号
	interaction_area.body_entered.connect(_on_body_entered)
	interaction_area.body_exited.connect(_on_body_exited)
	
	# 连接攻击区域信号
	attack_area.body_entered.connect(_on_attack_area_body_entered)

	# 攻击框默认关闭：只有按下攻击键的瞬间才开启，避免走路碰到怪物就进战斗
	attack_area.monitoring = false

func _physics_process(_delta: float) -> void:
	# 获取输入
	var direction: Vector2 = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	
	# 如果正在攻击，限制移动速度
	if is_attacking:
		velocity = direction * (speed * 0.3)
	else:
		velocity = direction * speed
		
	# 翻转精灵和攻击框
	if direction.x != 0:
		sprite.flip_h = direction.x < 0
		attack_area.position.x = original_attack_pos_x * (-1 if direction.x < 0 else 1)
		
	move_and_slide()

func _unhandled_input(event: InputEvent) -> void:
	# 被商店/队伍面板/战斗冻结时，不响应攻击和交互
	if not is_physics_processing():
		return

	# J 键攻击（战斗界面打开时忽略）
	if event is InputEventKey and event.pressed and event.keycode == KEY_J and not is_attacking and not BattleManager.is_battle_active():
		attack()
		
	# 空格/回车 交互
	if event.is_action_pressed("ui_accept") and nearby_interactable and not is_attacking:
		nearby_interactable.interact()
		get_viewport().set_input_as_handled()

# ================= 攻击与战斗分流 =================
func attack() -> void:
	if is_attacking or BattleManager.is_battle_active():
		return

	is_attacking = true
	print("挥剑！")
	
	# 开启攻击检测
	attack_area.monitoring = true
	
	# 视觉反馈：闪烁红光
	sprite.modulate = Color(1, 0.5, 0.5)
	
	# 0.2秒后结束攻击状态
	await get_tree().create_timer(0.2).timeout
	sprite.modulate = Color.WHITE
	attack_area.monitoring = false
	is_attacking = false

func _on_attack_area_body_entered(body: Node) -> void:
	# 新战斗系统：由 BattleManager 统一做战力判定和背包乱斗调度
	if body.has_method("get_encounter_id"):
		BattleManager.try_encounter(body.get_encounter_id(), body, true)
	elif body.has_method("take_damage"):
		# 兼容没有 encounter_id 的旧对象
		body.take_damage(9999)

# ================= 交互逻辑 =================
func _on_body_entered(body: Node) -> void:
	if body.has_method("interact"):
		nearby_interactable = body
		print("进入交互范围，按 E（或空格）互动")

func _on_body_exited(body: Node) -> void:
	if body == nearby_interactable:
		nearby_interactable = null
		print("离开交互范围")

# ================= 冻结/解冻（供 UI 调用） =================
# 只停移动和交互，不隐藏角色：商店/对话打开时角色仍然可见。
func freeze_player() -> void:
	set_physics_process(false)
	velocity = Vector2.ZERO
	nearby_interactable = null
	interaction_area.monitoring = false
	attack_area.monitoring = false

func unfreeze_player() -> void:
	set_physics_process(true)
	interaction_area.monitoring = true
	# 关闭商店时玩家可能还站在 NPC 旁边，重新扫描一次可交互对象
	_refresh_nearby_interactable.call_deferred()


func _refresh_nearby_interactable() -> void:
	nearby_interactable = null
	if not interaction_area.monitoring:
		return
	for body in interaction_area.get_overlapping_bodies():
		if body.has_method("interact"):
			nearby_interactable = body
			return
