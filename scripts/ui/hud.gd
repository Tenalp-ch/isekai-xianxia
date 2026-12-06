extends CanvasLayer

@onready var hp_bar: ProgressBar = $ProgressBar

func _ready() -> void:
	# 初始状态
	hp_bar.max_value = PlayerStats.max_hp
	hp_bar.value = PlayerStats.current_hp
	# 监听玩家血量变化
	PlayerStats.hp_changed.connect(_on_hp_changed)

func _on_hp_changed(current_hp: int, max_hp: int) -> void:
	hp_bar.max_value = max_hp
	hp_bar.value = current_hp
