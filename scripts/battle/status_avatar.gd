extends Panel

## 左上/右上角的角色与怪物状态头像。
## 显示名字 + HP/MP 两条小条，点击打开详情面板。

signal clicked(kind: String, unit_id: String, index: int)

var kind: String = "player"
var unit_id: String = ""
var index: int = -1
var display_name: String = ""
var active: bool = true

var _name_label: Label
var _hp_bar: ProgressBar
var _mp_bar: ProgressBar
var _hp_value: int = 1
var _hp_max: int = 1
var _mp_value: int = 0
var _mp_max: int = 1


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build()


func _build() -> void:
	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.add_theme_constant_override("separation", 1)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(box)

	_name_label = Label.new()
	_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name_label.add_theme_font_size_override("font_size", 8)
	_name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(_name_label)

	_hp_bar = ProgressBar.new()
	_hp_bar.custom_minimum_size = Vector2(0, 4)
	_hp_bar.show_percentage = false
	_hp_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(_hp_bar)

	_mp_bar = ProgressBar.new()
	_mp_bar.custom_minimum_size = Vector2(0, 4)
	_mp_bar.show_percentage = false
	_mp_bar.modulate = Color(0.55, 0.72, 1.0)
	_mp_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(_mp_bar)

	_refresh()


func setup(p_kind: String, p_unit_id: String, p_index: int, p_name: String,
		p_active: bool, p_color: Color, hp: int, max_hp: int, mp: int, max_mp: int) -> void:
	kind = p_kind
	unit_id = p_unit_id
	index = p_index
	display_name = p_name
	active = p_active
	_hp_value = hp
	_hp_max = maxi(1, max_hp)
	_mp_value = mp
	_mp_max = maxi(1, max_mp)
	self_modulate = p_color
	if is_node_ready():
		_refresh()


func set_vitals(hp: int, max_hp: int, mp: int, max_mp: int) -> void:
	_hp_value = hp
	_hp_max = maxi(1, max_hp)
	_mp_value = mp
	_mp_max = maxi(1, max_mp)
	_refresh()


func _refresh() -> void:
	if _name_label == null:
		return
	_name_label.text = display_name
	_hp_bar.max_value = _hp_max
	_hp_bar.value = maxi(0, _hp_value)
	_mp_bar.max_value = _mp_max
	_mp_bar.value = maxi(0, _mp_value)
	tooltip_text = "%s\nHP %d/%d  MP %d/%d" % [display_name, _hp_value, _hp_max, _mp_value, _mp_max]
	modulate = Color(1, 1, 1, 0.4) if not active else Color.WHITE


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT \
			and not event.pressed:
		clicked.emit(kind, unit_id, index)
		accept_event()
