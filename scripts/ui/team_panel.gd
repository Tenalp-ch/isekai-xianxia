extends CanvasLayer

## 大世界队伍面板。
## 功能：
##   - 查看每名角色的 HP/MP、战力、当前技能背包（战备）
##   - 上阵/下阵
##   - 使用血瓶（消耗背包里的血瓶）
##   - 在家园休息，全队 HP/MP 回满
##
## 由 HUD 的“队伍(T)”按钮或 T 键打开；关闭时由 HUD 负责解冻玩家。

signal closed

const POTION_HP = preload("res://data/items/potion_hp.tres")

@onready var _members_list: VBoxContainer = $Panel/Root/Scroll/MembersList
@onready var _toggle_row: HFlowContainer = $Panel/Root/ToggleRow
@onready var _potion_label: Label = $Panel/Root/TitleRow/PotionLabel
@onready var _rest_button: Button = $Panel/Root/Footer/RestButton
@onready var _status_label: Label = $Panel/Root/Footer/StatusLabel
@onready var _close_button: Button = $Panel/Root/TitleRow/CloseButton

var is_home: bool = false
var _closed: bool = false


func _ready() -> void:
	_close_button.pressed.connect(close)
	_rest_button.pressed.connect(_on_rest_pressed)
	TeamManager.team_changed.connect(_refresh)
	TeamManager.vitals_changed.connect(_refresh)
	_refresh()


func setup(scene_path: String) -> void:
	is_home = scene_path.ends_with("home.tscn")
	_rest_button.disabled = not is_home
	_rest_button.text = "休息（家园回满 HP/MP）" if is_home else "休息（仅家园可用）"
	_refresh()


func close() -> void:
	if _closed:
		return
	_closed = true
	closed.emit()
	queue_free()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()


# ================= 刷新 =================

func _refresh() -> void:
	if _members_list == null:
		return

	_clear(_toggle_row)
	_clear(_members_list)

	var potion_count: int = InventoryManager.items.get(POTION_HP, 0)
	_potion_label.text = "血瓶 ×%d" % potion_count

	# 1. 上阵/下阵
	for character in BattleContent.get_all_characters():
		var character_id := str(character.get("id", ""))
		var active := TeamManager.member_ids.has(character_id)
		var button := Button.new()
		button.text = ("✓ " if active else "✗ ") + str(character.get("name", character_id))
		button.add_theme_font_size_override("font_size", 9)
		button.toggle_mode = true
		button.button_pressed = active
		button.pressed.connect(_on_toggle_member.bind(character_id))
		_toggle_row.add_child(button)

	# 2. 每名上阵角色的战备卡片
	for character_id in TeamManager.member_ids:
		_build_member_row(character_id)


func _build_member_row(character_id: String) -> void:
	var character := BattleContent.get_character(character_id)
	if character.is_empty():
		return

	var row := PanelContainer.new()
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	row.add_child(box)
	_members_list.add_child(row)

	# 第一行：名字 + 战力 + 血瓶按钮
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 6)
	box.add_child(top)

	var name_label := Label.new()
	name_label.text = "%s（%s）" % [str(character.get("name", character_id)), str(character.get("title", ""))]
	name_label.add_theme_font_size_override("font_size", 11)
	top.add_child(name_label)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(spacer)

	var power_label := Label.new()
	power_label.text = "战力 %d" % BattleContent.character_power(character_id, TeamManager.get_loadout(character_id))
	power_label.add_theme_font_size_override("font_size", 10)
	top.add_child(power_label)

	var potion_button := Button.new()
	potion_button.text = "血瓶 +%dHP" % int(POTION_HP.heal_amount)
	potion_button.add_theme_font_size_override("font_size", 9)
	potion_button.disabled = TeamManager.get_hp(character_id) >= TeamManager.get_max_hp(character_id)
	potion_button.pressed.connect(_on_potion_pressed.bind(character_id))
	top.add_child(potion_button)

	# 第二行：HP / MP 数值
	var vitals := Label.new()
	vitals.text = "HP %d/%d    MP %d/%d" % [
		TeamManager.get_hp(character_id), TeamManager.get_max_hp(character_id),
		TeamManager.get_mp(character_id), TeamManager.get_max_mp(character_id),
	]
	vitals.add_theme_font_size_override("font_size", 10)
	box.add_child(vitals)

	# 第三行：血条 / 蓝条
	box.add_child(_make_bar("HP", TeamManager.get_hp(character_id), TeamManager.get_max_hp(character_id), Color(1, 0.45, 0.45)))
	box.add_child(_make_bar("MP", TeamManager.get_mp(character_id), TeamManager.get_max_mp(character_id), Color(0.55, 0.72, 1.0)))

	# 第四行：背包里的技能
	var skills_text := _loadout_text(character_id)
	var skills_label := Label.new()
	skills_label.text = "战备：" + skills_text
	skills_label.add_theme_font_size_override("font_size", 9)
	skills_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(skills_label)


func _make_bar(title: String, value: int, max_value: int, color: Color) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)

	var label := Label.new()
	label.text = title
	label.custom_minimum_size = Vector2(18, 0)
	label.add_theme_font_size_override("font_size", 8)
	row.add_child(label)

	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(0, 6)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.show_percentage = false
	bar.max_value = maxi(1, max_value)
	bar.value = value
	bar.modulate = color
	row.add_child(bar)

	return row


func _loadout_text(character_id: String) -> String:
	var names := PackedStringArray()
	for skill_id in TeamManager.get_loadout(character_id):
		if skill_id == "":
			continue
		var skill := BattleContent.get_skill(skill_id)
		names.append(str(skill.get("name", skill_id)))
	if names.is_empty():
		return "（空）"
	return "、".join(names)


# ================= 操作 =================

func _on_toggle_member(character_id: String) -> void:
	if not TeamManager.toggle_member(character_id):
		_status_label.text = "至少保留 1 名角色"
		return
	_refresh()


func _on_potion_pressed(character_id: String) -> void:
	if TeamManager.use_potion(character_id):
		_status_label.text = "对 %s 使用血瓶成功" % character_id
	else:
		_status_label.text = "没有血瓶，或者该角色已经满血"
	_refresh()


func _on_rest_pressed() -> void:
	if not is_home:
		_status_label.text = "只能在家园休息"
		return
	TeamManager.rest_all()
	_status_label.text = "全队休息完毕，HP/MP 回满"
	_refresh()


func _clear(node: Node) -> void:
	for child in node.get_children():
		node.remove_child(child)
		child.queue_free()
