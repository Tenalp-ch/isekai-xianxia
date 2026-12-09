extends Panel

## 2×3 玩家阵型的一个格子。把角色棋子拖进来会发出信号。

signal character_dropped(character_id: String, slot_index: int)

var slot_index: int = -1
var accepts_drop: bool = false

var _hint: Label


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	custom_minimum_size = Vector2(42, 46)
	_hint = Label.new()
	_hint.text = "·"
	_hint.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_hint.add_theme_font_size_override("font_size", 10)
	_hint.modulate = Color(1, 1, 1, 0.35)
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_hint)


func setup(p_slot_index: int, p_accepts_drop: bool) -> void:
	slot_index = p_slot_index
	accepts_drop = p_accepts_drop


func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
	if not accepts_drop:
		return false
	if not (data is Dictionary):
		return false
	return str(data.get("kind", "")) == "player" and data.has("character_id")


func _drop_data(_at_position: Vector2, data: Variant) -> void:
	if not _can_drop_data(_at_position, data):
		return
	character_dropped.emit(str(data["character_id"]), slot_index)


func _gui_input(event: InputEvent) -> void:
	# 空格子被点击时不做任何事；点击由上面的棋子处理
	if event is InputEventMouseButton:
		accept_event()
