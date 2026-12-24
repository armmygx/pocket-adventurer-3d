extends Node

# ==============================================================================
# Pocket Adventurer 3D - Full Action-Idle RPG State (Auto + Manual + 6 Skills)
# Compatible with Godot 4.8 strict GDScript typing
# ==============================================================================

signal state_changed
signal skill_cast_requested(skill_id: String, skill_data: Dictionary)
signal manual_attack_requested
signal loot_dropped(icon: String, label: String, color: Color)
signal zone_changed(zone_index: int)
signal boss_wave_triggered
signal hero_evolved(new_class_id: String)
signal fashion_changed
signal modal_requested(modal_type: String, payload: Variant)

const SAVE_PATH: String = "user://pocket_adventurer_3d_v2.json"
const MAX_INVENTORY: int = 30
const EVOLUTION_LV_1: int = 5
const EVOLUTION_LV_2: int = 12
const KILLS_PER_STAGE: int = 10

# --- Digimon-style 3-Tier Class Evolution Tree ---
const CLASSES: Dictionary = {
	"novice": {
		"name": "นักผจญภัยฝึกหัด", "tier": 0,
		"color": Color(0.28, 0.52, 0.85), "accent": Color(0.98, 0.82, 0.35), "hair": Color(0.92, 0.72, 0.55),
		"hp_m": 1.0, "atk_m": 1.0, "def_m": 1.0, "crit": 10, "crit_m": 1.65,
		"passive": "ใจสู้ไม่ถอย: รับ EXP เพิ่ม +15%", "children": ["knight", "mage", "rogue"]
	},
	"knight": {
		"name": "อัศวินดาบยักษ์", "tier": 1,
		"color": Color(0.22, 0.48, 0.88), "accent": Color(0.92, 0.94, 0.98), "hair": Color(0.94, 0.78, 0.45),
		"hp_m": 1.4, "atk_m": 1.22, "def_m": 1.45, "crit": 12, "crit_m": 1.7,
		"passive": "เกราะผู้พิทักษ์: ลดดาเมจที่ได้รับ 15%", "children": ["paladin", "berserker"]
	},
	"mage": {
		"name": "จอมเวทมนตรา", "tier": 1,
		"color": Color(0.55, 0.35, 0.85), "accent": Color(0.99, 0.86, 0.28), "hair": Color(0.85, 0.68, 0.96),
		"hp_m": 1.1, "atk_m": 1.45, "def_m": 1.08, "crit": 15, "crit_m": 1.8,
		"passive": "ศรเวทมนตร์: ดาเมจสกิลทั้งหมดแรงขึ้น +25%", "children": ["archmage", "alchemist"]
	},
	"rogue": {
		"name": "นักล่าเงาสายลม", "tier": 1,
		"color": Color(0.18, 0.66, 0.62), "accent": Color(0.96, 0.68, 0.30), "hair": Color(0.32, 0.82, 0.75),
		"hp_m": 1.18, "atk_m": 1.32, "def_m": 1.12, "crit": 24, "crit_m": 1.9,
		"passive": "ก้าวพริบตา: คริสูง + วิ่งไว + ทอง +15%", "children": ["assassin", "beastmaster"]
	},
	"paladin": {
		"name": "พาลาดินศักดิ์สิทธิ์", "tier": 2,
		"color": Color(0.95, 0.76, 0.12), "accent": Color(1.0, 0.98, 0.90), "hair": Color(1.0, 0.90, 0.55),
		"hp_m": 1.9, "atk_m": 1.58, "def_m": 1.95, "crit": 16, "crit_m": 1.85,
		"passive": "แสงเยียวยา: ฟื้นเลือดอัตโนมัติ 4% ทุกวินาที", "children": []
	},
	"berserker": {
		"name": "เบอร์เซิร์กเกอร์ทมิฬ", "tier": 2,
		"color": Color(0.85, 0.18, 0.22), "accent": Color(0.98, 0.78, 0.32), "hair": Color(0.95, 0.35, 0.35),
		"hp_m": 1.75, "atk_m": 2.05, "def_m": 1.45, "crit": 22, "crit_m": 2.05,
		"passive": "คลั่งศึกผ่าปฐพี: โจมตีกวาดรุนแรง +35%", "children": []
	},
	"archmage": {
		"name": "มหาจอมเวทดารา", "tier": 2,
		"color": Color(0.38, 0.22, 0.78), "accent": Color(0.45, 0.85, 1.0), "hair": Color(0.68, 0.85, 1.0),
		"hp_m": 1.42, "atk_m": 2.25, "def_m": 1.28, "crit": 20, "crit_m": 2.1,
		"passive": "จ้าวแห่งเวท: ลดคูลดาวน์สกิล 20% & สกิลแรง +40%", "children": []
	},
	"alchemist": {
		"name": "นักปรุงยาอัจฉริยะ", "tier": 2,
		"color": Color(0.16, 0.58, 0.55), "accent": Color(0.96, 0.88, 0.35), "hair": Color(0.58, 0.92, 0.72),
		"hp_m": 1.65, "atk_m": 1.78, "def_m": 1.5, "crit": 18, "crit_m": 1.9,
		"passive": "น้ำยาโชคลาภ: ดรอปไอเทม +35% & ทอง +30%", "children": []
	},
	"assassin": {
		"name": "นักฆ่าเงาจันทร์", "tier": 2,
		"color": Color(0.18, 0.20, 0.28), "accent": Color(0.75, 0.45, 0.98), "hair": Color(0.78, 0.72, 0.92),
		"hp_m": 1.48, "atk_m": 2.0, "def_m": 1.32, "crit": 38, "crit_m": 2.4,
		"passive": "คมมีดปลิดชีพ: คริติคอลแรง 2.4x!", "children": []
	},
	"beastmaster": {
		"name": "ผู้ฝึกอสูรพงไพร", "tier": 2,
		"color": Color(0.85, 0.42, 0.14), "accent": Color(0.42, 0.85, 0.55), "hair": Color(0.95, 0.62, 0.35),
		"hp_m": 1.75, "atk_m": 1.82, "def_m": 1.55, "crit": 26, "crit_m": 1.95,
		"passive": "จิตวิญญาณป่า: ATK +25% & ทอง +25%", "children": []
	},
}

# --- 6 Active Skills (3x2 Skill Deck matching Screenshot) ---
const SKILLS: Array = [
	{
		"id": "x_slash", "slot": 0, "icon": "✖️", "name": "กางเขนทมิฬผ่าพิภพ",
		"unlock_lv": 1, "cd": 5.0, "hits": 3, "mult": 1.45, "radius": 5.2,
		"color": Color(0.95, 0.78, 0.20),
		"desc": "ฟาดคลื่นดาบกางเขนทมิฬ 3 ฮิต ใส่ศัตรูรอบด้าน"
	},
	{
		"id": "whirlwind", "slot": 1, "icon": "🌪️", "name": "พายุคมดาบหมุนวน",
		"unlock_lv": 1, "cd": 7.0, "hits": 4, "mult": 1.15, "radius": 4.8,
		"color": Color(0.30, 0.85, 0.98),
		"desc": "หมุนตัวฟันพายุรอบทิศ 4 ฮิตซ้อน กวาดมอนสเตอร์เป็นฝูง"
	},
	{
		"id": "meteor", "slot": 2, "icon": "☄️", "name": "ฝนอุกกาบาตเพลิง",
		"unlock_lv": 3, "cd": 10.0, "hits": 3, "mult": 1.85, "radius": 6.0,
		"color": Color(0.98, 0.42, 0.15),
		"desc": "เรียกอุกกาบาตเพลิงถล่มพื้นที่ 3 ลูกซ้อน รุนแรงมาก"
	},
	{
		"id": "holy_light", "slot": 3, "icon": "✨", "name": "แสงศักดิ์สิทธิ์พิทักษ์",
		"unlock_lv": 6, "cd": 12.0, "hits": 2, "mult": 1.55, "radius": 5.5, "heal_pct": 0.35,
		"color": Color(0.40, 0.95, 0.55),
		"desc": "ฟื้นฟู HP 35% ทันที พร้อมระเบิดแสงศักดิ์สิทธิ์รอบตัว"
	},
	{
		"id": "shadow_dash", "slot": 4, "icon": "⚡", "name": "ก้าวเงาอัสนี",
		"unlock_lv": 10, "cd": 8.5, "hits": 4, "mult": 1.60, "radius": 6.5, "force_crit": true,
		"color": Color(0.75, 0.42, 1.0),
		"desc": "พุ่งฟันความเร็วแสง 4 ฮิต ติดคริติคอล 100%!"
	},
	{
		"id": "starlight_ult", "slot": 5, "icon": "🌟", "name": "ทัณฑ์ดาราพิพากษา",
		"unlock_lv": 15, "cd": 15.0, "hits": 5, "mult": 2.10, "radius": 8.5, "force_crit": true,
		"color": Color(1.0, 0.85, 0.25),
		"desc": "ท่าไม้ตายสูงสุด! วงเวทดาราถล่มทั้งแมพ 5 ฮิตซ้อน"
	},
]

# --- 4 Regions (Zones) with Screenshot-inspired Monsters (Mushroom Axe, Dire Wolf, Golem, Wyrm) ---
const ZONES: Array = [
	{
		"id": "emerald_wood", "region_code": "Region 01", "name": "ป่ามรกตแห่งการเริ่มต้น", "rec_lv": 1,
		"ground_a": Color(0.36, 0.56, 0.20), "ground_b": Color(0.56, 0.66, 0.26), "dirt": Color(0.52, 0.42, 0.26),
		"monsters": [
			{"name": "เห็ดนักรบขวาน", "type": "shroom_axe", "color": Color(0.92, 0.28, 0.18), "hp": 48, "atk": 6, "def": 1, "gold": 18, "exp": 20},
			{"name": "หมาป่าเขี้ยวทมิฬ", "type": "dire_wolf", "color": Color(0.32, 0.30, 0.34), "hp": 58, "atk": 8, "def": 2, "gold": 22, "exp": 24},
			{"name": "สไลม์มรกต", "type": "slime", "color": Color(0.35, 0.82, 0.48), "hp": 42, "atk": 5, "def": 1, "gold": 15, "exp": 16},
		],
		"boss": {"name": "ราชาเห็ดขวานยักษ์", "type": "boss_shroom", "color": Color(0.88, 0.20, 0.18), "hp": 320, "atk": 16, "def": 4, "gold": 140, "exp": 130}
	},
	{
		"id": "twilight_grove", "region_code": "Region 02", "name": "พงไพรสนธยาเรืองแสง", "rec_lv": 5,
		"ground_a": Color(0.20, 0.46, 0.38), "ground_b": Color(0.35, 0.58, 0.42), "dirt": Color(0.42, 0.36, 0.34),
		"monsters": [
			{"name": "หมาป่าเงาจันทร์", "type": "dire_wolf", "color": Color(0.22, 0.24, 0.36), "hp": 165, "atk": 19, "def": 5, "gold": 52, "exp": 62},
			{"name": "เห็ดสปอร์ม่วง", "type": "shroom_axe", "color": Color(0.60, 0.34, 0.88), "hp": 150, "atk": 17, "def": 5, "gold": 46, "exp": 56},
		],
		"boss": {"name": "จ่าฝูงหมาป่าอัลฟ่า", "type": "boss_wolf", "color": Color(0.18, 0.18, 0.26), "hp": 980, "atk": 38, "def": 11, "gold": 360, "exp": 340}
	},
	{
		"id": "crystal_sanctum", "region_code": "Region 03", "name": "วิหารคริสตัลโบราณ", "rec_lv": 10,
		"ground_a": Color(0.36, 0.50, 0.48), "ground_b": Color(0.55, 0.62, 0.65), "dirt": Color(0.56, 0.58, 0.64),
		"monsters": [
			{"name": "โกเล็มศิลาคริสตัล", "type": "golem", "color": Color(0.42, 0.72, 0.94), "hp": 460, "atk": 42, "def": 15, "gold": 135, "exp": 165},
			{"name": "หมาป่าเกล็ดน้ำแข็ง", "type": "dire_wolf", "color": Color(0.52, 0.76, 0.92), "hp": 420, "atk": 45, "def": 13, "gold": 128, "exp": 155},
		],
		"boss": {"name": "มหาโกเล็มอัญมณี", "type": "crystal_golem", "color": Color(0.24, 0.58, 0.92), "hp": 2650, "atk": 78, "def": 28, "gold": 920, "exp": 860}
	},
	{
		"id": "dragon_ridge", "region_code": "Region 04", "name": "หุบเขาเพลิงราชันมังกร", "rec_lv": 15,
		"ground_a": Color(0.46, 0.32, 0.20), "ground_b": Color(0.64, 0.42, 0.24), "dirt": Color(0.36, 0.22, 0.18),
		"monsters": [
			{"name": "ภูตเพลิงอสูร", "type": "imp", "color": Color(0.95, 0.36, 0.22), "hp": 1150, "atk": 85, "def": 28, "gold": 310, "exp": 390},
			{"name": "โกเล็มแมกมา", "type": "golem", "color": Color(0.78, 0.28, 0.16), "hp": 1320, "atk": 92, "def": 34, "gold": 350, "exp": 430},
		],
		"boss": {"name": "จักรพรรดิมังกรเพลิง", "type": "dragon", "color": Color(0.90, 0.18, 0.18), "hp": 6800, "atk": 155, "def": 52, "gold": 2400, "exp": 2200}
	},
]

const RARITY_META: Dictionary = {
	"common": {"label": "ธรรมดา", "mult": 1.0, "sell": 18, "color": Color(0.62, 0.66, 0.72)},
	"uncommon": {"label": "ชั้นดี", "mult": 1.4, "sell": 38, "color": Color(0.22, 0.82, 0.42)},
	"rare": {"label": "หายาก", "mult": 1.95, "sell": 85, "color": Color(0.28, 0.62, 1.0)},
	"epic": {"label": "มหากาพย์", "mult": 2.75, "sell": 190, "color": Color(0.74, 0.38, 1.0)},
	"legendary": {"label": "ตำนาน", "mult": 4.0, "sell": 450, "color": Color(1.0, 0.72, 0.15)},
}

const ITEM_TEMPLATES: Array = [
	{"name": "ดาบยักษ์ไม้โอ๊ค", "slot": "weapon", "style": "wooden_sword", "atk": 1.0, "def": 0.0, "hp": 0.0, "crit": 0.2},
	{"name": "ดาบยักษ์ผ่าปฐพี", "slot": "weapon", "style": "buster_greatsword", "atk": 1.35, "def": 0.15, "hp": 0.15, "crit": 0.3},
	{"name": "ขวานศึกเพลิงอสูร", "slot": "weapon", "style": "crimson_axe", "atk": 1.42, "def": 0.1, "hp": 0.2, "crit": 0.35},
	{"name": "คทาดาราคริสตัล", "slot": "weapon", "style": "crystal_staff", "atk": 1.38, "def": 0.0, "hp": 0.15, "crit": 0.4},
	{"name": "ดาบคู่เขี้ยวสายลม", "slot": "weapon", "style": "wind_dagger", "atk": 1.18, "def": 0.0, "hp": 0.0, "crit": 0.8},
	{"name": "ค้อนยักษ์ราชันมังกร", "slot": "weapon", "style": "dragon_hammer", "atk": 1.5, "def": 0.2, "hp": 0.3, "crit": 0.25},
	{"name": "เสื้อคลุมนักพเนจร", "slot": "armor", "style": "traveler_cloak", "atk": 0.0, "def": 0.95, "hp": 1.0, "crit": 0.0},
	{"name": "เกราะมรกตพงไพร", "slot": "armor", "style": "slime_armor", "atk": 0.1, "def": 1.15, "hp": 1.15, "crit": 0.0},
	{"name": "ชุดคลุมดาราเวท", "slot": "armor", "style": "mage_robe", "atk": 0.3, "def": 0.9, "hp": 1.0, "crit": 0.25},
	{"name": "เกราะทองราชันตะวัน", "slot": "armor", "style": "sun_plate", "atk": 0.2, "def": 1.4, "hp": 1.4, "crit": 0.1},
	{"name": "ผ้าพันคอแดงผู้กล้า", "slot": "accessory", "style": "cozy_scarf", "atk": 0.25, "def": 0.5, "hp": 0.95, "crit": 0.2},
	{"name": "สร้อยมณีสวรรค์", "slot": "accessory", "style": "gem_necklace", "atk": 0.5, "def": 0.35, "hp": 0.65, "crit": 0.4},
	{"name": "ตรามังกรทอง", "slot": "accessory", "style": "dragon_badge", "atk": 0.7, "def": 0.35, "hp": 0.6, "crit": 0.6},
]

const WINGS: Dictionary = {
	"none": {"name": "ไม่ใส่ปีก", "atk_pct": 0, "hp_pct": 0, "cost_gems": 0, "color": Color(0.7, 0.7, 0.7)},
	"fairy_wings": {"name": "ปีกภูตพฤกษา", "atk_pct": 12, "hp_pct": 10, "cost_gems": 15, "color": Color(0.38, 0.96, 0.72)},
	"angel_wings": {"name": "ปีกทูตสวรรค์", "atk_pct": 22, "hp_pct": 25, "cost_gems": 35, "color": Color(0.98, 0.96, 0.85)},
	"demon_wings": {"name": "ปีกจอมมารทมิฬ", "atk_pct": 38, "hp_pct": 20, "cost_gems": 60, "color": Color(0.62, 0.18, 0.88)},
	"dragon_wings": {"name": "ปีกราชันมังกรทอง", "atk_pct": 55, "hp_pct": 45, "cost_gems": 100, "color": Color(1.0, 0.72, 0.12)},
}

const COSTUMES: Dictionary = {
	"default": {"name": "ชุดประจำอาชีพ", "atk_pct": 0, "cost_gems": 0, "color": Color(0.4, 0.6, 0.9)},
	"crimson_hero": {"name": "ชุดผู้กล้าเพลิงชาด", "atk_pct": 15, "cost_gems": 20, "color": Color(0.88, 0.18, 0.22)},
	"shadow_lord": {"name": "ชุดรัตติกาลทมิฬ", "atk_pct": 28, "cost_gems": 45, "color": Color(0.16, 0.15, 0.24)},
	"celestial_gold": {"name": "ชุดจักรพรรดิสวรรค์", "atk_pct": 45, "cost_gems": 80, "color": Color(0.98, 0.78, 0.18)},
}

const RELICS: Array = [
	{"id": "vampiric_fang", "name": "เขี้ยวดูดเลือด", "desc": "ดูดเลือด 8% จากดาเมจที่ทำได้", "lifesteal": 8},
	{"id": "sun_charm", "name": "ตราแห่งตะวัน", "desc": "พลังโจมตี (ATK) +22%", "atk_pct": 22},
	{"id": "oak_buckler", "name": "ศิลาพิทักษ์", "desc": "DEF +25% และ HP สูงสุด +18%", "def_pct": 25, "hp_pct": 18},
	{"id": "lucky_clover", "name": "โคลเวอร์นำโชค", "desc": "คริติคอล +12% และดรอป +25%", "crit": 12, "drop_pct": 25},
	{"id": "golden_pouch", "name": "ถุงทองราชัน", "desc": "ได้รับทองเพิ่มขึ้น +35%", "gold_pct": 35},
	{"id": "wind_boots", "name": "รองเท้าสายลม", "desc": "วิ่งและโจมตีเร็วขึ้น +20%", "spd_pct": 20},
]

# --- Live Mutable Game State ---
var hero_name: String = "Atraides"
var class_id: String = "novice"
var level: int = 1
var exp: int = 0
var exp_to_next: int = 45
var hp: int = 120
var gold: int = 150
var gems: int = 30
var rebirth_count: int = 0

var bonus_atk: int = 0
var bonus_def: int = 0
var bonus_hp: int = 0
var bonus_crit: int = 0

var hunger: float = 90.0
var energy: float = 92.0
var mood: float = 90.0
var last_cheer_time: float = 0.0

var aff_str: int = 0
var aff_int: int = 0
var aff_agi: int = 0

# Hybrid Control Modes!
var auto_hunt: bool = true
var auto_skill: bool = true
var auto_challenge_boss: bool = true
var is_resting: bool = false
var speed_mult: int = 1
var manual_move_vector: Vector2 = Vector2.ZERO

# Stage & Wave Progression (Region 01 · Stage 1-1 .. 1-10)
var current_zone: int = 0
var highest_zone: int = 0
var sub_stage: int = 1
var wave_kills: int = 0
var is_boss_wave: bool = false
var monsters_defeated: int = 0

# Skills & Cooldowns
var skill_levels: Dictionary = {
	"x_slash": 1, "whirlwind": 1, "meteor": 1,
	"holy_light": 1, "shadow_dash": 1, "starlight_ult": 1
}
var skill_cooldowns: Dictionary = {
	"x_slash": 0.0, "whirlwind": 0.0, "meteor": 0.0,
	"holy_light": 0.0, "shadow_dash": 0.0, "starlight_ult": 0.0
}

# Guide Quest System (Top-Left Tracker like Screenshot)
var quest_index: int = 1
var quest_progress: int = 0
var quest_target: int = 5
var quest_type: String = "kill" # kill, skill, upgrade

# Equipment, Costumes & Wings
var equipped: Dictionary = {"weapon": null, "armor": null, "accessory": null}
var inventory: Array = []
var owned_wings: Array = ["none"]
var equipped_wing: String = "none"
var owned_costumes: Array = ["default"]
var equipped_costume: String = "default"
var active_relics: Array = []
var logs: Array = []
var is_modal_open: bool = false
var last_saved_unix: int = 0

var _uid_counter: int = 1
var _regen_accum: float = 0.0
var _autosave_accum: float = 0.0

func _ready() -> void:
	randomize()
	if not load_game():
		_init_new_game()
	else:
		_apply_offline_progress()

func _process(delta: float) -> void:
	var dt: float = delta * float(speed_mult)
	var cd_changed: bool = false
	for sid in skill_cooldowns.keys():
		var cur_cd: float = float(skill_cooldowns[sid])
		if cur_cd > 0.0:
			skill_cooldowns[sid] = maxf(0.0, cur_cd - dt)
			cd_changed = true

	# Passive HP Regen & Campfire Rest
	_regen_accum += dt
	if _regen_accum >= 1.0:
		_regen_accum = 0.0
		var st: Dictionary = compute_stats()
		var max_hp_val: int = int(st["max_hp"])
		if is_resting:
			var heal: int = maxi(8, int(round(float(max_hp_val) * 0.16)))
			hp = clampi(hp + heal, 1, max_hp_val)
			energy = clampf(energy + 10.0, 0.0, 100.0)
			mood = clampf(mood + 2.0, 0.0, 100.0)
			if hp >= max_hp_val and energy >= 95.0:
				is_resting = false
				add_log("⛺ พักผ่อนเต็มพลัง! กลับเข้าสู่สนามรบ!")
			state_changed.emit()
		else:
			var regen_pct: float = float(st["regen_pct"])
			if regen_pct > 0.0 and hp < max_hp_val:
				var rheal: int = maxi(2, int(round(float(max_hp_val) * regen_pct / 100.0)))
				hp = clampi(hp + rheal, 1, max_hp_val)
				state_changed.emit()

	_autosave_accum += delta
	if _autosave_accum >= 15.0:
		_autosave_accum = 0.0
		save_game()

	if cd_changed:
		pass

func _init_new_game() -> void:
	equipped["weapon"] = {
		"id": _next_id(), "name": "ดาบยักษ์ผ่าปฐพีฝึกหัด", "slot": "weapon", "style": "buster_greatsword",
		"rarity": "uncommon", "level": 0, "atk": 9, "def": 1, "hp": 18, "crit": 4
	}
	var st: Dictionary = compute_stats()
	hp = int(st["max_hp"])
	add_log("⚔️ ยินดีต้อนรับสู่สนามรบ 3D! ปล่อย Auto หรือบังคับเดินกดสกิลเองได้เลย!")
	save_game()

func _next_id() -> String:
	_uid_counter += 1
	return "it_%d_%d" % [int(Time.get_unix_time_from_system()), _uid_counter]

func format_num(val: float) -> String:
	var a: float = absf(val)
	if a >= 1000000000.0:
		return "%.2fB" % (val / 1000000000.0)
	elif a >= 1000000.0:
		return "%.2fM" % (val / 1000000.0)
	elif a >= 10000.0:
		return "%.1fK" % (val / 1000.0)
	return "%d" % int(round(val))

func exp_required(lv: int) -> int:
	return int(round(45.0 * pow(1.34, float(lv - 1))))

func add_log(msg: String) -> void:
	logs.push_front(msg)
	if logs.size() > 25:
		logs.resize(25)

func compute_stats() -> Dictionary:
	var cls: Dictionary = CLASSES.get(class_id, CLASSES["novice"])
	var rb_mult: float = 1.0 + float(rebirth_count) * 0.18

	var base_hp: float = (95.0 + float(level - 1) * 24.0 + float(bonus_hp)) * float(cls["hp_m"]) * rb_mult
	var base_atk: float = (15.0 + float(level - 1) * 4.5 + float(bonus_atk)) * float(cls["atk_m"]) * rb_mult
	var base_def: float = (4.0 + float(level - 1) * 1.6 + float(bonus_def)) * float(cls["def_m"]) * rb_mult

	var eq_hp: int = 0
	var eq_atk: int = 0
	var eq_def: int = 0
	var eq_crit: int = 0
	for slot in ["weapon", "armor", "accessory"]:
		var item: Variant = equipped.get(slot, null)
		if typeof(item) == TYPE_DICTIONARY:
			var eff: Dictionary = get_item_stats(item)
			eq_hp += int(eff["hp"])
			eq_atk += int(eff["atk"])
			eq_def += int(eff["def"])
			eq_crit += int(eff["crit"])

	var atk_pct: float = 0.0
	var def_pct: float = 0.0
	var hp_pct: float = 0.0
	var spd_pct: float = 0.0
	var r_crit: int = 0
	var lifesteal: int = 0
	var gold_pct: int = 0
	var drop_pct: int = 0
	var regen_pct: float = 1.0

	# Wing & Costume Bonuses
	var wing_def: Dictionary = WINGS.get(equipped_wing, WINGS["none"])
	atk_pct += float(wing_def["atk_pct"])
	hp_pct += float(wing_def["hp_pct"])

	var cos_def: Dictionary = COSTUMES.get(equipped_costume, COSTUMES["default"])
	atk_pct += float(cos_def["atk_pct"])

	for rid in active_relics:
		for r_var in RELICS:
			var r: Dictionary = r_var
			if String(r["id"]) == String(rid):
				atk_pct += float(r.get("atk_pct", 0))
				def_pct += float(r.get("def_pct", 0))
				hp_pct += float(r.get("hp_pct", 0))
				spd_pct += float(r.get("spd_pct", 0))
				r_crit += int(r.get("crit", 0))
				lifesteal += int(r.get("lifesteal", 0))
				gold_pct += int(r.get("gold_pct", 0))
				drop_pct += int(r.get("drop_pct", 0))

	if class_id == "rogue":
		gold_pct += 15
		spd_pct += 15.0
	elif class_id == "beastmaster":
		atk_pct += 25.0
		gold_pct += 25
	elif class_id == "alchemist":
		drop_pct += 35
		gold_pct += 30
	elif class_id == "paladin":
		regen_pct += 4.0
	elif class_id == "berserker":
		atk_pct += 35.0

	var condition: String = "normal"
	var care_mult: float = 1.0
	if hunger >= 65.0 and mood >= 65.0 and energy >= 30.0:
		condition = "inspired"
		care_mult = 1.22
		drop_pct += 20
	elif hunger < 20.0 or energy < 15.0:
		condition = "tired"
		care_mult = 0.82

	var final_hp: int = maxi(30, int(round((base_hp + float(eq_hp)) * (1.0 + hp_pct / 100.0))))
	var final_atk: int = maxi(8, int(round((base_atk + float(eq_atk)) * (1.0 + atk_pct / 100.0) * care_mult)))
	var final_def: int = maxi(1, int(round((base_def + float(eq_def)) * (1.0 + def_pct / 100.0))))
	var final_crit: int = clampi(int(cls["crit"]) + bonus_crit + eq_crit + r_crit, 5, 85)
	var cp: int = final_atk * 18 + final_def * 12 + final_hp * 2 + final_crit * 25

	return {
		"max_hp": final_hp,
		"atk": final_atk,
		"def": final_def,
		"crit": final_crit,
		"crit_m": float(cls["crit_m"]),
		"lifesteal": lifesteal,
		"gold_pct": gold_pct,
		"drop_pct": drop_pct,
		"spd_pct": spd_pct,
		"regen_pct": regen_pct,
		"condition": condition,
		"cp": cp,
	}

func get_item_stats(item: Dictionary) -> Dictionary:
	var lv: int = int(item.get("level", 0))
	var m: float = 1.0 + float(lv) * 0.24
	return {
		"atk": int(round(float(item.get("atk", 0)) * m)),
		"def": int(round(float(item.get("def", 0)) * m)),
		"hp": int(round(float(item.get("hp", 0)) * m)),
		"crit": int(item.get("crit", 0)) + int(lv / 2),
	}

func get_upgrade_cost(item: Dictionary) -> int:
	var rar: String = String(item.get("rarity", "common"))
	var rmeta: Dictionary = RARITY_META.get(rar, RARITY_META["common"])
	var base: int = int(rmeta["sell"])
	var lv: int = int(item.get("level", 0))
	return int(round(float(base) * (1.2 + float(lv) * 0.85)))

func get_sell_value(item: Dictionary) -> int:
	var rar: String = String(item.get("rarity", "common"))
	var rmeta: Dictionary = RARITY_META.get(rar, RARITY_META["common"])
	var base: int = int(rmeta["sell"])
	var lv: int = int(item.get("level", 0))
	return int(round(float(base) * (1.0 + float(lv) * 0.45)))

# --- Monster Template Builder for 3D Field Spawner ---
func make_monster_instance_data(force_boss: bool = false) -> Dictionary:
	var z_idx: int = clampi(current_zone, 0, ZONES.size() - 1)
	var z: Dictionary = ZONES[z_idx]
	var m_def: Dictionary = {}
	if force_boss:
		m_def = z["boss"]
	else:
		var m_list: Array = z["monsters"]
		var pick_idx: int = randi() % m_list.size()
		m_def = m_list[pick_idx]

	var stage_scale: float = (1.0 + float(sub_stage - 1) * 0.16) * (1.0 + float(rebirth_count) * 0.18)
	var mhp: int = maxi(10, int(round(float(m_def["hp"]) * stage_scale)))
	return {
		"name": String(m_def["name"]),
		"type": String(m_def["type"]),
		"color": m_def["color"],
		"is_boss": force_boss,
		"hp": mhp,
		"max_hp": mhp,
		"atk": maxi(2, int(round(float(m_def["atk"]) * stage_scale))),
		"def": maxi(0, int(round(float(m_def["def"]) * stage_scale))),
		"gold": maxi(5, int(round(float(m_def["gold"]) * stage_scale))),
		"exp": maxi(5, int(round(float(m_def["exp"]) * stage_scale))),
	}

# --- Active Skill Casting (Manual Tap OR Auto-Skill AI) ---
func can_cast_skill(slot_idx: int) -> bool:
	if slot_idx < 0 or slot_idx >= SKILLS.size() or is_resting:
		return false
	var sk: Dictionary = SKILLS[slot_idx]
	var sid: String = String(sk["id"])
	if level < int(sk["unlock_lv"]):
		return false
	return float(skill_cooldowns.get(sid, 0.0)) <= 0.01

func request_cast_skill(slot_idx: int) -> bool:
	if not can_cast_skill(slot_idx):
		return false
	var sk: Dictionary = SKILLS[slot_idx]
	var sid: String = String(sk["id"])
	var cd_base: float = float(sk["cd"])
	if class_id == "archmage":
		cd_base *= 0.8
	skill_cooldowns[sid] = cd_base

	# Apply instant self-heal if skill has heal_pct
	var heal_pct: float = float(sk.get("heal_pct", 0.0))
	if heal_pct > 0.0:
		var st: Dictionary = compute_stats()
		var max_hp_val: int = int(st["max_hp"])
		hp = clampi(hp + int(round(float(max_hp_val) * heal_pct)), 1, max_hp_val)
		mood = clampf(mood + 8.0, 0.0, 100.0)
		energy = clampf(energy + 10.0, 0.0, 100.0)

	_advance_quest("skill", 1)
	skill_cast_requested.emit(sid, sk)
	state_changed.emit()
	return true

func get_skill_damage_mult(sk: Dictionary) -> float:
	var sid: String = String(sk["id"])
	var slv: int = int(skill_levels.get(sid, 1))
	var base_m: float = float(sk["mult"]) * (1.0 + float(slv - 1) * 0.14)
	if class_id == "mage":
		base_m *= 1.25
	elif class_id == "archmage":
		base_m *= 1.4
	return base_m

func upgrade_skill(sid: String) -> void:
	var cur_lv: int = int(skill_levels.get(sid, 1))
	var cost: int = get_skill_upgrade_cost(sid)
	if gold < cost:
		return
	gold -= cost
	skill_levels[sid] = cur_lv + 1
	_advance_quest("upgrade", 1)
	add_log("🔥 อัปเกรดสกิลเป็น Lv.%d สำเร็จ!" % (cur_lv + 1))
	state_changed.emit()
	save_game()

func get_skill_upgrade_cost(sid: String) -> int:
	var cur_lv: int = int(skill_levels.get(sid, 1))
	return int(round(45.0 * pow(1.42, float(cur_lv - 1))))

# --- Combat Damage Resolution & Monster Kill Rewards ---
func roll_hero_damage(skill_mult: float = 1.0, force_crit: bool = false) -> Dictionary:
	var st: Dictionary = compute_stats()
	var raw: float = float(st["atk"]) * skill_mult * randf_range(0.92, 1.12)
	var is_crit: bool = force_crit or (randf() * 100.0 < float(st["crit"]))
	if is_crit:
		raw *= float(st["crit_m"])
	var dmg: int = maxi(1, int(round(raw)))

	# Lifesteal
	var ls: int = int(st["lifesteal"])
	if ls > 0:
		var heal_amt: int = maxi(1, int(round(float(dmg) * float(ls) / 100.0)))
		hp = clampi(hp + heal_amt, 1, int(st["max_hp"]))

	return {"dmg": dmg, "is_crit": is_crit}

func apply_monster_hit_to_hero(mon_atk: int) -> int:
	if is_resting:
		return 0
	var st: Dictionary = compute_stats()
	var mdmg: int = maxi(1, int(round(float(mon_atk) - float(st["def"]) * 0.65)))
	if class_id in ["knight", "paladin"]:
		mdmg = maxi(1, int(round(float(mdmg) * 0.82)))
	hp = maxi(0, hp - mdmg)
	if hp <= 0:
		hp = maxi(15, int(round(float(st["max_hp"]) * 0.35)))
		is_boss_wave = false
		wave_kills = 0
		is_resting = true
		add_log("⛺ บาดเจ็บหนัก! ถอยกลับมาฟื้นพลังที่แคมป์ชั่วคราว")
	state_changed.emit()
	return mdmg

func register_monster_kill(m_data: Dictionary) -> void:
	var st: Dictionary = compute_stats()
	var is_boss: bool = bool(m_data.get("is_boss", false))
	var g_gain: int = int(round(float(m_data.get("gold", 15)) * (1.0 + float(st["gold_pct"]) / 100.0)))
	var exp_bonus: float = 1.15 if class_id == "novice" else 1.0
	var e_gain: int = int(round(float(m_data.get("exp", 18)) * exp_bonus))

	gold += g_gain
	exp += e_gain
	monsters_defeated += 1
	hunger = clampf(hunger - 0.35, 0.0, 100.0)
	energy = clampf(energy - 0.40, 0.0, 100.0)
	mood = clampf(mood + (10.0 if is_boss else 0.8), 0.0, 100.0)

	loot_dropped.emit("🪙", "x %s" % format_num(float(g_gain)), Color(1.0, 0.85, 0.25))
	loot_dropped.emit("⭐", "EXP +%s" % format_num(float(e_gain)), Color(0.55, 0.88, 1.0))

	_advance_quest("kill", 1)

	# Equipment Drop Roll
	var drop_chance: float = 100.0 if is_boss else clampf(26.0 + float(st["drop_pct"]), 10.0, 85.0)
	if randf() * 100.0 < drop_chance:
		var min_rar: String = "rare" if is_boss else ""
		var item: Dictionary = generate_equipment(level, current_zone, min_rar)
		var r_col: Color = RARITY_META[String(item["rarity"])]["color"]
		if inventory.size() < MAX_INVENTORY:
			inventory.push_front(item)
			loot_dropped.emit("⚔️", String(item["name"]), r_col)
			add_log("🎁 ดรอป [%s] %s!" % [String(RARITY_META[String(item["rarity"])]["label"]), String(item["name"])])
		else:
			var val: int = get_sell_value(item)
			gold += val

	# Level Up Check
	var leveled: bool = false
	while exp >= exp_to_next:
		exp -= exp_to_next
		level += 1
		exp_to_next = exp_required(level)
		leveled = true
		add_log("🎉 เลเวลอัปเป็น Lv.%d!" % level)
	if leveled:
		var nst: Dictionary = compute_stats()
		hp = int(nst["max_hp"])

	# Wave & Boss Progression
	if is_boss:
		is_boss_wave = false
		wave_kills = 0
		gems += 5
		loot_dropped.emit("♦️", "Ruby +5", Color(1.0, 0.38, 0.52))
		if sub_stage >= 5:
			sub_stage = 1
			if current_zone + 1 < ZONES.size():
				current_zone += 1
				highest_zone = maxi(highest_zone, current_zone)
				var new_z: Dictionary = ZONES[current_zone]
				add_log("🏆 พิชิตบอสสำเร็จ! ปลดล็อก %s!" % String(new_z["name"]))
				zone_changed.emit(current_zone)
		else:
			sub_stage += 1
			add_log("🏆 ผ่านด่าน! เข้าสู่ Stage %d - %d (+5♦️)" % [current_zone + 1, sub_stage])
		if not is_modal_open and randf() < 0.65:
			_offer_relics()
	else:
		if not is_boss_wave:
			wave_kills = mini(KILLS_PER_STAGE, wave_kills + 1)
			if wave_kills >= KILLS_PER_STAGE and auto_challenge_boss:
				trigger_boss_challenge()

	state_changed.emit()

func trigger_boss_challenge() -> void:
	if is_boss_wave:
		return
	is_boss_wave = true
	is_resting = false
	add_log("👑 บอสประจำด่านปรากฏตัวแล้ว!!")
	boss_wave_triggered.emit()
	state_changed.emit()

# --- Guide Quests (Top-Left Clickable Quest Tracker like Screenshot) ---
func _advance_quest(qtype: String, amt: int) -> void:
	if quest_type == qtype:
		quest_progress = mini(quest_target, quest_progress + amt)

func get_quest_title() -> String:
	if quest_type == "kill":
		return "ปราบมอนสเตอร์ (%d / %d)" % [quest_progress, quest_target]
	elif quest_type == "skill":
		return "กดใช้สกิลโจมตี (%d / %d)" % [quest_progress, quest_target]
	return "อัปเกรดสกิลหรืออุปกรณ์ (%d / %d)" % [quest_progress, quest_target]

func is_quest_complete() -> bool:
	return quest_progress >= quest_target

func claim_quest_reward() -> void:
	if not is_quest_complete():
		return
	var gold_rew: int = 80 * quest_index
	var gem_rew: int = 4 + int(quest_index / 2)
	gold += gold_rew
	gems += gem_rew
	loot_dropped.emit("🪙", "Quest +%s" % format_num(float(gold_rew)), Color(1.0, 0.88, 0.25))
	loot_dropped.emit("♦️", "Ruby +%d" % gem_rew, Color(1.0, 0.38, 0.52))
	add_log("✅ สำเร็จภารกิจ #%d! รับ +%d🪙 และ +%d♦️" % [quest_index, gold_rew, gem_rew])

	quest_index += 1
	quest_progress = 0
	var mod_q: int = quest_index % 3
	if mod_q == 1:
		quest_type = "kill"
		quest_target = 6 + quest_index * 2
	elif mod_q == 2:
		quest_type = "skill"
		quest_target = 3 + int(quest_index / 2)
	else:
		quest_type = "upgrade"
		quest_target = 1
	state_changed.emit()
	save_game()

# --- Gacha Equipment & Fashion Summon ---
func summon_gacha_x3() -> Array:
	var cost: int = 15
	if gems < cost:
		return []
	gems -= cost
	var results: Array = []
	for i in range(3):
		var min_rar: String = "rare" if i == 2 else "uncommon"
		var item: Dictionary = generate_equipment(level + 1, current_zone, min_rar)
		results.append(item)
		if inventory.size() < MAX_INVENTORY:
			inventory.push_front(item)
		else:
			gold += get_sell_value(item)
	add_log("🎴 สุ่มกาชา 3 ชิ้นสำเร็จ! ตรวจสอบในกระเป๋าได้เลย")
	state_changed.emit()
	save_game()
	return results

func buy_or_equip_wing(wing_id: String) -> void:
	if not WINGS.has(wing_id):
		return
	if wing_id in owned_wings:
		equipped_wing = wing_id
		fashion_changed.emit()
		state_changed.emit()
		save_game()
		return
	var wdef: Dictionary = WINGS[wing_id]
	var cost: int = int(wdef["cost_gems"])
	if gems < cost:
		return
	gems -= cost
	owned_wings.append(wing_id)
	equipped_wing = wing_id
	add_log("🪽 ปลดล็อกและสวมใส่ %s!" % String(wdef["name"]))
	fashion_changed.emit()
	state_changed.emit()
	save_game()

func buy_or_equip_costume(cos_id: String) -> void:
	if not COSTUMES.has(cos_id):
		return
	if cos_id in owned_costumes:
		equipped_costume = cos_id
		fashion_changed.emit()
		state_changed.emit()
		save_game()
		return
	var cdef: Dictionary = COSTUMES[cos_id]
	var cost: int = int(cdef["cost_gems"])
	if gems < cost:
		return
	gems -= cost
	owned_costumes.append(cos_id)
	equipped_costume = cos_id
	add_log("👗 ปลดล็อกชุดแฟชั่น %s!" % String(cdef["name"]))
	fashion_changed.emit()
	state_changed.emit()
	save_game()

func _offer_relics() -> void:
	var pool: Array = RELICS.duplicate()
	pool.shuffle()
	is_modal_open = true
	modal_requested.emit("relic", pool.slice(0, 3))

func generate_equipment(lv: int, z_idx: int, min_rarity: String = "") -> Dictionary:
	var tpl_idx: int = randi() % ITEM_TEMPLATES.size()
	var tpl: Dictionary = ITEM_TEMPLATES[tpl_idx]
	var order: Array = ["common", "uncommon", "rare", "epic", "legendary"]
	var r: float = randf() * 100.0
	var bonus: float = float(z_idx) * 5.0
	var rarity: String = "common"
	if r < 3.0 + bonus * 0.4:
		rarity = "legendary"
	elif r < 12.0 + bonus * 0.9:
		rarity = "epic"
	elif r < 28.0 + bonus * 1.4:
		rarity = "rare"
	elif r < 58.0 + bonus:
		rarity = "uncommon"
	if min_rarity != "" and order.find(rarity) < order.find(min_rarity):
		rarity = min_rarity

	var rmeta: Dictionary = RARITY_META[rarity]
	var mult: float = float(rmeta["mult"])
	var pscale: float = 1.0 + float(lv - 1) * 0.30 + float(z_idx) * 0.70
	return {
		"id": _next_id(),
		"name": String(tpl["name"]),
		"slot": String(tpl["slot"]),
		"style": String(tpl["style"]),
		"rarity": rarity,
		"level": 0,
		"atk": int(round(float(tpl["atk"]) * 6.5 * pscale * mult)),
		"def": int(round(float(tpl["def"]) * 4.0 * pscale * mult)),
		"hp": int(round(float(tpl["hp"]) * 26.0 * pscale * mult)),
		"crit": int(round(float(tpl["crit"]) * 4.0 * mult)),
	}

# --- Tamagotchi Care & Digimon Training ---
func feed_hero(meal: String) -> void:
	var cost: int = 0 if meal == "apple" else 40
	if gold < cost:
		return
	gold -= cost
	var st: Dictionary = compute_stats()
	var max_hp_val: int = int(st["max_hp"])
	hunger = clampf(hunger + (30.0 if meal == "apple" else 70.0), 0.0, 100.0)
	mood = clampf(mood + (10.0 if meal == "apple" else 22.0), 0.0, 100.0)
	hp = clampi(hp + int(round(float(max_hp_val) * (0.25 if meal == "apple" else 0.6))), 1, max_hp_val)
	if meal == "feast":
		aff_str += 1
	add_log("🍎 กินแอปเปิ้ลสดชื่น!" if meal == "apple" else "🍖 จัดมื้อใหญ่พลังเต็มเปี่ยม!")
	state_changed.emit()

func toggle_rest() -> void:
	is_resting = not is_resting
	add_log("⛺ พักฟื้นที่กองไฟ..." if is_resting else "⚔️ ลุยสนามรบต่อ!")
	state_changed.emit()

func cheer_hero() -> void:
	var now: float = Time.get_unix_time_from_system()
	if now - last_cheer_time < 6.0:
		return
	last_cheer_time = now
	mood = clampf(mood + 20.0, 0.0, 100.0)
	energy = clampf(energy + 10.0, 0.0, 100.0)
	add_log("💖 ให้กำลังใจ %s! ความสุขพุ่งขึ้นแล้ว" % hero_name)
	state_changed.emit()

func train_hero(kind: String) -> void:
	if energy < 12.0 or gold < 25:
		return
	gold -= 25
	energy = clampf(energy - 12.0, 0.0, 100.0)
	hunger = clampf(hunger - 5.0, 0.0, 100.0)
	mood = clampf(mood + 4.0, 0.0, 100.0)
	if kind == "str":
		aff_str += 3
		bonus_atk += 3
		bonus_hp += 12
	elif kind == "int":
		aff_int += 3
		bonus_atk += 4
	else:
		aff_agi += 3
		bonus_atk += 2
		bonus_crit += 1
	_advance_quest("upgrade", 1)
	add_log("🏋️ ฝึกฝนสาย %s สำเร็จ! พลังถาวรเพิ่มขึ้น" % kind.to_upper())
	state_changed.emit()

func can_evolve_now() -> bool:
	var cls: Dictionary = CLASSES.get(class_id, CLASSES["novice"])
	var tier: int = int(cls["tier"])
	return (tier == 0 and level >= EVOLUTION_LV_1) or (tier == 1 and level >= EVOLUTION_LV_2)

func get_recommended_evolution() -> String:
	var cls: Dictionary = CLASSES.get(class_id, CLASSES["novice"])
	var children: Array = cls["children"]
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
	var cls: Dictionary = CLASSES.get(class_id, CLASSES["novice"])
	var children: Array = cls["children"]
	if not (target_id in children):
		return
	class_id = target_id
	is_modal_open = false
	mood = 100.0
	energy = 100.0
	var st: Dictionary = compute_stats()
	hp = int(st["max_hp"])
	var new_cls: Dictionary = CLASSES[class_id]
	add_log("🌟 วิวัฒนาการอาชีพเป็น %s สำเร็จ!" % String(new_cls["name"]))
	hero_evolved.emit(class_id)
	fashion_changed.emit()
	state_changed.emit()
	save_game()

func pick_relic(relic_id: String) -> void:
	active_relics.append(relic_id)
	is_modal_open = false
	for r_var in RELICS:
		var r: Dictionary = r_var
		if String(r["id"]) == relic_id:
			add_log("✨ ได้รับพร Roguelike: %s" % String(r["name"]))
	state_changed.emit()
	save_game()

func equip_item(item_id: String) -> void:
	for i in range(inventory.size()):
		var it: Dictionary = inventory[i]
		if String(it["id"]) == item_id:
			inventory.remove_at(i)
			var slot_key: String = String(it["slot"])
			var prev: Variant = equipped.get(slot_key, null)
			if typeof(prev) == TYPE_DICTIONARY:
				inventory.push_front(prev)
			equipped[slot_key] = it
			add_log("⚔️ สวมใส่ %s แล้ว!" % String(it["name"]))
			fashion_changed.emit()
			state_changed.emit()
			save_game()
			return

func upgrade_item(item_id: String) -> void:
	for slot in ["weapon", "armor", "accessory"]:
		var eq: Variant = equipped.get(slot, null)
		if typeof(eq) == TYPE_DICTIONARY:
			var eq_dict: Dictionary = eq
			if String(eq_dict["id"]) == item_id:
				var cost: int = get_upgrade_cost(eq_dict)
				if gold < cost:
					return
				gold -= cost
				eq_dict["level"] = int(eq_dict["level"]) + 1
				_advance_quest("upgrade", 1)
				add_log("🔨 ตีบวก %s เป็น +%d!" % [String(eq_dict["name"]), int(eq_dict["level"])])
				state_changed.emit()
				save_game()
				return
	for it_var in inventory:
		var item: Dictionary = it_var
		if String(item["id"]) == item_id:
			var cost: int = get_upgrade_cost(item)
			if gold < cost:
				return
			gold -= cost
			item["level"] = int(item["level"]) + 1
			_advance_quest("upgrade", 1)
			add_log("🔨 ตีบวก %s เป็น +%d!" % [String(item["name"]), int(item["level"])])
			state_changed.emit()
			save_game()
			return

func sell_item(item_id: String) -> void:
	for i in range(inventory.size()):
		var it: Dictionary = inventory[i]
		if String(it["id"]) == item_id:
			var val: int = get_sell_value(it)
			gold += val
			inventory.remove_at(i)
			state_changed.emit()
			save_game()
			return

func sell_all_low_rarity() -> void:
	var kept: Array = []
	var gained: int = 0
	for it_var in inventory:
		var it: Dictionary = it_var
		var rar: String = String(it.get("rarity", "common"))
		if rar == "common" or rar == "uncommon":
			gained += get_sell_value(it)
		else:
			kept.append(it)
	if gained > 0:
		inventory = kept
		gold += gained
		add_log("💰 ย่อยอุปกรณ์ทั่วไป ได้รับ +%d🪙" % gained)
		state_changed.emit()
		save_game()

func select_zone(idx: int) -> void:
	if idx < 0 or idx > highest_zone or idx >= ZONES.size():
		return
	current_zone = idx
	sub_stage = 1
	wave_kills = 0
	is_boss_wave = false
	is_resting = false
	var z: Dictionary = ZONES[idx]
	add_log("🗺️ เดินทางเข้าสู่ %s" % String(z["name"]))
	zone_changed.emit(idx)
	state_changed.emit()
	save_game()

func rebirth() -> void:
	if level < 10:
		return
	gems += maxi(10, level)
	rebirth_count += 1
	class_id = "novice"
	level = 1
	exp = 0
	exp_to_next = exp_required(1)
	aff_str = 0
	aff_int = 0
	aff_agi = 0
	current_zone = 0
	sub_stage = 1
	wave_kills = 0
	is_boss_wave = false
	active_relics.clear()
	hunger = 100.0
	energy = 100.0
	mood = 100.0
	var st: Dictionary = compute_stats()
	hp = int(st["max_hp"])
	add_log("♻️ จุติใหม่รอบที่ %d! พลังรบถาวร +%d%%" % [rebirth_count, rebirth_count * 18])
	zone_changed.emit(0)
	fashion_changed.emit()
	state_changed.emit()
	save_game()

# --- Persistence & Offline Idle Rewards ---
func save_game() -> void:
	last_saved_unix = int(Time.get_unix_time_from_system())
	var data: Dictionary = {
		"hero_name": hero_name, "class_id": class_id, "level": level, "exp": exp,
		"exp_to_next": exp_to_next, "hp": hp, "gold": gold, "gems": gems,
		"rebirth_count": rebirth_count, "bonus_atk": bonus_atk, "bonus_def": bonus_def,
		"bonus_hp": bonus_hp, "bonus_crit": bonus_crit, "hunger": hunger,
		"energy": energy, "mood": mood, "aff_str": aff_str, "aff_int": aff_int,
		"aff_agi": aff_agi, "current_zone": current_zone, "highest_zone": highest_zone,
		"sub_stage": sub_stage, "monsters_defeated": monsters_defeated,
		"equipped": equipped, "inventory": inventory, "active_relics": active_relics,
		"skill_levels": skill_levels, "owned_wings": owned_wings, "equipped_wing": equipped_wing,
		"owned_costumes": owned_costumes, "equipped_costume": equipped_costume,
		"quest_index": quest_index, "quest_progress": quest_progress,
		"quest_target": quest_target, "quest_type": quest_type,
		"auto_hunt": auto_hunt, "auto_skill": auto_skill,
		"last_saved_unix": last_saved_unix
	}
	var f: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(data))

func load_game() -> bool:
	if not FileAccess.file_exists(SAVE_PATH):
		return false
	var f: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return false
	var parsed_var: Variant = JSON.parse_string(f.get_as_text())
	if typeof(parsed_var) != TYPE_DICTIONARY:
		return false
	var parsed: Dictionary = parsed_var
	hero_name = String(parsed.get("hero_name", "Atraides"))
	class_id = String(parsed.get("class_id", "novice"))
	if not CLASSES.has(class_id):
		class_id = "novice"
	level = int(parsed.get("level", 1))
	exp = int(parsed.get("exp", 0))
	exp_to_next = int(parsed.get("exp_to_next", 45))
	hp = int(parsed.get("hp", 120))
	gold = int(parsed.get("gold", 150))
	gems = int(parsed.get("gems", 30))
	rebirth_count = int(parsed.get("rebirth_count", 0))
	bonus_atk = int(parsed.get("bonus_atk", 0))
	bonus_def = int(parsed.get("bonus_def", 0))
	bonus_hp = int(parsed.get("bonus_hp", 0))
	bonus_crit = int(parsed.get("bonus_crit", 0))
	hunger = float(parsed.get("hunger", 90.0))
	energy = float(parsed.get("energy", 90.0))
	mood = float(parsed.get("mood", 90.0))
	aff_str = int(parsed.get("aff_str", 0))
	aff_int = int(parsed.get("aff_int", 0))
	aff_agi = int(parsed.get("aff_agi", 0))
	current_zone = clampi(int(parsed.get("current_zone", 0)), 0, ZONES.size() - 1)
	highest_zone = clampi(int(parsed.get("highest_zone", 0)), 0, ZONES.size() - 1)
	sub_stage = maxi(1, int(parsed.get("sub_stage", 1)))
	monsters_defeated = int(parsed.get("monsters_defeated", 0))

	var eq_var: Variant = parsed.get("equipped", null)
	if typeof(eq_var) == TYPE_DICTIONARY:
		equipped = eq_var
	var inv_var: Variant = parsed.get("inventory", null)
	if typeof(inv_var) == TYPE_ARRAY:
		inventory = inv_var
	var rel_var: Variant = parsed.get("active_relics", null)
	if typeof(rel_var) == TYPE_ARRAY:
		active_relics = rel_var
	var sk_var: Variant = parsed.get("skill_levels", null)
	if typeof(sk_var) == TYPE_DICTIONARY:
		for k in sk_var.keys():
			skill_levels[String(k)] = int(sk_var[k])
	var ow_var: Variant = parsed.get("owned_wings", null)
	if typeof(ow_var) == TYPE_ARRAY:
		owned_wings = ow_var
	equipped_wing = String(parsed.get("equipped_wing", "none"))
	var oc_var: Variant = parsed.get("owned_costumes", null)
	if typeof(oc_var) == TYPE_ARRAY:
		owned_costumes = oc_var
	equipped_costume = String(parsed.get("equipped_costume", "default"))

	quest_index = int(parsed.get("quest_index", 1))
	quest_progress = int(parsed.get("quest_progress", 0))
	quest_target = maxi(1, int(parsed.get("quest_target", 5)))
	quest_type = String(parsed.get("quest_type", "kill"))
	auto_hunt = bool(parsed.get("auto_hunt", true))
	auto_skill = bool(parsed.get("auto_skill", true))
	last_saved_unix = int(parsed.get("last_saved_unix", int(Time.get_unix_time_from_system())))
	return true

func _apply_offline_progress() -> void:
	var now_u: int = int(Time.get_unix_time_from_system())
	var elapsed: int = now_u - last_saved_unix
	if elapsed < 45:
		return
	elapsed = mini(elapsed, 12 * 3600)
	var kills: int = maxi(1, int(elapsed / 5))
	var z: Dictionary = ZONES[clampi(current_zone, 0, ZONES.size() - 1)]
	var m_list: Array = z["monsters"]
	var m_def: Dictionary = m_list[0]
	var g_gain: int = int(round(float(kills * int(m_def["gold"])) * 0.9))
	var e_gain: int = int(round(float(kills * int(m_def["exp"])) * 0.9))
	gold += g_gain
	exp += e_gain
	monsters_defeated += kills
	while exp >= exp_to_next:
		exp -= exp_to_next
		level += 1
		exp_to_next = exp_required(level)
	var st: Dictionary = compute_stats()
	hp = int(st["max_hp"])
	add_log("🌙 ฟาร์มอัตโนมัติขณะออฟไลน์ ปราบ %d ตัว (+%s🪙)!" % [kills, format_num(float(g_gain))])
	call_deferred("_emit_offline_modal", {"elapsed": elapsed, "kills": kills, "gold": g_gain, "exp": e_gain})

func _emit_offline_modal(summary: Dictionary) -> void:
	is_modal_open = true
	modal_requested.emit("offline", summary)
