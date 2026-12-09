extends CharacterBody2D

## 世界里的史莱姆。
## 行为：
##   1. 以出生点为中心小范围巡逻；
##   2. 玩家进入 aggro_range 且没有跑太远时追击；
##   3. 贴身时把 encounter_id 交给 BattleManager，判定秒杀/进入背包乱斗；
##   4. 死亡表现（奖励由 BattleManager 统一发）。
##
## 同一个场景可以放多只，通过 encounter_id 区分遭遇组。

@export var encounter_id: String = "slime_pack"
@export var max_hp: int = 45
@export var aggro_range: float = 110.0
@export var move_speed: float = 32.0
@export var contact_range: float = 26.0
@export var chase_enabled: bool = true

@export_group("巡逻")
@export var patrol_enabled: bool = true
@export var patrol_radius: float = 48.0
@export var patrol_pause: float = 1.2
## 玩家离出生点超过这个距离，怪物就放弃追击
@export var leash_range: float = 150.0

var current_hp: int
var _player: Node2D = null
var _wait: float = 0.0

var _home: Vector2 = Vector2.ZERO
var _patrol_target: Vector2 = Vector2.ZERO
var _patrol_timer: float = 0.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	current_hp = max_hp
	_home = global_position
	_patrol_target = _home
	_rng.randomize()
	_pick_patrol_target()


func get_encounter_id() -> String:
	return encounter_id


func _physics_process(delta: float) -> void:
	if _wait > 0.0:
		_wait -= delta
		velocity = Vector2.ZERO
		return

	if BattleManager.is_battle_active():
		velocity = Vector2.ZERO
		return

	if not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as Node2D

	var player_distance := 99999.0
	var player_near_home := false
	if is_instance_valid(_player):
		player_distance = global_position.distance_to(_player.global_position)
		player_near_home = _player.global_position.distance_to(_home) <= leash_range

	# ---------- 追击 ----------
	if chase_enabled and is_instance_valid(_player) \
			and player_distance <= aggro_range and player_near_home:
		if player_distance > contact_range:
			velocity = (_player.global_position - global_position).normalized() * move_speed
			move_and_slide()
		else:
			velocity = Vector2.ZERO
			if BattleManager.try_encounter(encounter_id, self, false):
				_wait = 3.0
			else:
				# 战败保护期/战斗进行中，避免每帧重复调用
				_wait = 1.0
		return

	# ---------- 巡逻 ----------
	if patrol_enabled:
		_patrol(delta)
	else:
		velocity = Vector2.ZERO


func _patrol(delta: float) -> void:
	_patrol_timer -= delta

	# 离开巡逻范围就回家
	if global_position.distance_to(_home) > patrol_radius + 24.0:
		_patrol_target = _home

	if _patrol_timer <= 0.0 or global_position.distance_to(_patrol_target) < 4.0:
		_pick_patrol_target()
		_patrol_timer = patrol_pause + _rng.randf_range(0.4, 1.2)

	var to_target := _patrol_target - global_position
	if to_target.length() > 2.0:
		velocity = to_target.normalized() * move_speed * 0.45
		move_and_slide()
	else:
		velocity = Vector2.ZERO


func _pick_patrol_target() -> void:
	var angle := _rng.randf_range(0.0, TAU)
	var distance := _rng.randf_range(8.0, patrol_radius)
	_patrol_target = _home + Vector2(cos(angle), sin(angle)) * distance


func take_damage(amount: int) -> void:
	current_hp -= amount
	print("史莱姆受伤，剩余血量：", current_hp)

	modulate = Color.RED
	await get_tree().create_timer(0.1).timeout

	if current_hp > 0:
		modulate = Color.WHITE
	else:
		die()


func die() -> void:
	# 金币/种子奖励统一由 BattleManager 发放，这里只负责消失动画，避免重复奖励。
	print("史莱姆死亡")
	modulate = Color.WHITE

	var tween := create_tween()
	tween.tween_property(self, "scale", Vector2.ZERO, 0.2)
	await tween.finished
	queue_free()
