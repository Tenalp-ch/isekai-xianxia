extends Panel

## 背包格子。支持把技能图标拖进来、右键移除。
## 每个格子记录自己属于哪个角色、第几格。

signal skill_dropped(character_id: String, slot_index: int, skill_id: String)
signal skill_removed(character_id: String, slot_index: int)

var character_id: String = ""
var slot_index: int = -1
var skill_id: String = ""
var read_only: bool = false

var _label: Label


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	custom_minimum_size = Vector2(36, 34)

	_label = Label.new()
	_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.add_theme_font_size_override("font_size", 9)
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_label)

	_refresh()


func setup(p_character_id: String, p_slot_index: int, p_skill_id: String, p_read_only: bool) -> void:
	character_id = p_character_id
	slot_index = p_slot_index
	skill_id = p_skill_id
	read_only = p_read_only
	if is_node_ready():
		_refresh()


func _refresh() -> void:
	if _label == null:
		return

	if skill_id == "":
		_label.text = "·"
		self_modulate = Color(0.55, 0.55, 0.6, 1.0)
		tooltip_text = "空格子：把技能拖到这里" if not read_only else "空格子"
		return

	var data := BattleContent.get_skill(skill_id)
	if data.is_empty():
		_label.text = "?"
		return

	_label.text = str(data.get("name", "?"))
	self_modulate = data.get("color", Color.WHITE)
	tooltip_text = "%s\n%s\n冷却：%.1f 秒\nMP 消耗：%d" % [
		str(data.get("name", "?")),
		str(data.get("desc", "")),
		float(data.get("cooldown", 1.0)),
		BattleContent.skill_mp_cost(skill_id),
	]


func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
	if read_only or skill_id != "":
		return false
	if not (data is Dictionary):
		return false
	if not data.has("skill_id") or not data.has("character_id"):
		return false
	return str(data["character_id"]) == character_id


func _drop_data(_at_position: Vector2, data: Variant) -> void:
	if not _can_drop_data(_at_position, data):
		return
	skill_id = str(data["skill_id"])
	_refresh()
	skill_dropped.emit(character_id, slot_index, skill_id)


func _gui_input(event: InputEvent) -> void:
	if read_only:
		return
	if event is InputEventMouseButton and event.pressed \
			and event.button_index == MOUSE_BUTTON_RIGHT and skill_id != "":
		skill_id = ""
		_refresh()
		skill_removed.emit(character_id, slot_index)
		accept_event()
