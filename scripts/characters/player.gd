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

func _physics_process(_delta: float) -> void:
	# 1. 获取输入
	var direction: Vector2 = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	
	# 2. 如果正在攻击，限制移动速度
	if is_attacking:
		velocity = direction * (speed * 0.3)
	else:
		velocity = direction * speed
		
	# 3. 翻转精灵和攻击框
	if direction.x != 0:
		sprite.flip_h = direction.x < 0
		# 根据移动方向，把攻击框放到左边或右边
		attack_area.position.x = original_attack_pos_x * (-1 if direction.x < 0 else 1)
		
	# 4. 移动
	move_and_slide()

func _unhandled_input(event: InputEvent) -> void:
	# J 键攻击
	if event is InputEventKey and event.pressed and event.keycode == KEY_J and not is_attacking:
		attack()
		
	# ⚠️ 新增：K 键锄地
	if event is InputEventKey and event.pressed and event.keycode == KEY_K:
		till_soil()
		
	# 空格交互
	if event.is_action_pressed("ui_accept") and nearby_interactable and not is_attacking:
		nearby_interactable.interact()
		get_viewport().set_input_as_handled()

# ================= 攻击逻辑 =================
func attack() -> void:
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

# 攻击框碰到怪物
func _on_attack_area_body_entered(body: Node) -> void:
	if body.has_method("take_damage"):
		# 获取双方战力
		var player_power = PlayerStats.get_player_power()
		var enemy_power = body.get("monster_power") if body.get("monster_power") != null else 10
		
		# ⚠️ 核心判定：战力碾压！
		if player_power >= enemy_power:
			print("⚔️ 战力碾压！直接秒杀！")
			body.take_damage(9999) # 直接秒杀
		else:
			print("🚨 遭遇强敌！进入策略战斗！")
			trigger_battle(body)

# ================= 触发背包战斗 =================
var battle_layer_instance: CanvasLayer = null

func trigger_battle(monster_node: Node) -> void:
	if battle_layer_instance: return # 防止重复触发
	
	# 1. 暂停大世界（或暂时锁住玩家移动）
	set_physics_process(false)
	velocity = Vector2.ZERO
	
	# 2. 实例化战斗场景 (假设你之前保留了 battle_scene.tscn)
	var battle_scene = preload("res://scenes/ui/battle_scene.tscn").instantiate()
	battle_layer_instance = CanvasLayer.new()
	battle_layer_instance.layer = 50
	get_tree().current_scene.add_child(battle_layer_instance)
	battle_layer_instance.add_child(battle_scene)
	
	# 3. 监听战斗结束信号
	# 这里需要你确保 battle_scene.gd 里有一个 signal battle_finished(is_victory: bool)
	if battle_scene.has_signal("battle_finished"):
		battle_scene.battle_finished.connect(_on_battle_ended.bind(monster_node))

func _on_battle_ended(is_victory: bool, monster_node: Node) -> void:
	# 清理战斗场景
	if battle_layer_instance:
		battle_layer_instance.queue_free()
		battle_layer_instance = null
		
	# 恢复玩家状态
	set_physics_process(true)
	
	# 结算
	if is_victory:
		print("🎉 策略战斗胜利！")
		if is_instance_valid(monster_node):
			monster_node.take_damage(9999) # 怪物消失
	else:
		print("💀 战斗失败，扣血！")
		PlayerStats.take_damage(30) # 失败惩罚扣血
func _on_body_entered(body: Node) -> void:
	if body.has_method("interact"):
		nearby_interactable = body
		print("进入交互范围，按 E（或空格）互动")

func _on_body_exited(body: Node) -> void:
	if body == nearby_interactable:
		nearby_interactable = null
		print("离开交互范围")

# 提供给 UI 冻结玩家用的方法
func freeze_player() -> void:
	set_physics_process(false)
	interaction_area.monitoring = false
	hide()

func unfreeze_player() -> void:
	set_physics_process(true)
	interaction_area.monitoring = true
	show()
# 锄地逻辑
func till_soil() -> void:
	print("挥动锄头！")
	
	# 这里我们先不写具体的生成逻辑，交由主地图管理
	var current_scene = get_tree().current_scene
	if current_scene.has_method("spawn_soil"):
		# 把玩家脚下的坐标传过去（稍微往下偏移一点，看起来像在脚底）
		current_scene.spawn_soil(global_position + Vector2(0, 10))
