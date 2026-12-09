extends Panel

## 战斗棋格上的角色/怪物棋子。
## 玩家棋子可在备战阶段拖动；点击棋子打开详情面板。
## 点击和拖拽用 _dragging 区分，避免“按下就打开面板”影响拖拽。

signal clicked(kind: String, unit_id: String, index: int)

var kind: String = "player"       # player / monster
var unit_id: String = ""          # 玩家 character_id；怪物为空
var index: int = -1               # 怪物序号；玩家为格子下标
var display_name: String = ""
var draggable: bool = false
var compact: bool = true

var _name_label: Label
var _hp_bar: ProgressBar
var _hp_value: int = 1
var _hp_max: int = 1
var _mp_value: int = 0
var _mp_max: int = 0
var _dead: bool = false

var _pressed: bool = false
var _dragging: bool = false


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
	_name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_name_label.add_theme_font_size_override("font_size", 8 if compact else 9)
	_name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(_name_label)

	_hp_bar = ProgressBar.new()
	_hp_bar.custom_minimum_size = Vector2(0, 4)
	_hp_bar.show_percentage = false
	_hp_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(_hp_bar)

	_refresh()


func setup(p_kind: String, p_unit_id: String, p_index: int, p_name: String,
		p_draggable: bool, p_color: Color, hp: int, max_hp: int, mp: int, max_mp: int) -> void:
	kind = p_kind
	unit_id = p_unit_id
	index = p_index
	display_name = p_name
	draggable = p_draggable
	_hp_value = hp
	_hp_max = maxi(1, max_hp)
	_mp_value = mp
	_mp_max = max_mp
	self_modulate = p_color
	_dead = hp <= 0
	if is_node_ready():
		_refresh()


func set_vitals(hp: int, max_hp: int, mp: int, max_mp: int) -> void:
	_hp_value = hp
	_hp_max = maxi(1, max_hp)
	_mp_value = mp
	_mp_max = max_mp
	_dead = hp <= 0
	_refresh()


func _refresh() -> void:
	if _name_label == null:
		return
	_name_label.text = display_name
	_hp_bar.max_value = _hp_max
	_hp_bar.value = maxi(0, _hp_value)
	_hp_bar.modulate = Color(0.45, 0.9, 0.5) if not _dead else Color(0.5, 0.5, 0.5)
	modulate = Color(1, 1, 1, 0.4) if _dead else Color.WHITE
	tooltip_text = "%s\nHP %d/%d  MP %d/%d" % [display_name, _hp_value, _hp_max, _mp_value, _mp_max]


func _get_drag_data(_at_position: Vector2) -> Variant:
	if not draggable or kind != "player":
		return null

	# 开始拖拽，取消这次按下产生的点击
	_pressed = false
	_dragging = true

	var preview := PanelContainer.new()
	preview.custom_minimum_size = Vector2(64, 28)
	var label := Label.new()
	label.text = display_name
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 10)
	preview.add_child(label)
	set_drag_preview(preview)

	return {"kind": "player", "character_id": unit_id}


func _notification(what: int) -> void:
	if what == NOTIFICATION_DRAG_END:
		_dragging = false


## 棋子覆盖在格子上，拖到“已有人”的格子时把拖放转发给父格子，
## 这样才能实现两个角色交换站位。
func _can_drop_data(at_position: Vector2, data: Variant) -> bool:
	var parent := get_parent()
	if parent and parent.has_method("_can_drop_data"):
		return parent._can_drop_data(at_position, data)
	return false


func _drop_data(at_position: Vector2, data: Variant) -> void:
	var parent := get_parent()
	if parent and parent.has_method("_drop_data"):
		parent._drop_data(at_position, data)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_pressed = true
			accept_event()
		else:
			if _pressed and not _dragging:
				clicked.emit(kind, unit_id, index)
			_pressed = false
			accept_event()
