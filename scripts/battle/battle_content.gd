class_name BattleContent
extends RefCounted

## 战斗静态内容表（原型阶段先放在一个脚本里，后续可以迁移成 .tres 资源）。
## 这里只放“数值和名字”，不放逻辑，方便你以后直接改表调平衡。
##
## 结构：
##   SKILLS       技能/战斗道具：冷却、伤害、治疗、护盾、战力
##   CHARACTERS   可上阵角色：血量、基础战力、专属技能栏
##   MONSTERS     怪物模板：血量、基础战力、金币、种子掉率、预设背包
##   ENCOUNTERS   遭遇组：1~6 只怪物的组合


const SKILLS := {
	# ---------------- 剑修 ----------------
	"slash": {
		"name": "斩击", "desc": "造成 12 点伤害",
		"color": Color(0.93, 0.56, 0.32), "cooldown": 1.6,
		"damage": 12, "heal": 0, "shield": 0, "power": 12,
	},
	"sword_rain": {
		"name": "御剑术", "desc": "造成 18 点伤害",
		"color": Color(0.55, 0.78, 0.95), "cooldown": 2.6,
		"damage": 18, "heal": 0, "shield": 0, "power": 18,
	},
	"sword_array": {
		"name": "剑阵", "desc": "造成 28 点伤害",
		"color": Color(0.45, 0.62, 0.95), "cooldown": 3.5,
		"damage": 28, "heal": 0, "shield": 0, "power": 28,
	},
	"sword_qi": {
		"name": "剑气", "desc": "造成 15 点伤害",
		"color": Color(0.75, 0.85, 1.0), "cooldown": 2.0,
		"damage": 15, "heal": 0, "shield": 0, "power": 15,
	},
	# ---------------- 丹修 ----------------
	"dan_fire": {
		"name": "丹火", "desc": "造成 14 点伤害",
		"color": Color(0.95, 0.42, 0.3), "cooldown": 2.0,
		"damage": 14, "heal": 0, "shield": 0, "power": 14,
	},
	"rejuvenate": {
		"name": "回春", "desc": "治疗最虚弱的队友 16 点",
		"color": Color(0.45, 0.9, 0.55), "cooldown": 2.8,
		"damage": 0, "heal": 16, "shield": 0, "power": 8,
	},
	"poison": {
		"name": "淬毒", "desc": "造成 10 点伤害",
		"color": Color(0.55, 0.75, 0.35), "cooldown": 2.2,
		"damage": 10, "heal": 0, "shield": 0, "power": 10,
	},
	"salve": {
		"name": "金疮药", "desc": "治疗最虚弱的队友 24 点",
		"color": Color(0.85, 0.85, 0.55), "cooldown": 3.6,
		"damage": 0, "heal": 24, "shield": 0, "power": 12,
	},
	# ---------------- 符修 ----------------
	"fire_talisman": {
		"name": "火符", "desc": "造成 16 点伤害",
		"color": Color(0.95, 0.5, 0.2), "cooldown": 2.0,
		"damage": 16, "heal": 0, "shield": 0, "power": 16,
	},
	"thunder_talisman": {
		"name": "雷符", "desc": "造成 24 点伤害",
		"color": Color(0.75, 0.65, 1.0), "cooldown": 3.2,
		"damage": 24, "heal": 0, "shield": 0, "power": 24,
	},
	"guard_talisman": {
		"name": "护符", "desc": "为自己添加 20 点护盾",
		"color": Color(0.55, 0.85, 0.9), "cooldown": 2.8,
		"damage": 0, "heal": 0, "shield": 20, "power": 12,
	},
	"wind_talisman": {
		"name": "风符", "desc": "造成 10 点伤害",
		"color": Color(0.7, 0.95, 0.8), "cooldown": 1.8,
		"damage": 10, "heal": 0, "shield": 0, "power": 10,
	},
	# ---------------- 体修 ----------------
	"iron_fist": {
		"name": "铁拳", "desc": "造成 10 点伤害",
		"color": Color(0.8, 0.6, 0.35), "cooldown": 1.2,
		"damage": 10, "heal": 0, "shield": 0, "power": 10,
	},
	"golden_body": {
		"name": "金身", "desc": "为自己添加 25 点护盾",
		"color": Color(0.95, 0.85, 0.4), "cooldown": 3.0,
		"damage": 0, "heal": 0, "shield": 25, "power": 14,
	},
	"ground_slam": {
		"name": "震地", "desc": "造成 22 点伤害",
		"color": Color(0.65, 0.45, 0.3), "cooldown": 3.2,
		"damage": 22, "heal": 0, "shield": 0, "power": 22,
	},
	"collapse_fist": {
		"name": "崩拳", "desc": "造成 13 点伤害",
		"color": Color(0.9, 0.7, 0.45), "cooldown": 1.8,
		"damage": 13, "heal": 0, "shield": 0, "power": 13,
	},
	# ---------------- 怪物技能 ----------------
	"slime_bump": {
		"name": "撞击", "desc": "造成 6 点伤害",
		"color": Color(0.5, 0.85, 0.45), "cooldown": 2.0,
		"damage": 6, "heal": 0, "shield": 0, "power": 6,
	},
	"slime_goo": {
		"name": "黏液", "desc": "造成 4 点伤害",
		"color": Color(0.4, 0.75, 0.5), "cooldown": 1.5,
		"damage": 4, "heal": 0, "shield": 0, "power": 4,
	},
	"big_slime_press": {
		"name": "重压", "desc": "造成 14 点伤害",
		"color": Color(0.35, 0.7, 0.4), "cooldown": 2.8,
		"damage": 14, "heal": 0, "shield": 0, "power": 14,
	},
	"big_slime_harden": {
		"name": "硬化", "desc": "为自己添加 18 点护盾",
		"color": Color(0.55, 0.8, 0.55), "cooldown": 3.5,
		"damage": 0, "heal": 0, "shield": 18, "power": 10,
	},
	"wolf_bite": {
		"name": "撕咬", "desc": "造成 11 点伤害",
		"color": Color(0.7, 0.55, 0.4), "cooldown": 1.8,
		"damage": 11, "heal": 0, "shield": 0, "power": 11,
	},
	"wolf_pounce": {
		"name": "扑击", "desc": "造成 16 点伤害",
		"color": Color(0.85, 0.6, 0.35), "cooldown": 2.6,
		"damage": 16, "heal": 0, "shield": 0, "power": 16,
	},
	# ---------------- 怪物技能池（随机抽取） ----------------
	"slime_spit": {
		"name": "酸液", "desc": "造成 5 点伤害",
		"color": Color(0.6, 0.9, 0.3), "cooldown": 1.8,
		"damage": 5, "heal": 0, "shield": 0, "power": 5,
	},
	"slime_charge": {
		"name": "冲撞", "desc": "造成 8 点伤害",
		"color": Color(0.45, 0.8, 0.4), "cooldown": 2.6,
		"damage": 8, "heal": 0, "shield": 0, "power": 8,
	},
	"big_slime_roll": {
		"name": "翻滚", "desc": "造成 18 点伤害",
		"color": Color(0.3, 0.65, 0.35), "cooldown": 3.0,
		"damage": 18, "heal": 0, "shield": 0, "power": 18,
	},
	"wolf_howl": {
		"name": "嚎叫", "desc": "为自己添加 12 点护盾",
		"color": Color(0.85, 0.75, 0.55), "cooldown": 2.8,
		"damage": 0, "heal": 0, "shield": 12, "power": 10,
	},
	"wolf_claw": {
		"name": "爪击", "desc": "造成 9 点伤害",
		"color": Color(0.8, 0.65, 0.45), "cooldown": 1.6,
		"damage": 9, "heal": 0, "shield": 0, "power": 9,
	},
}


## 技能 MP 消耗（单独一张表，方便平衡；不在技能表里重复写）。
const SKILL_MP_COST := {
	"slash": 4, "sword_rain": 6, "sword_array": 9, "sword_qi": 5,
	"dan_fire": 5, "rejuvenate": 7, "poison": 4, "salve": 8,
	"fire_talisman": 5, "thunder_talisman": 8, "guard_talisman": 6, "wind_talisman": 4,
	"iron_fist": 3, "golden_body": 7, "ground_slam": 8, "collapse_fist": 4,
	"slime_bump": 3, "slime_goo": 2, "big_slime_press": 6, "big_slime_harden": 5,
	"wolf_bite": 4, "wolf_pounce": 6,
	"slime_spit": 3, "slime_charge": 5, "big_slime_roll": 7,
	"wolf_howl": 5, "wolf_claw": 3,
}


const CHARACTERS := {
	"swordsman": {
		"name": "剑修", "title": "近战爆发", "max_hp": 120, "max_mp": 80, "base_power": 40,
		"color": Color(0.55, 0.72, 1.0),
		"skills": ["slash", "sword_rain", "sword_array", "sword_qi"],
	},
	"alchemist": {
		"name": "丹修", "title": "治疗与持续输出", "max_hp": 100, "max_mp": 120, "base_power": 30,
		"color": Color(0.45, 0.9, 0.55),
		"skills": ["dan_fire", "rejuvenate", "poison", "salve"],
	},
	"talisman": {
		"name": "符修", "title": "高爆发与护盾", "max_hp": 90, "max_mp": 100, "base_power": 35,
		"color": Color(0.75, 0.65, 1.0),
		"skills": ["fire_talisman", "thunder_talisman", "guard_talisman", "wind_talisman"],
	},
	"body": {
		"name": "体修", "title": "高血量前排", "max_hp": 150, "max_mp": 60, "base_power": 35,
		"color": Color(0.95, 0.8, 0.45),
		"skills": ["iron_fist", "golden_body", "ground_slam", "collapse_fist"],
	},
}


const MONSTERS := {
	"slime": {
		"name": "史莱姆", "max_hp": 45, "max_mp": 45, "base_power": 12,
		"gold": 4, "seed_chance": 0.5, "color": Color(0.5, 0.85, 0.45),
		"skills": ["slime_bump", "slime_goo"],
		"skill_pool": ["slime_spit", "slime_charge"],
		"random_skill_count": 1,
		"backpack_size": 4,
	},
	"big_slime": {
		"name": "大史莱姆", "max_hp": 90, "max_mp": 90, "base_power": 24,
		"gold": 10, "seed_chance": 0.8, "color": Color(0.35, 0.7, 0.4),
		"skills": ["big_slime_press", "big_slime_harden", "slime_goo"],
		"skill_pool": ["big_slime_roll", "slime_spit", "slime_charge"],
		"random_skill_count": 2,
		"backpack_size": 5,
	},
	"wolf": {
		"name": "狼妖", "max_hp": 70, "max_mp": 60, "base_power": 22,
		"gold": 8, "seed_chance": 0.15, "color": Color(0.75, 0.6, 0.4),
		"skills": ["wolf_bite", "wolf_pounce"],
		"skill_pool": ["wolf_howl", "wolf_claw"],
		"random_skill_count": 1,
		"backpack_size": 4,
	},
}


const ENCOUNTERS := {
	"slime_single": {
		"name": "落单史莱姆", "desc": "一只很弱的史莱姆，适合测试秒杀。",
		"monsters": ["slime"],
	},
	"slime_pack": {
		"name": "史莱姆群", "desc": "三只史莱姆，数量优势明显。",
		"monsters": ["slime", "slime", "slime"],
	},
	"slime_swarm": {
		"name": "史莱姆潮", "desc": "六只史莱姆，用来测试 1~6 只怪物的上限。",
		"monsters": ["slime", "slime", "slime", "slime", "slime", "slime"],
	},
	"wolf_pack": {
		"name": "狼妖群", "desc": "两只狼妖，攻击性很强。",
		"monsters": ["wolf", "wolf"],
	},
	"mixed": {
		"name": "妖物混编队", "desc": "大史莱姆 + 史莱姆 + 狼妖，硬仗。",
		"monsters": ["big_slime", "slime", "wolf"],
	},
}


# ================= 查询接口 =================

static func get_skill(skill_id: String) -> Dictionary:
	var data = SKILLS.get(skill_id)
	if data == null:
		return {}
	return data.duplicate(true)


static func get_character(character_id: String) -> Dictionary:
	var data = CHARACTERS.get(character_id)
	if data == null:
		return {}
	var result: Dictionary = data.duplicate(true)
	result["id"] = character_id
	return result


static func get_monster(monster_id: String) -> Dictionary:
	var data = MONSTERS.get(monster_id)
	if data == null:
		return {}
	var result: Dictionary = data.duplicate(true)
	result["id"] = monster_id
	return result


static func get_encounter(encounter_id: String) -> Dictionary:
	var data = ENCOUNTERS.get(encounter_id)
	if data == null:
		return {}
	return data.duplicate(true)


static func get_all_characters() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for character_id in CHARACTERS:
		result.append(get_character(character_id))
	return result


static func encounter_monsters(encounter_id: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var encounter = ENCOUNTERS.get(encounter_id)
	if encounter == null:
		return result
	for monster_id in encounter.get("monsters", []):
		var monster := get_monster(str(monster_id))
		if not monster.is_empty():
			result.append(monster)
	return result


static func skill_power(skill_id: String) -> int:
	var data = SKILLS.get(skill_id)
	if data == null:
		return 0
	return int(data.get("power", 0))


static func skill_mp_cost(skill_id: String) -> int:
	return int(SKILL_MP_COST.get(skill_id, 0))


static func monster_power(monster: Dictionary) -> int:
	var total := int(monster.get("base_power", 0))
	for skill_id in monster.get("skills", []):
		total += skill_power(str(skill_id))
	return total


static func monsters_power(monsters: Array) -> int:
	var total := 0
	for monster in monsters:
		if monster is Dictionary:
			total += monster_power(monster)
	return total


static func monsters_gold(monsters: Array) -> int:
	var total := 0
	for monster in monsters:
		if monster is Dictionary:
			total += int(monster.get("gold", 0))
	return total


## 给一只怪物填背包：固定技能 + 从技能池随机抽取。
## 这是“每次遭遇的怪物配置”，不是静态模板。
static func roll_monster(monster: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var result_monster: Dictionary = monster.duplicate(true)
	var rolled: Array[String] = []

	for skill_id in result_monster.get("skills", []):
		var sid := str(skill_id)
		if sid != "" and not rolled.has(sid):
			rolled.append(sid)

	var pool: Array = result_monster.get("skill_pool", [])
	var pool_copy: Array = pool.duplicate()
	var wanted := int(result_monster.get("random_skill_count", 0))
	var max_size := int(result_monster.get("backpack_size", 4))

	while wanted > 0 and rolled.size() < max_size and not pool_copy.is_empty():
		var pick_index := rng.randi_range(0, pool_copy.size() - 1)
		var pick := str(pool_copy[pick_index])
		pool_copy.remove_at(pick_index)
		if pick == "" or rolled.has(pick):
			continue
		rolled.append(pick)
		wanted -= 1

	result_monster["skills"] = rolled
	return result_monster


static func roll_encounter_monsters(encounter_id: String, rng: RandomNumberGenerator = null) -> Array[Dictionary]:
	if rng == null:
		rng = RandomNumberGenerator.new()
		rng.randomize()

	var result: Array[Dictionary] = []
	for monster in encounter_monsters(encounter_id):
		result.append(roll_monster(monster, rng))
	return result


static func character_power(character_id: String, loadout: Array) -> int:
	var character := get_character(character_id)
	if character.is_empty():
		return 0
	var total := int(character.get("base_power", 0))
	for skill_id in loadout:
		if str(skill_id) != "":
			total += skill_power(str(skill_id))
	return total


static func encounter_power(encounter_id: String) -> int:
	return monsters_power(encounter_monsters(encounter_id))


static func encounter_gold(encounter_id: String) -> int:
	return monsters_gold(encounter_monsters(encounter_id))
