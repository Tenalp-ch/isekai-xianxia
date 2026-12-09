extends Node

## 队伍管理（单例）。
## 负责：
##   1. 当前上阵的 1~4 名角色；
##   2. 每个角色独立的 8 格技能背包（loadout）；
##   3. 每名角色的持久化 HP / MP（战斗结束后保留，需要药品或休息恢复）；
##   4. 队伍战力计算；
##   5. 队伍配置、HP/MP 的存档/读档。
##
## 说明：技能背包用 Array[String] 表示，长度 8，空字符串代表空格。
## 角色本身的技能栏来自 BattleContent.CHARACTERS[id].skills。

signal team_changed
signal vitals_changed

const MAX_MEMBERS: int = 4
const BACKPACK_SLOTS: int = 8
const FORMATION_CELLS: int = 6

const POTION_HP = preload("res://data/items/potion_hp.tres")

## 当前上阵角色 id，顺序就是 1~4 号位。
var member_ids: Array[String] = ["swordsman", "alchemist"]

## character_id -> Array[String]（长度 8）
var loadouts: Dictionary = {}

## character_id -> int
var member_hp: Dictionary = {}
var member_mp: Dictionary = {}

## 2 行 × 3 列的站位：格子 0~5，存 character_id，空字符串表示空位。
var formation: Array[String] = ["", "", "", "", "", ""]


func _ready() -> void:
	_ensure_loadouts()
	_ensure_vitals()
	_grant_default_loadouts()
	_ensure_formation()


# ================= 队伍成员 =================

func is_member(character_id: String) -> bool:
	return member_ids.has(character_id)


## 返回当前队伍的角色定义（按上阵顺序）。
func get_member_defs() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for character_id in member_ids:
		var character := BattleContent.get_character(character_id)
		if not character.is_empty():
			result.append(character)
	return result


## 切换一名角色上阵/下阵。至少保留 1 人，最多 4 人。
## 返回 false 表示操作被拒绝（例如只剩 1 人还要下阵）。
func toggle_member(character_id: String) -> bool:
	if member_ids.has(character_id):
		if member_ids.size() <= 1:
			return false
		member_ids.erase(character_id)
	elif member_ids.size() >= MAX_MEMBERS:
		return false
	elif not BattleContent.CHARACTERS.has(character_id):
		return false
	else:
		member_ids.append(character_id)
		_ensure_vital(character_id)
		_grant_default_for(character_id)
	_ensure_formation()
	team_changed.emit()
	return true


## 直接设置队伍（会过滤非法/重复 id，并保证 1~4 人）。
func set_member_ids(ids: Array) -> bool:
	var valid: Array[String] = []
	for character_id in ids:
		var id := str(character_id)
		if valid.size() >= MAX_MEMBERS:
			break
		if valid.has(id):
			continue
		if BattleContent.CHARACTERS.has(id):
			valid.append(id)
	if valid.is_empty():
		return false
	member_ids = valid
	for character_id in member_ids:
		_ensure_vital(character_id)
	_ensure_formation()
	team_changed.emit()
	return true


# ================= HP / MP =================

func get_max_hp(character_id: String) -> int:
	var character := BattleContent.get_character(character_id)
	return maxi(1, int(character.get("max_hp", 1)))


func get_max_mp(character_id: String) -> int:
	var character := BattleContent.get_character(character_id)
	return maxi(0, int(character.get("max_mp", 0)))


func get_hp(character_id: String) -> int:
	return int(member_hp.get(character_id, get_max_hp(character_id)))


func get_mp(character_id: String) -> int:
	return int(member_mp.get(character_id, get_max_mp(character_id)))


func set_hp(character_id: String, value: int) -> void:
	_ensure_vital(character_id)
	member_hp[character_id] = clampi(value, 0, get_max_hp(character_id))
	vitals_changed.emit()


func set_mp(character_id: String, value: int) -> void:
	_ensure_vital(character_id)
	member_mp[character_id] = clampi(value, 0, get_max_mp(character_id))
	vitals_changed.emit()


## 战斗结束时一次性写回 HP/MP，避免每名角色发两次信号。
func set_vitals(character_id: String, hp: int, mp: int) -> void:
	_ensure_vital(character_id)
	member_hp[character_id] = clampi(hp, 0, get_max_hp(character_id))
	member_mp[character_id] = clampi(mp, 0, get_max_mp(character_id))
	vitals_changed.emit()


func is_alive(character_id: String) -> bool:
	return get_hp(character_id) > 0


## 队伍里是否还有人能战斗。全员重伤时不允许进入战斗。
func can_fight() -> bool:
	for character_id in member_ids:
		if is_alive(character_id):
			return true
	return false


func is_team_wiped() -> bool:
	return not can_fight()


## 队伍休息：所有角色 HP/MP 回满（只在家园可用，由队伍面板控制入口）。
func rest_all() -> void:
	for character_id in BattleContent.CHARACTERS:
		_ensure_vital(character_id)
		member_hp[character_id] = get_max_hp(character_id)
		member_mp[character_id] = get_max_mp(character_id)
	vitals_changed.emit()


## 对指定角色使用血瓶。返回 false 表示没有血瓶/已经满血/角色不存在。
func use_potion(character_id: String) -> bool:
	if not BattleContent.CHARACTERS.has(character_id):
		return false
	if get_hp(character_id) >= get_max_hp(character_id):
		return false

	var count: int = InventoryManager.items.get(POTION_HP, 0)
	if count <= 0:
		return false

	InventoryManager.remove_item(POTION_HP, 1)
	var heal_amount := int(POTION_HP.heal_amount)
	set_hp(character_id, get_hp(character_id) + heal_amount)
	print("🧪 对 ", character_id, " 使用血瓶，回复 ", heal_amount, " 点生命")
	return true


## 给当前队伍里血量比例最低的人用血瓶（背包点击血瓶时调用）。
func heal_lowest_with_potion() -> bool:
	var target := get_lowest_hp_member()
	if target == "":
		return false
	return use_potion(target)


## 返回当前队伍里血量比例最低、且未满血的成员 id；都满血时返回空字符串。
func get_lowest_hp_member() -> String:
	var target := ""
	var lowest_ratio := 2.0
	for character_id in member_ids:
		var max_hp := get_max_hp(character_id)
		var hp := get_hp(character_id)
		if hp >= max_hp:
			continue
		var ratio := float(hp) / float(max_hp)
		if ratio < lowest_ratio:
			lowest_ratio = ratio
			target = character_id
	return target


# ================= 技能背包 =================

func get_loadout(character_id: String) -> Array[String]:
	if not loadouts.has(character_id):
		loadouts[character_id] = _empty_slots()
	return loadouts[character_id]


func equipped_count(character_id: String) -> int:
	var count := 0
	for skill_id in get_loadout(character_id):
		if skill_id != "":
			count += 1
	return count


func total_equipped() -> int:
	var count := 0
	for character_id in member_ids:
		count += equipped_count(character_id)
	return count


## 把技能放进指定格子。技能必须属于该角色，且同一技能不能重复装备。
func equip_skill(character_id: String, slot_index: int, skill_id: String) -> bool:
	if slot_index < 0 or slot_index >= BACKPACK_SLOTS:
		return false
	if not BattleContent.CHARACTERS.has(character_id):
		return false
	if not _character_has_skill(character_id, skill_id):
		return false

	var slots := get_loadout(character_id)
	# 如果这个技能已经装在别的格子里，先清掉，保证不重复
	for i in slots.size():
		if slots[i] == skill_id:
			slots[i] = ""
	slots[slot_index] = skill_id
	team_changed.emit()
	return true


func clear_slot(character_id: String, slot_index: int) -> bool:
	if slot_index < 0 or slot_index >= BACKPACK_SLOTS:
		return false
	var slots := get_loadout(character_id)
	if slots[slot_index] == "":
		return false
	slots[slot_index] = ""
	team_changed.emit()
	return true


## 一键把该角色的全部技能按顺序摆进背包，方便快速测试。
func auto_equip(character_id: String) -> void:
	var character := BattleContent.get_character(character_id)
	if character.is_empty():
		return
	var slots := get_loadout(character_id)
	for i in slots.size():
		slots[i] = ""
	var skills: Array = character.get("skills", [])
	for i in mini(skills.size(), slots.size()):
		slots[i] = str(skills[i])
	team_changed.emit()


# ================= 战力 =================

func get_team_power() -> int:
	var total := 0
	for character_id in member_ids:
		total += BattleContent.character_power(character_id, get_loadout(character_id))
	return total


# ================= 阵型（2×3） =================

func get_formation() -> Array[String]:
	_ensure_formation()
	return formation.duplicate()


func get_formation_cell(cell: int) -> String:
	if cell < 0 or cell >= FORMATION_CELLS:
		return ""
	return formation[cell]


## 返回角色在 2×3 阵型里的格子下标；不在阵型里返回 -1。
func get_formation_index(character_id: String) -> int:
	return formation.find(character_id)


## 把角色拖到指定格子；目标有人的话两人交换位置。
func move_member(character_id: String, target_cell: int) -> bool:
	if target_cell < 0 or target_cell >= FORMATION_CELLS:
		return false
	if not member_ids.has(character_id):
		return false
	_ensure_formation()

	var old_cell := formation.find(character_id)
	if old_cell == -1 or old_cell == target_cell:
		return false

	var occupant := formation[target_cell]
	formation[target_cell] = character_id
	formation[old_cell] = occupant
	team_changed.emit()
	return true


func _ensure_formation() -> void:
	while formation.size() < FORMATION_CELLS:
		formation.append("")
	if formation.size() > FORMATION_CELLS:
		formation.resize(FORMATION_CELLS)

	# 清掉已下阵/无效/重复的角色
	var seen: Array[String] = []
	for i in FORMATION_CELLS:
		var id := formation[i]
		if id == "":
			continue
		if not member_ids.has(id) or seen.has(id):
			formation[i] = ""
			continue
		seen.append(id)

	# 新上阵但还没有位置的角色，放进第一个空位
	for id in member_ids:
		if seen.has(id):
			continue
		for i in FORMATION_CELLS:
			if formation[i] == "":
				formation[i] = id
				seen.append(id)
				break


# ================= 存档 =================

func save_data() -> Dictionary:
	var saved_loadouts := {}
	for character_id in loadouts:
		saved_loadouts[character_id] = Array(loadouts[character_id])
	return {
		"members": member_ids.duplicate(),
		"loadouts": saved_loadouts,
		"hp": member_hp.duplicate(),
		"mp": member_mp.duplicate(),
		"formation": formation.duplicate(),
	}


func load_data(data: Dictionary) -> void:
	if data.is_empty():
		return

	loadouts.clear()
	_ensure_loadouts()
	_ensure_vitals()

	# 1. 队伍成员
	var members: Array = data.get("members", [])
	var valid: Array[String] = []
	for character_id in members:
		var id := str(character_id)
		if valid.size() >= MAX_MEMBERS or valid.has(id):
			continue
		if BattleContent.CHARACTERS.has(id):
			valid.append(id)
	if not valid.is_empty():
		member_ids = valid

	# 2. 每个角色的技能背包
	var saved_loadouts = data.get("loadouts", {})
	if saved_loadouts is Dictionary:
		for character_id in saved_loadouts:
			var id := str(character_id)
			if not BattleContent.CHARACTERS.has(id):
				continue
			var slots := _empty_slots()
			var incoming: Array = saved_loadouts[character_id]
			var count := mini(incoming.size(), BACKPACK_SLOTS)
			for i in count:
				var skill_id := str(incoming[i])
				if skill_id != "" and _character_has_skill(id, skill_id):
					slots[i] = skill_id
			loadouts[id] = slots

	# 3. HP / MP（旧存档没有这两个字段时保持满状态）
	var saved_hp = data.get("hp", {})
	if saved_hp is Dictionary:
		for character_id in saved_hp:
			var id := str(character_id)
			if BattleContent.CHARACTERS.has(id):
				member_hp[id] = clampi(int(saved_hp[character_id]), 0, get_max_hp(id))
	var saved_mp = data.get("mp", {})
	if saved_mp is Dictionary:
		for character_id in saved_mp:
			var id := str(character_id)
			if BattleContent.CHARACTERS.has(id):
				member_mp[id] = clampi(int(saved_mp[character_id]), 0, get_max_mp(id))

	# 4. 2×3 阵型（旧存档没有时自动排）
	var saved_formation = data.get("formation", [])
	if saved_formation is Array:
		var incoming: Array[String] = []
		incoming.resize(FORMATION_CELLS)
		for i in FORMATION_CELLS:
			incoming[i] = ""
		var count := mini(saved_formation.size(), FORMATION_CELLS)
		for i in count:
			var id := str(saved_formation[i])
			if member_ids.has(id) and not incoming.has(id):
				incoming[i] = id
		formation = incoming
	_ensure_formation()

	team_changed.emit()
	vitals_changed.emit()


# ================= 内部工具 =================

func _ensure_loadouts() -> void:
	for character_id in BattleContent.CHARACTERS:
		if not loadouts.has(character_id):
			loadouts[character_id] = _empty_slots()


func _ensure_vitals() -> void:
	for character_id in BattleContent.CHARACTERS:
		_ensure_vital(character_id)


func _ensure_vital(character_id: String) -> void:
	if not BattleContent.CHARACTERS.has(character_id):
		return
	if not member_hp.has(character_id):
		member_hp[character_id] = get_max_hp(character_id)
	if not member_mp.has(character_id):
		member_mp[character_id] = get_max_mp(character_id)


func _empty_slots() -> Array[String]:
	var slots: Array[String] = []
	slots.resize(BACKPACK_SLOTS)
	for i in slots.size():
		slots[i] = ""
	return slots


func _character_has_skill(character_id: String, skill_id: String) -> bool:
	var character := BattleContent.get_character(character_id)
	if character.is_empty():
		return false
	var skills: Array = character.get("skills", [])
	return skills.has(skill_id)


## 第一次进入游戏时，给每个上阵角色预装第一个技能，
## 保证第一次进战斗不是空背包。
func _grant_default_loadouts() -> void:
	for character_id in member_ids:
		_grant_default_for(character_id)


func _grant_default_for(character_id: String) -> void:
	if equipped_count(character_id) > 0:
		return
	var character := BattleContent.get_character(character_id)
	var skills: Array = character.get("skills", [])
	if not skills.is_empty():
		get_loadout(character_id)[0] = str(skills[0])
