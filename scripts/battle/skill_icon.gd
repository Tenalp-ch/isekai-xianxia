extends Panel

## 技能栏里的可拖拽图标。
## 按住左键拖到背包格子即可装备；不响应单击，避免“按下就装备”抢走拖拽操作。

var character_id: String = ""
var skill_id: String = ""
var equipped: bool = false

var _label: Label


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	custom_minimum_size = Vector2(68, 24)
	_label = Label.new()
	_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.add_theme_font_size_override("font_size", 9)
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_label)
	_refresh()


func setup(p_character_id: String, p_skill_id: String, p_equipped: bool) -> void:
	character_id = p_character_id
	skill_id = p_skill_id
	equipped = p_equipped
	if is_node_ready():
		_refresh()


func _refresh() -> void:
	if _label == null:
		return
	var data := BattleContent.get_skill(skill_id)
	if data.is_empty():
		_label.text = "?"
		return

	_label.text = str(data.get("name", "?"))
	self_modulate = data.get("color", Color.WHITE)
	modulate = Color(1, 1, 1, 0.35) if equipped else Color.WHITE
	tooltip_text = "%s\n%s\n冷却：%.1f 秒\n战力：%d\nMP 消耗：%d" % [
		str(data.get("name", "?")),
		str(data.get("desc", "")),
		float(data.get("cooldown", 1.0)),
		int(data.get("power", 0)),
		BattleContent.skill_mp_cost(skill_id),
	]


func _get_drag_data(_at_position: Vector2) -> Variant:
	if equipped:
		return null

	var data := BattleContent.get_skill(skill_id)
	var preview := PanelContainer.new()
	preview.custom_minimum_size = Vector2(78, 26)
	var label := Label.new()
	label.text = str(data.get("name", skill_id))
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 10)
	preview.add_child(label)
	set_drag_preview(preview)

	return {"skill_id": skill_id, "character_id": character_id}
