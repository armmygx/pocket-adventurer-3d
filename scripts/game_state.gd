extends Node

# ==============================================================================
# Pocket Adventurer 3D - Core Idle RPG + Tamagotchi + Evolution + Roguelike State
# ==============================================================================

signal state_changed
signal combat_hit(target: String, text: String, is_crit: bool, is_heal: bool, is_skill: bool)
signal monster_spawned(monster_data: Dictionary)
signal monster_defeated(monster_data: Dictionary)
signal zone_changed(zone_index: int)
signal hero_evolved(new_class_id: String)
signal fashion_changed
signal modal_requested(modal_type: String, payload: Variant)

const SAVE_PATH := "user://pocket_adventurer_3d_save.json"
const MAX_INVENTORY := 24
const EVOLUTION_LV_1 := 5
const EVOLUTION_LV_2 := 12

# --- Class Definitions (Digimon-style 3-Tier Tree) ---
const CLASSES := {
	"novice": {
		"name": "นักผจญภัยฝึกหัด", "tier": 0, "color": Color(0.36, 0.61, 0.84), "accent": Color(1.0, 0.82, 0.4),
		"hp_m": 1.0, "atk_m": 1.0, "def_m": 1.0, "crit": 8, "crit_m": 1.6,
		"passive": "ใจสู้ไม่ถอย: รับ EXP เพิ่ม +10%", "children": ["knight", "mage", "rogue"]
	},
	"knight": {
		"name": "อัศวินฝึกหัด", "tier": 1, "color": Color(0.29, 0.56, 0.89), "accent": Color(0.89, 0.91, 0.94),
		"hp_m": 1.35, "atk_m": 1.15, "def_m": 1.45, "crit": 10, "crit_m": 1.65,
		"passive": "โล่ผู้พิทักษ์: ลดดาเมจที่ได้รับ 15%", "children": ["paladin", "berserker"]
	},
	"mage": {
		"name": "จอมเวทน้อย", "tier": 1, "color": Color(0.61, 0.45, 0.81), "accent": Color(0.99, 0.88, 0.28),
		"hp_m": 1.08, "atk_m": 1.4, "def_m": 1.05, "crit": 12, "crit_m": 1.75,
		"passive": "ประกายบอลไฟ: โอกาส 25% ร่ายเวท 1.8x", "children": ["archmage", "alchemist"]
	},
	"rogue": {
		"name": "นักล่าสายลม", "tier": 1, "color": Color(0.22, 0.70, 0.67), "accent": Color(0.96, 0.68, 0.33),
		"hp_m": 1.15, "atk_m": 1.28, "def_m": 1.1, "crit": 22, "crit_m": 1.85,
		"passive": "ก้าวพริบตา: คริสูง + รับทองเพิ่ม 15%", "children": ["assassin", "beastmaster"]
	},
	"paladin": {
		"name": "พาลาดินศักดิ์สิทธิ์", "tier": 2, "color": Color(0.96, 0.79, 0.05), "accent": Color(1.0, 0.98, 0.92),
		"hp_m": 1.8, "atk_m": 1.48, "def_m": 1.9, "crit": 14, "crit_m": 1.75,
		"passive": "แสงเยียวยา: ทุกๆ 3 เทิร์นฮีล 10% HP", "children": []
	},
	"berserker": {
		"name": "เบอร์เซิร์กเกอร์เพลิง", "tier": 2, "color": Color(0.90, 0.24, 0.24), "accent": Color(0.98, 0.83, 0.55),
		"hp_m": 1.65, "atk_m": 1.88, "def_m": 1.45, "crit": 18, "crit_m": 1.95,
		"passive": "คลั่งศึก: HP < 60% ตีแรงขึ้น +45%", "children": []
	},
	"archmage": {
		"name": "มหาจอมเวทแห่งดวงดาว", "tier": 2, "color": Color(0.42, 0.27, 0.76), "accent": Color(0.56, 0.80, 0.96),
		"hp_m": 1.38, "atk_m": 2.1, "def_m": 1.25, "crit": 18, "crit_m": 2.0,
		"passive": "อุกกาบาตดารา: โอกาส 35% ดาเมจ 2.4x", "children": []
	},
	"alchemist": {
		"name": "นักปรุงยาอัจฉริยะ", "tier": 2, "color": Color(0.19, 0.59, 0.58), "accent": Color(0.96, 0.88, 0.37),
		"hp_m": 1.55, "atk_m": 1.68, "def_m": 1.45, "crit": 16, "crit_m": 1.85,
		"passive": "น้ำยาโชคลาภ: ดรอป +35% & ฮีลทุกเทิร์น", "children": []
	},
	"assassin": {
		"name": "นักฆ่าเงาจันทร์", "tier": 2, "color": Color(0.20, 0.24, 0.32), "accent": Color(0.72, 0.58, 0.96),
		"hp_m": 1.4, "atk_m": 1.88, "def_m": 1.3, "crit": 35, "crit_m": 2.3,
		"passive": "คมมีดปลิดชีพ: คริติคอลแรง 2.3x!", "children": []
	},
	"beastmaster": {
		"name": "ผู้ฝึกอสูรน้อย", "tier": 2, "color": Color(0.87, 0.42, 0.13), "accent": Color(0.41, 0.83, 0.57),
		"hp_m": 1.65, "atk_m": 1.7, "def_m": 1.5, "crit": 24, "crit_m": 1.9,
		"passive": "คู่หูจิ้งจอกไฟ: ตีเสริม +30% & ทอง +25%", "children": []
	},
}

const ZONES := [
	{
		"id": "slime_meadow", "name": "ทุ่งหญ้าสไลม์", "rec_lv": 1,
		"monsters": [
			{"name": "สไลม์มินต์", "type": "slime", "color": Color(0.41, 0.83, 0.57), "hp": 38, "atk": 6, "def": 1, "gold": 14, "exp": 18},
			{"name": "สไลม์เบอร์รี่", "type": "slime", "color": Color(0.96, 0.53, 0.70), "hp": 46, "atk": 7, "def": 2, "gold": 17, "exp": 22},
		],
		"boss": {"name": "ราชาสไลม์มงกุฎทอง", "type": "king_slime", "color": Color(0.31, 0.82, 0.77), "hp": 140, "atk": 13, "def": 4, "gold": 75, "exp": 80}
	},
	{
		"id": "glowing_forest", "name": "ป่าเห็ดเรืองแสง", "rec_lv": 5,
		"monsters": [
			{"name": "เห็ดปุยเรืองแสง", "type": "shroom", "color": Color(0.98, 0.45, 0.45), "hp": 120, "atk": 16, "def": 5, "gold": 36, "exp": 50},
			{"name": "เห็ดสปอร์ม่วง", "type": "shroom", "color": Color(0.62, 0.48, 0.92), "hp": 145, "atk": 19, "def": 6, "gold": 44, "exp": 58},
		],
		"boss": {"name": "ผู้เฒ่าเห็ดยักษ์", "type": "elder_shroom", "color": Color(0.72, 0.58, 0.96), "hp": 430, "atk": 31, "def": 11, "gold": 190, "exp": 220}
	},
	{
		"id": "crystal_ruins", "name": "ซากวิหารคริสตัล", "rec_lv": 10,
		"monsters": [
			{"name": "โกเล็มหินจิ๋ว", "type": "golem", "color": Color(0.63, 0.68, 0.75), "hp": 310, "atk": 34, "def": 14, "gold": 88, "exp": 125},
			{"name": "โกเล็มคริสตัล", "type": "golem", "color": Color(0.39, 0.70, 0.93), "hp": 370, "atk": 40, "def": 17, "gold": 108, "exp": 150},
		],
		"boss": {"name": "มหาโกเล็มอัญมณี", "type": "crystal_golem", "color": Color(0.26, 0.60, 0.88), "hp": 1100, "atk": 64, "def": 26, "gold": 480, "exp": 540}
	},
	{
		"id": "dragon_peak", "name": "ยอดเขาเพลิงมังกร", "rec_lv": 15,
		"monsters": [
			{"name": "ภูตเปลวไฟ", "type": "imp", "color": Color(0.96, 0.40, 0.40), "hp": 740, "atk": 68, "def": 25, "gold": 195, "exp": 290},
			{"name": "อิมป์ลาวา", "type": "imp", "color": Color(0.87, 0.42, 0.13), "hp": 880, "atk": 78, "def": 30, "gold": 235, "exp": 340},
		],
		"boss": {"name": "มังกรน้อยจอมซน", "type": "dragon", "color": Color(0.90, 0.24, 0.24), "hp": 2600, "atk": 118, "def": 45, "gold": 1150, "exp": 1300}
	},
]

const RARITY_META := {
	"common": {"label": "ธรรมดา", "mult": 1.0, "sell": 14, "color": Color(0.45, 0.50, 0.56)},
	"uncommon": {"label": "ชั้นดี", "mult": 1.35, "sell": 30, "color": Color(0.10, 0.65, 0.30)},
	"rare": {"label": "หายาก", "mult": 1.8, "sell": 65, "color": Color(0.15, 0.40, 0.92)},
	"epic": {"label": "มหากาพย์", "mult": 2.45, "sell": 140, "color": Color(0.58, 0.20, 0.92)},
	"legendary": {"label": "ตำนาน", "mult": 3.4, "sell": 320, "color": Color(0.90, 0.55, 0.05)},
}

const ITEM_TEMPLATES := [
	{"name": "ดาบไม้โอ๊ค", "slot": "weapon", "style": "wooden_sword", "atk": 1.0, "def": 0.0, "hp": 0.0, "crit": 0.2},
	{"name": "ดาบอัศวินเงิน", "slot": "weapon", "style": "silver_sword", "atk": 1.18, "def": 0.15, "hp": 0.0, "crit": 0.25},
	{"name": "คทาคริสตัล", "slot": "weapon", "style": "crystal_staff", "atk": 1.28, "def": 0.0, "hp": 0.1, "crit": 0.35},
	{"name": "มีดสั้นสายลม", "slot": "weapon", "style": "wind_dagger", "atk": 0.95, "def": 0.0, "hp": 0.0, "crit": 0.7},
	{"name": "ค้อนเพลิงมังกร", "slot": "weapon", "style": "dragon_hammer", "atk": 1.35, "def": 0.1, "hp": 0.25, "crit": 0.15},
	{"name": "เสื้อคลุมนักเดินทาง", "slot": "armor", "style": "traveler_cloak", "atk": 0.0, "def": 0.9, "hp": 1.0, "crit": 0.0},
	{"name": "เกราะเกล็ดสไลม์", "slot": "armor", "style": "slime_armor", "atk": 0.0, "def": 1.15, "hp": 1.1, "crit": 0.0},
	{"name": "ชุดคลุมจอมเวท", "slot": "armor", "style": "mage_robe", "atk": 0.25, "def": 0.85, "hp": 0.95, "crit": 0.2},
	{"name": "เกราะอัศวินตะวัน", "slot": "armor", "style": "sun_plate", "atk": 0.0, "def": 1.3, "hp": 1.3, "crit": 0.0},
	{"name": "ผ้าพันคออบอุ่น", "slot": "accessory", "style": "cozy_scarf", "atk": 0.2, "def": 0.5, "hp": 0.9, "crit": 0.2},
	{"name": "สร้อยอัญมณี", "slot": "accessory", "style": "gem_necklace", "atk": 0.45, "def": 0.35, "hp": 0.6, "crit": 0.35},
	{"name": "ปีกเข็มกลัดมังกร", "slot": "accessory", "style": "dragon_badge", "atk": 0.6, "def": 0.3, "hp": 0.5, "crit": 0.55},
]

const RELICS := [
	{"id": "vampiric_fang", "name": "เขี้ยวดูดเลือด", "desc": "ดูดเลือด 10% จากดาเมจที่ทำได้", "lifesteal": 10},
	{"id": "sun_charm", "name": "เครื่องรางตะวัน", "desc": "พลังโจมตี (ATK) +18%", "atk_pct": 18},
	{"id": "oak_buckler", "name": "โล่ไม้โอ๊คโบราณ", "desc": "DEF +25% และ HP สูงสุด +12%", "def_pct": 25, "hp_pct": 12},
	{"id": "lucky_clover", "name": "ใบโคลเวอร์ 4 แฉก", "desc": "คริติคอล +10% และดรอป +20%", "crit": 10, "drop_pct": 20},
	{"id": "golden_pouch", "name": "ถุงทองไม่รู้จบ", "desc": "ได้รับทองเพิ่มขึ้น +30%", "gold_pct": 30},
	{"id": "honey_bread", "name": "ขนมปังน้ำผึ้งวิเศษ", "desc": "ฟื้นฟู HP 5% ทุกเทิร์นที่สู้", "regen": 5},
]

# --- Live Mutable Game State ---
var hero_name := "โมจิ"
var class_id := "novice"
var level := 1
var exp := 0
var exp_to_next := 45
var hp := 95
var gold := 50
var gems := 0
var rebirth_count := 0

var bonus_atk := 0
var bonus_def := 0
var bonus_hp := 0
var bonus_crit := 0

var hunger := 88.0
var energy := 92.0
var mood := 88.0
var last_cheer_time := 0.0

var aff_str := 0
var aff_int := 0
var aff_agi := 0

var is_resting := false
var speed_mult := 1
var current_zone := 0
var highest_zone := 0
var stage_in_zone := 1
var monsters_defeated := 0
var turn_counter := 0

var active_monster: Dictionary = {}
var equipped := {"weapon": null, "armor": null, "accessory": null}
var inventory: Array = []
var active_relics: Array = []
var logs: Array = []
var is_modal_open := false
var last_saved_unix := 0

var _uid_counter := 1

func _ready() -> void:
	randomize()
	if not load_game():
		_init_new_game()
	else:
		_apply_offline_progress()

func _init_new_game() -> void:
	equipped["weapon"] = {
		"id": _next_id(), "name": "ดาบไม้ฝึกหัด", "slot": "weapon", "style": "wooden_sword",
		"rarity": "common", "level": 0, "atk": 4, "def": 0, "hp": 10, "crit": 2
	}
	var st := compute_stats()
	hp = st["max_hp"]
	add_log("✨ %s ออกเดินทางสู่เกาะ 3D ทุ่งหญ้าสไลม์แล้ว!" % hero_name)
	spawn_current_monster()
	save_game()

func _next_id() -> String:
	_uid_counter += 1
	return "it_%d_%d" % [Time.get_unix_time_from_system(), _uid_counter]

func exp_required(lv: int) -> int:
	return int(round(45.0 * pow(1.36, lv - 1)))

func add_log(msg: String) -> void:
	logs.push_front(msg)
	if logs.size() > 25:
		logs.resize(25)

func compute_stats() -> Dictionary:
	var cls: Dictionary = CLASSES[class_id]
	var rb_mult := 1.0 + rebirth_count * 0.15

	var base_hp: float = (75.0 + (level - 1) * 18.0 + bonus_hp) * float(cls["hp_m"]) * rb_mult
	var base_atk: float = (11.0 + (level - 1) * 3.4 + bonus_atk) * float(cls["atk_m"]) * rb_mult
	var base_def: float = (3.0 + (level - 1) * 1.4 + bonus_def) * float(cls["def_m"]) * rb_mult

	var eq_hp := 0
	var eq_atk := 0
	var eq_def := 0
	var eq_crit := 0
	for slot in ["weapon", "armor", "accessory"]:
		var item = equipped[slot]
		if item != null:
			var eff := get_item_stats(item)
			eq_hp += eff["hp"]
			eq_atk += eff["atk"]
			eq_def += eff["def"]
			eq_crit += eff["crit"]

	var atk_pct := 0.0
	var def_pct := 0.0
	var hp_pct := 0.0
	var r_crit := 0
	var lifesteal := 0
	var gold_pct := 0
	var drop_pct := 0
	var regen := 0

	for rid in active_relics:
		for r in RELICS:
			if r["id"] == rid:
				atk_pct += r.get("atk_pct", 0)
				def_pct += r.get("def_pct", 0)
				hp_pct += r.get("hp_pct", 0)
				r_crit += r.get("crit", 0)
				lifesteal += r.get("lifesteal", 0)
				gold_pct += r.get("gold_pct", 0)
				drop_pct += r.get("drop_pct", 0)
				regen += r.get("regen", 0)

	if class_id == "rogue":
		gold_pct += 15
	elif class_id == "beastmaster":
		gold_pct += 25
	elif class_id == "alchemist":
		drop_pct += 35
		regen += 4

	var condition := "normal"
	var care_mult := 1.0
	if hunger >= 70.0 and mood >= 70.0 and energy >= 35.0:
		condition = "inspired"
		care_mult = 1.2
		drop_pct += 25
	elif hunger < 25.0 or energy < 20.0:
		condition = "tired"
		care_mult = 0.8

	return {
		"max_hp": max(20, int(round((base_hp + eq_hp) * (1.0 + hp_pct / 100.0)))),
		"atk": max(5, int(round((base_atk + eq_atk) * (1.0 + atk_pct / 100.0) * care_mult))),
		"def": max(1, int(round((base_def + eq_def) * (1.0 + def_pct / 100.0)))),
		"crit": clampi(int(cls["crit"]) + bonus_crit + eq_crit + r_crit, 5, 80),
		"crit_m": float(cls["crit_m"]),
		"lifesteal": lifesteal,
		"gold_pct": gold_pct,
		"drop_pct": drop_pct,
		"regen": regen,
		"condition": condition,
	}

func get_item_stats(item: Dictionary) -> Dictionary:
	var m := 1.0 + int(item["level"]) * 0.22
	return {
		"atk": int(round(float(item["atk"]) * m)),
		"def": int(round(float(item["def"]) * m)),
		"hp": int(round(float(item["hp"]) * m)),
		"crit": int(item["crit"]) + int(item["level"]) / 2,
	}

func get_upgrade_cost(item: Dictionary) -> int:
	var base: int = RARITY_META[item["rarity"]]["sell"]
	return int(round(base * (1.2 + int(item["level"]) * 0.85)))

func get_sell_value(item: Dictionary) -> int:
	var base: int = RARITY_META[item["rarity"]]["sell"]
	return int(round(base * (1.0 + int(item["level"]) * 0.45)))

func spawn_current_monster() -> void:
	var z: Dictionary = ZONES[clampi(current_zone, 0, ZONES.size() - 1)]
	var is_boss := stage_in_zone >= 5
	var m_def: Dictionary = z["boss"] if is_boss else z["monsters"][randi() % z["monsters"].size()]
	var scale := (1.0 + (stage_in_zone - 1) * 0.12) * (1.0 + rebirth_count * 0.12)
	var mhp := int(round(float(m_def["hp"]) * scale))
	active_monster = {
		"name": m_def["name"],
		"type": m_def["type"],
		"color": m_def["color"],
		"is_boss": is_boss,
		"hp": mhp,
		"max_hp": mhp,
		"atk": int(round(float(m_def["atk"]) * scale)),
		"def": int(round(float(m_def["def"]) * scale)),
		"gold": int(round(float(m_def["gold"]) * scale)),
		"exp": int(round(float(m_def["exp"]) * scale)),
	}
	monster_spawned.emit(active_monster)
	state_changed.emit()

func step_combat_tick() -> void:
	if is_modal_open or active_monster.is_empty():
		return
	var st := compute_stats()

	if is_resting:
		var heal: int = maxi(6, int(round(float(st["max_hp"]) * 0.14)))
		var prev_hp := hp
		hp = clampi(hp + heal, 1, int(st["max_hp"]))
		energy = clampf(energy + 9.0, 0.0, 100.0)
		hunger = clampf(hunger - 0.25, 0.0, 100.0)
		mood = clampf(mood + 1.5, 0.0, 100.0)
		if hp > prev_hp:
			combat_hit.emit("hero", "+%d HP" % (hp - prev_hp), false, true, false)
		if hp >= int(st["max_hp"]) and energy >= 95.0:
			is_resting = false
			add_log("⛺ พักเต็มอิ่มแล้ว! %s ออกลุยต่อ!" % hero_name)
		state_changed.emit()
		return

	turn_counter += 1
	hp = clampi(hp, 1, int(st["max_hp"]))

	if int(st["regen"]) > 0 and hp < int(st["max_hp"]):
		var reg: int = maxi(2, int(round(float(st["max_hp"]) * float(st["regen"]) / 100.0)))
		hp = clampi(hp + reg, 1, int(st["max_hp"]))
		combat_hit.emit("hero", "+%d" % reg, false, true, false)

	var dmg: int = maxi(1, int(round((float(st["atk"]) - float(active_monster["def"]) * 0.55) * randf_range(0.9, 1.1))))
	var is_crit: bool = randf() * 100.0 < float(st["crit"])
	var is_skill := false
	if is_crit:
		dmg = int(round(dmg * float(st["crit_m"])))

	if class_id == "mage" and randf() < 0.25:
		dmg = int(round(dmg * 1.8))
		is_skill = true
	elif class_id == "archmage" and randf() < 0.35:
		dmg = int(round(dmg * 2.4))
		is_skill = true
	elif class_id == "berserker" and hp < float(st["max_hp"]) * 0.6:
		dmg = int(round(dmg * 1.45))
		is_skill = true
	elif class_id == "beastmaster":
		dmg += maxi(2, int(round(float(st["atk"]) * 0.3)))

	if class_id == "paladin" and turn_counter % 3 == 0:
		var pheal: int = int(round(float(st["max_hp"]) * 0.1))
		hp = clampi(hp + pheal, 1, int(st["max_hp"]))
		combat_hit.emit("hero", "+%d ✨" % pheal, false, true, false)

	active_monster["hp"] = maxi(0, int(active_monster["hp"]) - dmg)
	var label := "%d! ✨" % dmg if is_skill else ("%d! 💥" % dmg if is_crit else "%d" % dmg)
	combat_hit.emit("monster", label, is_crit, false, is_skill)

	if int(st["lifesteal"]) > 0:
		hp = clampi(hp + maxi(1, int(round(float(dmg) * float(st["lifesteal"]) / 100.0))), 1, int(st["max_hp"]))

	hunger = clampf(hunger - 0.75, 0.0, 100.0)
	energy = clampf(energy - 0.9, 0.0, 100.0)
	mood = clampf(mood - (1.2 if hunger < 20.0 else 0.15), 0.0, 100.0)

	if int(active_monster["hp"]) <= 0:
		_on_monster_killed(st)
		return

	# Monster counter-attack
	var mdmg: int = maxi(1, int(round(float(active_monster["atk"]) - float(st["def"]) * 0.65)))
	if class_id == "knight":
		mdmg = max(1, int(round(mdmg * 0.85)))
	elif class_id == "paladin":
		mdmg = max(1, int(round(mdmg * 0.8)))

	hp = max(0, hp - mdmg)
	combat_hit.emit("hero", "-%d" % mdmg, false, false, false)

	if hp <= 0:
		hp = max(10, int(round(st["max_hp"] * 0.25)))
		is_resting = true
		stage_in_zone = 1
		mood = clampf(mood - 10.0, 0.0, 100.0)
		add_log("⛺ %s หมดแรง ถอยมาพักที่กองไฟก่อนนะ" % hero_name)
		spawn_current_monster()
		return

	state_changed.emit()

func _on_monster_killed(st: Dictionary) -> void:
	var g_gain := int(round(active_monster["gold"] * (1.0 + st["gold_pct"] / 100.0)))
	var e_gain := int(round(active_monster["exp"] * (1.1 if class_id == "novice" else 1.0)))
	gold += g_gain
	exp += e_gain
	monsters_defeated += 1
	mood = clampf(mood + (12.0 if active_monster["is_boss"] else 2.5), 0.0, 100.0)
	add_log("⚔️ ปราบ %s! (+%d🪙, +%d EXP)" % [active_monster["name"], g_gain, e_gain])
	monster_defeated.emit(active_monster)

	# Drop equipment
	var drop_chance := 100.0 if active_monster["is_boss"] else clampf(38.0 + st["drop_pct"], 10.0, 92.0)
	if randf() * 100.0 < drop_chance:
		var item := generate_equipment(level, current_zone, "rare" if active_monster["is_boss"] else "")
		if inventory.size() < MAX_INVENTORY:
			inventory.push_front(item)
			add_log("🎁 ดรอป [%s] %s!" % [RARITY_META[item["rarity"]]["label"], item["name"]])
		else:
			var val := get_sell_value(item)
			gold += val
			add_log("🎒 กระเป๋าเต็ม ขาย %s ได้ +%d🪙" % [item["name"], val])

	# Level up
	var leveled := false
	while exp >= exp_to_next:
		exp -= exp_to_next
		level += 1
		exp_to_next = exp_required(level)
		leveled = true
		add_log("🎉 เลเวลอัปเป็น Lv.%d!" % level)
	if leveled:
		var nst := compute_stats()
		hp = clampi(hp + int(round(nst["max_hp"] * 0.4)), 1, nst["max_hp"])

	# Evolution check
	var opened_evo := false
	if can_evolve_now():
		is_modal_open = true
		opened_evo = true
		modal_requested.emit("evolve", CLASSES[class_id]["children"])

	# Stage progression
	if active_monster["is_boss"]:
		gems += 3
		stage_in_zone = 1
		if current_zone + 1 < ZONES.size():
			current_zone += 1
			highest_zone = max(highest_zone, current_zone)
			add_log("🏆 ปลดล็อกดินแดนใหม่: %s (+3💎)!" % ZONES[current_zone]["name"])
			zone_changed.emit(current_zone)
		if not opened_evo:
			_offer_relics()
	else:
		if stage_in_zone == 2 and not opened_evo:
			_offer_relics()
		stage_in_zone += 1

	spawn_current_monster()
	save_game()

func _offer_relics() -> void:
	var pool := RELICS.duplicate()
	pool.shuffle()
	is_modal_open = true
	modal_requested.emit("relic", pool.slice(0, 3))

func generate_equipment(lv: int, z_idx: int, min_rarity := "") -> Dictionary:
	var tpl: Dictionary = ITEM_TEMPLATES[randi() % ITEM_TEMPLATES.size()]
	var order := ["common", "uncommon", "rare", "epic", "legendary"]
	var r := randf() * 100.0
	var bonus := z_idx * 4.5
	var rarity := "common"
	if r < 2.0 + bonus * 0.35:
		rarity = "legendary"
	elif r < 9.0 + bonus * 0.9:
		rarity = "epic"
	elif r < 24.0 + bonus * 1.4:
		rarity = "rare"
	elif r < 54.0 + bonus:
		rarity = "uncommon"
	if min_rarity != "" and order.find(rarity) < order.find(min_rarity):
		rarity = min_rarity

	var mult: float = RARITY_META[rarity]["mult"]
	var pscale := 1.0 + (lv - 1) * 0.28 + z_idx * 0.65
	return {
		"id": _next_id(),
		"name": tpl["name"],
		"slot": tpl["slot"],
		"style": tpl["style"],
		"rarity": rarity,
		"level": 0,
		"atk": int(round(tpl["atk"] * 5.5 * pscale * mult)),
		"def": int(round(tpl["def"] * 3.5 * pscale * mult)),
		"hp": int(round(tpl["hp"] * 22.0 * pscale * mult)),
		"crit": int(round(tpl["crit"] * 4.0 * mult)),
	}

# --- Player Actions ---
func feed_hero(meal: String) -> void:
	var cost := 0 if meal == "apple" else 35
	if gold < cost:
		return
	gold -= cost
	var st := compute_stats()
	hunger = clampf(hunger + (28.0 if meal == "apple" else 65.0), 0.0, 100.0)
	mood = clampf(mood + (8.0 if meal == "apple" else 20.0), 0.0, 100.0)
	hp = clampi(hp + int(round(st["max_hp"] * (0.22 if meal == "apple" else 0.55))), 1, st["max_hp"])
	if meal == "feast":
		aff_str += 1
	add_log("🍎 ให้แอปเปิ้ลแล้ว!" if meal == "apple" else "🍖 จัดมื้อใหญ่สุดฟิน!")
	state_changed.emit()

func toggle_rest() -> void:
	is_resting = not is_resting
	add_log("⛺ จุดกองไฟพักผ่อน..." if is_resting else "⚔️ ออกล่ามอนสเตอร์ต่อ!")
	state_changed.emit()

func cheer_hero() -> void:
	var now := Time.get_unix_time_from_system()
	if now - last_cheer_time < 8.0:
		return
	last_cheer_time = now
	mood = clampf(mood + 18.0, 0.0, 100.0)
	energy = clampf(energy + 6.0, 0.0, 100.0)
	add_log("💖 ลูบหัวให้กำลังใจ %s!" % hero_name)
	state_changed.emit()

func train_hero(kind: String) -> void:
	if energy < 15.0 or gold < 20:
		return
	gold -= 20
	energy = clampf(energy - 15.0, 0.0, 100.0)
	hunger = clampf(hunger - 6.0, 0.0, 100.0)
	mood = clampf(mood + 4.0, 0.0, 100.0)
	if kind == "str":
		aff_str += 3
		bonus_atk += 2
		bonus_hp += 8
	elif kind == "int":
		aff_int += 3
		bonus_atk += 3
	else:
		aff_agi += 3
		bonus_atk += 1
		bonus_crit += 1
	add_log("🏋️ ฝึกฝนสาย %s สำเร็จ! ค่าพลังถาวรเพิ่มขึ้น" % kind.to_upper())
	state_changed.emit()

func can_evolve_now() -> bool:
	var tier: int = CLASSES[class_id]["tier"]
	return (tier == 0 and level >= EVOLUTION_LV_1) or (tier == 1 and level >= EVOLUTION_LV_2)

func get_recommended_evolution() -> String:
	var children: Array = CLASSES[class_id]["children"]
	if children.is_empty():
		return ""
	if class_id == "novice":
		if aff_int >= aff_str and aff_int >= aff_agi and aff_int > 0:
			return "mage"
		if aff_agi >= aff_str and aff_agi >= aff_int and aff_agi > 0:
			return "rogue"
		return "knight"
	if class_id == "knight":
		return "paladin" if mood >= 65.0 else "berserker"
	if class_id == "mage":
		return "alchemist" if (aff_agi + aff_str) >= aff_int else "archmage"
	return "beastmaster" if mood >= 65.0 else "assassin"

func evolve_to(target_id: String) -> void:
	if target_id not in CLASSES[class_id]["children"]:
		return
	class_id = target_id
	is_modal_open = false
	mood = 100.0
	energy = 100.0
	hp = compute_stats()["max_hp"]
	add_log("🌟 วิวัฒนาการเป็น %s สำเร็จ!" % CLASSES[class_id]["name"])
	hero_evolved.emit(class_id)
	fashion_changed.emit()
	state_changed.emit()
	save_game()

func pick_relic(relic_id: String) -> void:
	active_relics.append(relic_id)
	is_modal_open = false
	for r in RELICS:
		if r["id"] == relic_id:
			add_log("✨ ได้รับบัฟ Roguelike: %s" % r["name"])
	state_changed.emit()
	save_game()

func equip_item(item_id: String) -> void:
	for i in range(inventory.size()):
		if inventory[i]["id"] == item_id:
			var item: Dictionary = inventory[i]
			inventory.remove_at(i)
			var prev = equipped[item["slot"]]
			if prev != null:
				inventory.push_front(prev)
			equipped[item["slot"]] = item
			add_log("👗 สวมใส่ %s แล้ว!" % item["name"])
			fashion_changed.emit()
			state_changed.emit()
			save_game()
			return

func upgrade_item(item_id: String) -> void:
	for slot in ["weapon", "armor", "accessory"]:
		var eq = equipped[slot]
		if eq != null and eq["id"] == item_id:
			var cost := get_upgrade_cost(eq)
			if gold < cost:
				return
			gold -= cost
			eq["level"] = int(eq["level"]) + 1
			add_log("🔨 ตีบวก %s เป็น +%d!" % [eq["name"], eq["level"]])
			state_changed.emit()
			save_game()
			return
	for item in inventory:
		if item["id"] == item_id:
			var cost := get_upgrade_cost(item)
			if gold < cost:
				return
			gold -= cost
			item["level"] = int(item["level"]) + 1
			add_log("🔨 ตีบวก %s เป็น +%d!" % [item["name"], item["level"]])
			state_changed.emit()
			save_game()
			return

func sell_item(item_id: String) -> void:
	for i in range(inventory.size()):
		if inventory[i]["id"] == item_id:
			var val := get_sell_value(inventory[i])
			gold += val
			add_log("💰 ขาย %s ได้ +%d🪙" % [inventory[i]["name"], val])
			inventory.remove_at(i)
			state_changed.emit()
			save_game()
			return

func select_zone(idx: int) -> void:
	if idx < 0 or idx > highest_zone or idx >= ZONES.size():
		return
	current_zone = idx
	stage_in_zone = 1
	is_resting = false
	add_log("🗺️ เดินทางสู่เกาะ %s" % ZONES[idx]["name"])
	zone_changed.emit(idx)
	spawn_current_monster()
	save_game()

func rebirth() -> void:
	if level < 10:
		return
	gems += max(5, int(level * 0.8))
	rebirth_count += 1
	class_id = "novice"
	level = 1
	exp = 0
	exp_to_next = exp_required(1)
	aff_str = 0
	aff_int = 0
	aff_agi = 0
	current_zone = 0
	stage_in_zone = 1
	active_relics.clear()
	hunger = 100.0
	energy = 100.0
	mood = 100.0
	hp = compute_stats()["max_hp"]
	add_log("♻️ จุติใหม่รอบที่ %d! พลังถาวร +%d%%" % [rebirth_count, rebirth_count * 15])
	zone_changed.emit(0)
	fashion_changed.emit()
	spawn_current_monster()
	save_game()

# --- Persistence & Offline Idle Progress ---
func save_game() -> void:
	last_saved_unix = int(Time.get_unix_time_from_system())
	var data := {
		"hero_name": hero_name, "class_id": class_id, "level": level, "exp": exp,
		"exp_to_next": exp_to_next, "hp": hp, "gold": gold, "gems": gems,
		"rebirth_count": rebirth_count, "bonus_atk": bonus_atk, "bonus_def": bonus_def,
		"bonus_hp": bonus_hp, "bonus_crit": bonus_crit, "hunger": hunger,
		"energy": energy, "mood": mood, "aff_str": aff_str, "aff_int": aff_int,
		"aff_agi": aff_agi, "current_zone": current_zone, "highest_zone": highest_zone,
		"stage_in_zone": stage_in_zone, "monsters_defeated": monsters_defeated,
		"equipped": equipped, "inventory": inventory, "active_relics": active_relics,
		"last_saved_unix": last_saved_unix
	}
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(data))

func load_game() -> bool:
	if not FileAccess.file_exists(SAVE_PATH):
		return false
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if not f:
		return false
	var parsed = JSON.parse_string(f.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		return false
	hero_name = parsed.get("hero_name", "โมจิ")
	class_id = parsed.get("class_id", "novice")
	level = int(parsed.get("level", 1))
	exp = int(parsed.get("exp", 0))
	exp_to_next = int(parsed.get("exp_to_next", 45))
	hp = int(parsed.get("hp", 95))
	gold = int(parsed.get("gold", 50))
	gems = int(parsed.get("gems", 0))
	rebirth_count = int(parsed.get("rebirth_count", 0))
	bonus_atk = int(parsed.get("bonus_atk", 0))
	bonus_def = int(parsed.get("bonus_def", 0))
	bonus_hp = int(parsed.get("bonus_hp", 0))
	bonus_crit = int(parsed.get("bonus_crit", 0))
	hunger = float(parsed.get("hunger", 85.0))
	energy = float(parsed.get("energy", 90.0))
	mood = float(parsed.get("mood", 85.0))
	aff_str = int(parsed.get("aff_str", 0))
	aff_int = int(parsed.get("aff_int", 0))
	aff_agi = int(parsed.get("aff_agi", 0))
	current_zone = int(parsed.get("current_zone", 0))
	highest_zone = int(parsed.get("highest_zone", 0))
	stage_in_zone = int(parsed.get("stage_in_zone", 1))
	monsters_defeated = int(parsed.get("monsters_defeated", 0))
	equipped = parsed.get("equipped", {"weapon": null, "armor": null, "accessory": null})
	inventory = parsed.get("inventory", [])
	active_relics = parsed.get("active_relics", [])
	last_saved_unix = int(parsed.get("last_saved_unix", Time.get_unix_time_from_system()))
	spawn_current_monster()
	return true

func _apply_offline_progress() -> void:
	var elapsed := int(Time.get_unix_time_from_system()) - last_saved_unix
	if elapsed < 30:
		return
	elapsed = mini(elapsed, 12 * 3600)
	var kills: int = maxi(1, int(elapsed / 8))
	var z: Dictionary = ZONES[clampi(current_zone, 0, ZONES.size() - 1)]
	var m_def: Dictionary = z["monsters"][0]
	var g_gain := int(kills * m_def["gold"] * 0.85)
	var e_gain := int(kills * m_def["exp"] * 0.85)
	gold += g_gain
	exp += e_gain
	monsters_defeated += kills
	while exp >= exp_to_next:
		exp -= exp_to_next
		level += 1
		exp_to_next = exp_required(level)
	hp = compute_stats()["max_hp"]
	add_log("🌙 ฟาร์มออฟไลน์ปราบ %d ตัว ได้ +%d🪙!" % [kills, g_gain])
	call_deferred("_emit_offline_modal", {"elapsed": elapsed, "kills": kills, "gold": g_gain, "exp": e_gain})

func _emit_offline_modal(summary: Dictionary) -> void:
	is_modal_open = true
	modal_requested.emit("offline", summary)
