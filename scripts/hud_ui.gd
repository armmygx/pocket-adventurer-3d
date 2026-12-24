extends CanvasLayer

# ==============================================================================
# Full Landscape 3D Action-Idle RPG HUD (inspired by Reference Screenshot)
# - Top-Left: Hero Portrait, Lv/Name/CP, HP/EXP, Auto/Rest/Speed pills, Guide Quest
# - Top-Center: Gold / Ruby / Relic capsules + Region/Stage Golden Progress Bar + Boss Btn
# - Top-Right: Shop (Care), Gacha Summon, Speed
# - Middle-Left: Animated Loot Toast Feed + Virtual Touch Joystick
# - Bottom-Left/Center: Dark-Wood & Gold Menu Dock (Costume, Growth, Equipment, Wing, Skill, Class, Map)
# - Bottom-Right: Circular Auto-Skill Toggle + Manual Attack + 3x2 Active Skill Grid with Cooldowns!
# - 2D Projected Stacked Multi-Hit Floating Damage Numbers!
# Strict Godot 4.8 explicit typing
# ==============================================================================

const COL_DARK_PANEL: Color = Color(0.13, 0.10, 0.08, 0.86)
const COL_DARK_CARD: Color = Color(0.18, 0.14, 0.11, 0.94)
const COL_GOLD_BORDER: Color = Color(0.76, 0.60, 0.32, 0.95)
const COL_GOLD_TEXT: Color = Color(1.0, 0.86, 0.36)
const COL_CREAM_TEXT: Color = Color(0.98, 0.95, 0.88)

var root_ctrl: Control
var dmg_layer: Control
var toast_vbox: VBoxContainer

# Top-Left Hero HUD
var lv_lbl: Label
var name_lbl: Label
var cp_lbl: Label
var hp_bar: ProgressBar
var exp_lbl: Label
var btn_auto_hunt: Button
var btn_rest_toggle: Button
var btn_speed_toggle: Button
var care_mini_lbl: Label
var quest_btn: Button

# Top-Center Stage & Currencies
var gold_lbl: Label
var gems_lbl: Label
var relics_lbl: Label
var region_lbl: Label
var stage_bar: ProgressBar
var btn_boss_chal: Button

# Virtual Joystick
var joy_base: Panel
var joy_knob: Panel
var _joy_dragging: bool = false
var _joy_touch_idx: int = -1
const JOY_RADIUS: float = 54.0

# Bottom-Right Skill Grid
var btn_auto_skill: Button
var btn_manual_atk: Button
var skill_buttons: Array = []
var skill_cd_labels: Array = []

# Pop-up Drawer Window
var drawer_panel: PanelContainer
var drawer_title_lbl: Label
var drawer_content: VBoxContainer
var current_drawer_tab: String = ""

# Modal Overlay (Relics / Evolution / Offline / Gacha Result)
var modal_overlay: ColorRect
var modal_vbox: VBoxContainer

var _world_ref: Node3D = null

func _ready() -> void:
	_world_ref = get_parent().get_node_or_null("World3D")
	if _world_ref != null and _world_ref.has_signal("floating_damage_spawned"):
		_world_ref.connect("floating_damage_spawned", _on_floating_damage_spawned)

	_build_hud()
	GameState.state_changed.connect(refresh_hud)
	GameState.loot_dropped.connect(_on_loot_dropped)
	GameState.modal_requested.connect(_open_modal)
	refresh_hud()

func _process(_delta: float) -> void:
	_update_skill_cooldown_overlays()

func _make_style(bg: Color, border: Color = COL_GOLD_BORDER, radius: int = 10, bw: int = 2) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_top = 5
	sb.content_margin_bottom = 5
	return sb

func _style_rpg_btn(btn: Button, bg: Color, border: Color = COL_GOLD_BORDER, fsize: int = 13, radius: int = 10) -> void:
	btn.add_theme_stylebox_override("normal", _make_style(bg, border, radius, 2))
	btn.add_theme_stylebox_override("hover", _make_style(bg.lightened(0.10), border.lightened(0.15), radius, 2))
	btn.add_theme_stylebox_override("pressed", _make_style(bg.darkened(0.15), border, radius, 2))
	btn.add_theme_stylebox_override("disabled", _make_style(Color(0.22, 0.20, 0.18, 0.75), Color(0.4, 0.36, 0.32), radius, 1))
	btn.add_theme_color_override("font_color", COL_CREAM_TEXT)
	btn.add_theme_color_override("font_outline_color", Color(0.08, 0.05, 0.03))
	btn.add_theme_constant_override("outline_size", 4)
	btn.add_theme_font_size_override("font_size", fsize)

func _make_bar_styles(bar: ProgressBar, fill_col: Color, bg_col: Color = Color(0.10, 0.08, 0.06, 0.9)) -> void:
	var bg_sb: StyleBoxFlat = StyleBoxFlat.new()
	bg_sb.bg_color = bg_col
	bg_sb.border_color = COL_GOLD_BORDER
	bg_sb.set_border_width_all(1)
	bg_sb.set_corner_radius_all(6)
	var fg_sb: StyleBoxFlat = StyleBoxFlat.new()
	fg_sb.bg_color = fill_col
	fg_sb.set_corner_radius_all(5)
	bar.add_theme_stylebox_override("background", bg_sb)
	bar.add_theme_stylebox_override("fill", fg_sb)
	bar.show_percentage = false

func _build_hud() -> void:
	root_ctrl = Control.new()
	root_ctrl.set_anchors_preset(Control.PRESET_FULL_RECT)
	root_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root_ctrl)

	# 2D Floating Damage Layer (behind HUD buttons, above 3D world!)
	dmg_layer = Control.new()
	dmg_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	dmg_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_ctrl.add_child(dmg_layer)

	_build_top_left_profile()
	_build_top_center_stage_and_currencies()
	_build_top_right_icons()
	_build_loot_toast_feed()
	_build_virtual_joystick()
	_build_bottom_dock()
	_build_bottom_right_skills()
	_build_popup_drawer()
	_build_modal_overlay()

func _build_top_left_profile() -> void:
	var tl_vbox: VBoxContainer = VBoxContainer.new()
	tl_vbox.position = Vector2(14.0, 12.0)
	tl_vbox.custom_minimum_size = Vector2(256.0, 0.0)
	tl_vbox.add_theme_constant_override("separation", 6)
	tl_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_ctrl.add_child(tl_vbox)

	# Portrait + Name + CP Card
	var prof_card: PanelContainer = PanelContainer.new()
	prof_card.add_theme_stylebox_override("panel", _make_style(COL_DARK_PANEL, COL_GOLD_BORDER, 14, 2))
	tl_vbox.add_child(prof_card)

	var hbox: HBoxContainer = HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 10)
	prof_card.add_child(hbox)

	# Circular Avatar Badge
	var avatar_box: PanelContainer = PanelContainer.new()
	avatar_box.custom_minimum_size = Vector2(54.0, 54.0)
	avatar_box.add_theme_stylebox_override("panel", _make_style(Color(0.28, 0.20, 0.14), COL_GOLD_TEXT, 27, 2))
	hbox.add_child(avatar_box)

	var av_v: VBoxContainer = VBoxContainer.new()
	av_v.alignment = BoxContainer.ALIGNMENT_CENTER
	avatar_box.add_child(av_v)

	var av_icon: Label = Label.new()
	av_icon.text = "⚔️"
	av_icon.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	av_icon.add_theme_font_size_override("font_size", 20)
	av_v.add_child(av_icon)

	exp_lbl = Label.new()
	exp_lbl.text = "0%"
	exp_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	exp_lbl.add_theme_font_size_override("font_size", 10)
	exp_lbl.add_theme_color_override("font_color", Color(0.45, 0.88, 1.0))
	av_v.add_child(exp_lbl)

	var info_v: VBoxContainer = VBoxContainer.new()
	info_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_v.add_theme_constant_override("separation", 2)
	hbox.add_child(info_v)

	var row1: HBoxContainer = HBoxContainer.new()
	row1.add_theme_constant_override("separation", 6)
	info_v.add_child(row1)

	lv_lbl = Label.new()
	lv_lbl.text = "Lv.1"
	lv_lbl.add_theme_color_override("font_color", Color(0.45, 0.85, 1.0))
	lv_lbl.add_theme_font_size_override("font_size", 13)
	row1.add_child(lv_lbl)

	name_lbl = Label.new()
	name_lbl.text = "Atraides"
	name_lbl.add_theme_color_override("font_color", COL_CREAM_TEXT)
	name_lbl.add_theme_font_size_override("font_size", 13)
	row1.add_child(name_lbl)

	cp_lbl = Label.new()
	cp_lbl.text = "CP 520"
	cp_lbl.add_theme_color_override("font_color", COL_GOLD_TEXT)
	cp_lbl.add_theme_font_size_override("font_size", 14)
	info_v.add_child(cp_lbl)

	hp_bar = ProgressBar.new()
	hp_bar.custom_minimum_size = Vector2(160.0, 10.0)
	_make_bar_styles(hp_bar, Color(0.24, 0.85, 0.42))
	info_v.add_child(hp_bar)

	# 3 Quick Status/Mode Toggles (just like the 3 square buff toggles under portrait in screenshot!)
	var toggle_row: HBoxContainer = HBoxContainer.new()
	toggle_row.add_theme_constant_override("separation", 5)
	tl_vbox.add_child(toggle_row)

	btn_auto_hunt = Button.new()
	btn_auto_hunt.text = "🤖 AUTO"
	_style_rpg_btn(btn_auto_hunt, Color(0.18, 0.55, 0.24), COL_GOLD_BORDER, 11, 8)
	btn_auto_hunt.pressed.connect(func() -> void:
		GameState.auto_hunt = not GameState.auto_hunt
		refresh_hud()
	)
	toggle_row.add_child(btn_auto_hunt)

	btn_rest_toggle = Button.new()
	btn_rest_toggle.text = "⛺ พัก"
	_style_rpg_btn(btn_rest_toggle, COL_DARK_PANEL, COL_GOLD_BORDER, 11, 8)
	btn_rest_toggle.pressed.connect(func() -> void:
		GameState.toggle_rest()
	)
	toggle_row.add_child(btn_rest_toggle)

	btn_speed_toggle = Button.new()
	btn_speed_toggle.text = "⚡ 1x"
	_style_rpg_btn(btn_speed_toggle, COL_DARK_PANEL, COL_GOLD_BORDER, 11, 8)
	btn_speed_toggle.pressed.connect(func() -> void:
		GameState.speed_mult = 2 if GameState.speed_mult == 1 else 1
		refresh_hud()
	)
	toggle_row.add_child(btn_speed_toggle)

	care_mini_lbl = Label.new()
	care_mini_lbl.add_theme_font_size_override("font_size", 11)
	care_mini_lbl.add_theme_color_override("font_color", COL_CREAM_TEXT)
	care_mini_lbl.add_theme_color_override("font_outline_color", Color(0.08, 0.05, 0.03))
	care_mini_lbl.add_theme_constant_override("outline_size", 3)
	tl_vbox.add_child(care_mini_lbl)

	# Clickable Guide Quest Box (matching "Guide Quest 14: Defeat Monsters (10/10)"!)
	quest_btn = Button.new()
	quest_btn.custom_minimum_size = Vector2(246.0, 50.0)
	quest_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_style_rpg_btn(quest_btn, COL_DARK_PANEL, COL_GOLD_BORDER, 12, 12)
	quest_btn.pressed.connect(func() -> void:
		if GameState.is_quest_complete():
			GameState.claim_quest_reward()
		else:
			_toggle_drawer("care")
	)
	tl_vbox.add_child(quest_btn)

func _build_top_center_stage_and_currencies() -> void:
	var tc_vbox: VBoxContainer = VBoxContainer.new()
	tc_vbox.anchor_left = 0.28
	tc_vbox.anchor_right = 0.72
	tc_vbox.offset_top = 12.0
	tc_vbox.add_theme_constant_override("separation", 6)
	tc_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_ctrl.add_child(tc_vbox)

	# Currency Row
	var cur_row: HBoxContainer = HBoxContainer.new()
	cur_row.alignment = BoxContainer.ALIGNMENT_CENTER
	cur_row.add_theme_constant_override("separation", 10)
	tc_vbox.add_child(cur_row)

	gold_lbl = _create_currency_capsule(cur_row, "🪙 150", COL_GOLD_TEXT)
	gems_lbl = _create_currency_capsule(cur_row, "♦️ 30", Color(1.0, 0.48, 0.62))
	relics_lbl = _create_currency_capsule(cur_row, "✨ พร 0", Color(0.55, 0.88, 1.0))

	# Region & Stage Golden Progress Bar Row
	var stage_row: HBoxContainer = HBoxContainer.new()
	stage_row.alignment = BoxContainer.ALIGNMENT_CENTER
	stage_row.add_theme_constant_override("separation", 10)
	tc_vbox.add_child(stage_row)

	region_lbl = Label.new()
	region_lbl.text = "Region 01\nStage 1 - 1"
	region_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	region_lbl.add_theme_color_override("font_color", COL_CREAM_TEXT)
	region_lbl.add_theme_color_override("font_outline_color", Color(0.08, 0.05, 0.03))
	region_lbl.add_theme_constant_override("outline_size", 4)
	region_lbl.add_theme_font_size_override("font_size", 12)
	stage_row.add_child(region_lbl)

	stage_bar = ProgressBar.new()
	stage_bar.custom_minimum_size = Vector2(230.0, 16.0)
	stage_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	stage_bar.max_value = float(GameState.KILLS_PER_STAGE)
	_make_bar_styles(stage_bar, Color(0.96, 0.74, 0.18))
	stage_row.add_child(stage_bar)

	btn_boss_chal = Button.new()
	btn_boss_chal.text = "👑 ท้าบอส"
	_style_rpg_btn(btn_boss_chal, Color(0.52, 0.18, 0.16), COL_GOLD_TEXT, 12, 10)
	btn_boss_chal.pressed.connect(func() -> void:
		if not GameState.is_boss_wave:
			GameState.trigger_boss_challenge()
		else:
			GameState.auto_challenge_boss = not GameState.auto_challenge_boss
			refresh_hud()
	)
	stage_row.add_child(btn_boss_chal)

func _create_currency_capsule(parent: Node, init_txt: String, col: Color) -> Label:
	var p: PanelContainer = PanelContainer.new()
	p.custom_minimum_size = Vector2(126.0, 28.0)
	p.add_theme_stylebox_override("panel", _make_style(COL_DARK_PANEL, COL_GOLD_BORDER, 14, 1))
	parent.add_child(p)

	var l: Label = Label.new()
	l.text = init_txt
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_color_override("font_color", col)
	l.add_theme_font_size_override("font_size", 13)
	p.add_child(l)
	return l

func _build_top_right_icons() -> void:
	var tr_hbox: HBoxContainer = HBoxContainer.new()
	tr_hbox.anchor_left = 1.0
	tr_hbox.anchor_right = 1.0
	tr_hbox.offset_left = -280.0
	tr_hbox.offset_right = -14.0
	tr_hbox.offset_top = 12.0
	tr_hbox.alignment = BoxContainer.ALIGNMENT_END
	tr_hbox.add_theme_constant_override("separation", 8)
	root_ctrl.add_child(tr_hbox)

	var b_food: Button = Button.new()
	b_food.text = "🍎 เสบียง"
	_style_rpg_btn(b_food, COL_DARK_PANEL, COL_GOLD_BORDER, 12, 10)
	b_food.pressed.connect(func() -> void: GameState.feed_hero("apple"))
	tr_hbox.add_child(b_food)

	var b_gacha: Button = Button.new()
	b_gacha.text = "🎴 สุ่มกาชา"
	_style_rpg_btn(b_gacha, Color(0.45, 0.16, 0.28), COL_GOLD_TEXT, 12, 10)
	b_gacha.pressed.connect(func() -> void: _toggle_drawer("summon"))
	tr_hbox.add_child(b_gacha)

	var b_evo: Button = Button.new()
	b_evo.text = "🌟 อาชีพ"
	_style_rpg_btn(b_evo, COL_DARK_PANEL, COL_GOLD_BORDER, 12, 10)
	b_evo.pressed.connect(func() -> void: _toggle_drawer("evolve"))
	tr_hbox.add_child(b_evo)

func _build_loot_toast_feed() -> void:
	toast_vbox = VBoxContainer.new()
	toast_vbox.position = Vector2(18.0, 238.0)
	toast_vbox.custom_minimum_size = Vector2(190.0, 140.0)
	toast_vbox.add_theme_constant_override("separation", 4)
	toast_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_ctrl.add_child(toast_vbox)

func _on_loot_dropped(icon: String, label_txt: String, col: Color) -> void:
	if not is_instance_valid(toast_vbox):
		return
	if toast_vbox.get_child_count() >= 4:
		toast_vbox.get_child(0).queue_free()

	var pill: PanelContainer = PanelContainer.new()
	pill.add_theme_stylebox_override("panel", _make_style(Color(0.08, 0.07, 0.06, 0.78), Color(0.5, 0.42, 0.26, 0.7), 8, 1))
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast_vbox.add_child(pill)

	var lbl: Label = Label.new()
	lbl.text = "%s  %s" % [icon, label_txt]
	lbl.add_theme_color_override("font_color", col)
	lbl.add_theme_font_size_override("font_size", 12)
	pill.add_child(lbl)

	var tw: Tween = pill.create_tween()
	tw.tween_interval(1.8)
	tw.tween_property(pill, "modulate:a", 0.0, 0.45)
	tw.tween_callback(pill.queue_free)

# --- Virtual Touch/Mouse Joystick (Bottom-Left above Menu Dock!) ---
func _build_virtual_joystick() -> void:
	var joy_zone: Control = Control.new()
	joy_zone.position = Vector2(26.0, 448.0)
	joy_zone.size = Vector2(150.0, 150.0)
	root_ctrl.add_child(joy_zone)

	joy_base = Panel.new()
	joy_base.position = Vector2(21.0, 21.0)
	joy_base.size = Vector2(108.0, 108.0)
	joy_base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	joy_base.add_theme_stylebox_override("panel", _make_style(Color(0.10, 0.09, 0.08, 0.48), Color(0.85, 0.72, 0.42, 0.65), 54, 2))
	joy_zone.add_child(joy_base)

	joy_knob = Panel.new()
	joy_knob.size = Vector2(44.0, 44.0)
	joy_knob.position = Vector2(32.0, 32.0)
	joy_knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	joy_knob.add_theme_stylebox_override("panel", _make_style(Color(0.95, 0.78, 0.28, 0.85), Color(1.0, 0.95, 0.75), 22, 2))
	joy_base.add_child(joy_knob)

	var hint_lbl: Label = Label.new()
	hint_lbl.text = "บังคับเดิน / WASD"
	hint_lbl.position = Vector2(18.0, 132.0)
	hint_lbl.add_theme_font_size_override("font_size", 11)
	hint_lbl.add_theme_color_override("font_color", Color(0.95, 0.92, 0.82, 0.85))
	hint_lbl.add_theme_color_override("font_outline_color", Color(0.08, 0.05, 0.03))
	hint_lbl.add_theme_constant_override("outline_size", 3)
	joy_zone.add_child(hint_lbl)

	joy_zone.gui_input.connect(_on_joystick_gui_input)

func _on_joystick_gui_input(event: InputEvent) -> void:
	var base_center: Vector2 = joy_base.position + joy_base.size * 0.5
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_joy_dragging = true
				_update_joy_from_local(mb.position, base_center)
			else:
				_reset_joystick()
	elif event is InputEventMouseMotion and _joy_dragging:
		var mm: InputEventMouseMotion = event
		_update_joy_from_local(mm.position, base_center)
	elif event is InputEventScreenTouch:
		var st_ev: InputEventScreenTouch = event
		if st_ev.pressed and _joy_touch_idx == -1:
			_joy_touch_idx = st_ev.index
			_update_joy_from_local(st_ev.position, base_center)
		elif not st_ev.pressed and st_ev.index == _joy_touch_idx:
			_reset_joystick()
	elif event is InputEventScreenDrag:
		var sd: InputEventScreenDrag = event
		if sd.index == _joy_touch_idx:
			_update_joy_from_local(sd.position, base_center)

func _update_joy_from_local(local_pos: Vector2, center: Vector2) -> void:
	var delta_v: Vector2 = local_pos - center
	var clamped: Vector2 = delta_v.limit_length(JOY_RADIUS)
	joy_knob.position = (joy_base.size * 0.5 - joy_knob.size * 0.5) + clamped
	GameState.manual_move_vector = clamped / JOY_RADIUS

func _reset_joystick() -> void:
	_joy_dragging = false
	_joy_touch_idx = -1
	joy_knob.position = joy_base.size * 0.5 - joy_knob.size * 0.5
	GameState.manual_move_vector = Vector2.ZERO

# --- Bottom Dark-Wood & Gold RPG Menu Dock (matching Costume | Growth | Equipment | Wing | Skill | Map!) ---
func _build_bottom_dock() -> void:
	var dock_panel: PanelContainer = PanelContainer.new()
	dock_panel.anchor_top = 1.0
	dock_panel.anchor_bottom = 1.0
	dock_panel.offset_left = 14.0
	dock_panel.offset_right = 720.0
	dock_panel.offset_top = -74.0
	dock_panel.offset_bottom = -10.0
	dock_panel.add_theme_stylebox_override("panel", _make_style(COL_DARK_PANEL, COL_GOLD_BORDER, 16, 2))
	root_ctrl.add_child(dock_panel)

	var hbox: HBoxContainer = HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 6)
	dock_panel.add_child(hbox)

	var tabs: Array = [
		{"id": "costume", "label": "👗 Costume\nชุด/ปีก"},
		{"id": "care", "label": "💛 Growth\nเลี้ยงดู/ฝึก"},
		{"id": "bag", "label": "⚔️ Equip\nอุปกรณ์"},
		{"id": "skills", "label": "🔥 Skill\nอัปสกิล"},
		{"id": "evolve", "label": "🌟 Class\nวิวัฒนาการ"},
		{"id": "map", "label": "🗺️ World\nแผนที่"},
	]
	for t_var in tabs:
		var t: Dictionary = t_var
		var b: Button = Button.new()
		b.text = String(t["label"])
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_style_rpg_btn(b, Color(0.22, 0.17, 0.13), COL_GOLD_BORDER, 12, 10)
		var tid: String = String(t["id"])
		b.pressed.connect(func() -> void: _toggle_drawer(tid))
		hbox.add_child(b)

# --- Bottom-Right Auto Toggle + Manual Slash + 3x2 Active Skill Grid (matching Screenshot!) ---
func _build_bottom_right_skills() -> void:
	var br_vbox: VBoxContainer = VBoxContainer.new()
	br_vbox.anchor_left = 1.0
	br_vbox.anchor_right = 1.0
	br_vbox.anchor_top = 1.0
	br_vbox.anchor_bottom = 1.0
	br_vbox.offset_left = -268.0
	br_vbox.offset_right = -16.0
	br_vbox.offset_top = -228.0
	br_vbox.offset_bottom = -12.0
	br_vbox.add_theme_constant_override("separation", 6)
	br_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_ctrl.add_child(br_vbox)

	# Control Row above Skill Grid: Manual Attack + Circular Auto Skill Toggle
	var top_ctrl_row: HBoxContainer = HBoxContainer.new()
	top_ctrl_row.alignment = BoxContainer.ALIGNMENT_END
	top_ctrl_row.add_theme_constant_override("separation", 8)
	br_vbox.add_child(top_ctrl_row)

	btn_manual_atk = Button.new()
	btn_manual_atk.text = "⚔️ โจมตี (Space)"
	btn_manual_atk.custom_minimum_size = Vector2(138.0, 42.0)
	_style_rpg_btn(btn_manual_atk, Color(0.62, 0.22, 0.14), COL_GOLD_TEXT, 13, 21)
	btn_manual_atk.pressed.connect(func() -> void:
		GameState.manual_attack_requested.emit()
	)
	top_ctrl_row.add_child(btn_manual_atk)

	btn_auto_skill = Button.new()
	btn_auto_skill.text = "🔄 Auto"
	btn_auto_skill.custom_minimum_size = Vector2(88.0, 42.0)
	_style_rpg_btn(btn_auto_skill, Color(0.20, 0.56, 0.24), COL_GOLD_TEXT, 13, 21)
	btn_auto_skill.pressed.connect(func() -> void:
		GameState.auto_skill = not GameState.auto_skill
		refresh_hud()
	)
	top_ctrl_row.add_child(btn_auto_skill)

	# 3x2 Skill Slot Grid (6 Active Skills!)
	var grid: GridContainer = GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	br_vbox.add_child(grid)

	skill_buttons.clear()
	skill_cd_labels.clear()

	for i in range(GameState.SKILLS.size()):
		var sk: Dictionary = GameState.SKILLS[i]
		var slot_btn: Button = Button.new()
		slot_btn.custom_minimum_size = Vector2(76.0, 76.0)
		var scol: Color = sk["color"]
		_style_rpg_btn(slot_btn, scol.darkened(0.55), scol, 13, 12)
		var s_idx: int = i
		slot_btn.pressed.connect(func() -> void:
			GameState.request_cast_skill(s_idx)
		)
		grid.add_child(slot_btn)
		skill_buttons.append(slot_btn)

		# Big bold cooldown overlay number (like "12" and "13" in screenshot!)
		var cd_lbl: Label = Label.new()
		cd_lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
		cd_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cd_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		cd_lbl.add_theme_color_override("font_color", Color.WHITE)
		cd_lbl.add_theme_color_override("font_outline_color", Color(0.05, 0.04, 0.04))
		cd_lbl.add_theme_constant_override("outline_size", 6)
		cd_lbl.add_theme_font_size_override("font_size", 22)
		cd_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot_btn.add_child(cd_lbl)
		skill_cd_labels.append(cd_lbl)

func _update_skill_cooldown_overlays() -> void:
	for i in range(skill_buttons.size()):
		var sk: Dictionary = GameState.SKILLS[i]
		var sid: String = String(sk["id"])
		var btn: Button = skill_buttons[i]
		var cd_lbl: Label = skill_cd_labels[i]
		var req_lv: int = int(sk["unlock_lv"])

		if GameState.level < req_lv:
			btn.disabled = true
			btn.text = "🔒\nLv.%d" % req_lv
			cd_lbl.text = ""
		else:
			var rem: float = float(GameState.skill_cooldowns.get(sid, 0.0))
			if rem > 0.05:
				btn.disabled = true
				btn.text = ""
				cd_lbl.text = "%d" % maxi(1, int(ceil(rem)))
			else:
				btn.disabled = false
				btn.text = "%s\n[%d]" % [String(sk["icon"]), i + 1]
				cd_lbl.text = ""

# --- 2D Projected Stacked Multi-Hit Floating Damage Numbers (matching Screenshot!) ---
func _on_floating_damage_spawned(world_pos: Vector3, dmg_lines: Array, is_crit: bool, is_heal: bool) -> void:
	if _world_ref == null:
		return
	var cam: Camera3D = get_viewport().get_camera_3d()
	if cam == null or cam.is_position_behind(world_pos):
		return

	var screen_pt: Vector2 = cam.unproject_position(world_pos)
	var stack_v: VBoxContainer = VBoxContainer.new()
	stack_v.position = screen_pt - Vector2(60.0, float(dmg_lines.size()) * 22.0)
	stack_v.custom_minimum_size = Vector2(120.0, 0.0)
	stack_v.add_theme_constant_override("separation", -4)
	stack_v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dmg_layer.add_child(stack_v)

	for idx in range(dmg_lines.size()):
		var lbl: Label = Label.new()
		lbl.text = String(dmg_lines[idx])
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var fsize: int = 26 if is_crit else 21
		lbl.add_theme_font_size_override("font_size", fsize)
		var col: Color = Color(0.35, 1.0, 0.52) if is_heal else (Color(1.0, 0.90, 0.25) if is_crit else Color(0.98, 0.98, 1.0))
		col.a = clampf(1.0 - float(idx) * 0.14, 0.45, 1.0)
		lbl.add_theme_color_override("font_color", col)
		lbl.add_theme_color_override("font_outline_color", Color(0.10, 0.07, 0.05))
		lbl.add_theme_constant_override("outline_size", 7)
		stack_v.add_child(lbl)

	var tw: Tween = stack_v.create_tween()
	tw.set_parallel(true)
	tw.tween_property(stack_v, "position:y", stack_v.position.y - 54.0, 0.68).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(stack_v, "modulate:a", 0.0, 0.68)
	tw.chain().tween_callback(stack_v.queue_free)

# --- Centered Pop-Up RPG Drawer Window (Non-Blocking!) ---
func _build_popup_drawer() -> void:
	drawer_panel = PanelContainer.new()
	drawer_panel.anchor_left = 0.16
	drawer_panel.anchor_right = 0.76
	drawer_panel.anchor_top = 0.14
	drawer_panel.anchor_bottom = 0.86
	drawer_panel.visible = false
	drawer_panel.add_theme_stylebox_override("panel", _make_style(COL_DARK_CARD, COL_GOLD_BORDER, 18, 3))
	root_ctrl.add_child(drawer_panel)

	var outer_v: VBoxContainer = VBoxContainer.new()
	outer_v.add_theme_constant_override("separation", 8)
	drawer_panel.add_child(outer_v)

	var header: HBoxContainer = HBoxContainer.new()
	outer_v.add_child(header)

	drawer_title_lbl = Label.new()
	drawer_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	drawer_title_lbl.add_theme_color_override("font_color", COL_GOLD_TEXT)
	drawer_title_lbl.add_theme_font_size_override("font_size", 17)
	header.add_child(drawer_title_lbl)

	var close_btn: Button = Button.new()
	close_btn.text = "✖ ปิด"
	_style_rpg_btn(close_btn, Color(0.48, 0.16, 0.16), COL_GOLD_BORDER, 13, 8)
	close_btn.pressed.connect(func() -> void:
		current_drawer_tab = ""
		drawer_panel.visible = false
	)
	header.add_child(close_btn)

	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	outer_v.add_child(scroll)

	drawer_content = VBoxContainer.new()
	drawer_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	drawer_content.add_theme_constant_override("separation", 8)
	scroll.add_child(drawer_content)

func _toggle_drawer(tab_id: String) -> void:
	if drawer_panel.visible and current_drawer_tab == tab_id:
		current_drawer_tab = ""
		drawer_panel.visible = false
		return
	current_drawer_tab = tab_id
	drawer_panel.visible = true
	_render_drawer_content()

func refresh_hud() -> void:
	if not is_instance_valid(lv_lbl):
		return
	var st: Dictionary = GameState.compute_stats()
	var cls: Dictionary = GameState.CLASSES.get(GameState.class_id, GameState.CLASSES["novice"])
	var z: Dictionary = GameState.ZONES[clampi(GameState.current_zone, 0, GameState.ZONES.size() - 1)]

	lv_lbl.text = "Lv.%d" % GameState.level
	name_lbl.text = "%s (%s)" % [GameState.hero_name, String(cls["name"])]
	cp_lbl.text = "⚔️ พลังรบ %s" % GameState.format_num(float(st["cp"]))

	hp_bar.max_value = float(st["max_hp"])
	hp_bar.value = float(GameState.hp)
	var exp_pct: int = clampi(int(round(float(GameState.exp) * 100.0 / maxf(1.0, float(GameState.exp_to_next)))), 0, 99)
	exp_lbl.text = "%d%%" % exp_pct

	btn_auto_hunt.text = "🤖 AUTO: ON" if GameState.auto_hunt else "🕹️ MANUAL"
	_style_rpg_btn(btn_auto_hunt, Color(0.18, 0.56, 0.24) if GameState.auto_hunt else Color(0.55, 0.35, 0.14), COL_GOLD_BORDER, 11, 8)

	btn_rest_toggle.text = "⚔️ ลุยต่อ" if GameState.is_resting else "⛺ พัก"
	btn_speed_toggle.text = "⚡ %dx" % GameState.speed_mult

	care_mini_lbl.text = "🍎 %d%%  ⚡ %d%%  💖 %d%%" % [int(GameState.hunger), int(GameState.energy), int(GameState.mood)]

	if GameState.is_quest_complete():
		quest_btn.text = "✅ ภารกิจ #%d สำเร็จ! (แตะรับรางวัล)\n%s" % [GameState.quest_index, GameState.get_quest_title()]
		_style_rpg_btn(quest_btn, Color(0.52, 0.38, 0.08), COL_GOLD_TEXT, 12, 12)
	else:
		quest_btn.text = "📜 Guide Quest #%d\n%s" % [GameState.quest_index, GameState.get_quest_title()]
		_style_rpg_btn(quest_btn, COL_DARK_PANEL, COL_GOLD_BORDER, 12, 12)

	gold_lbl.text = "🪙 %s" % GameState.format_num(float(GameState.gold))
	gems_lbl.text = "♦️ %s" % GameState.format_num(float(GameState.gems))
	relics_lbl.text = "✨ พร %d" % GameState.active_relics.size()

	region_lbl.text = "%s\nStage %d - %d" % [String(z["region_code"]), GameState.current_zone + 1, GameState.sub_stage]
	stage_bar.value = float(GameState.KILLS_PER_STAGE) if GameState.is_boss_wave else float(GameState.wave_kills)
	btn_boss_chal.text = "👑 กำลังสู้บอส!" if GameState.is_boss_wave else "👑 ท้าบอส"

	btn_auto_skill.text = "🔄 Auto" if GameState.auto_skill else "✋ กดเอง"
	_style_rpg_btn(btn_auto_skill, Color(0.20, 0.56, 0.24) if GameState.auto_skill else Color(0.28, 0.25, 0.22), COL_GOLD_TEXT, 13, 21)

	if drawer_panel.visible and current_drawer_tab != "":
		_render_drawer_content()

func _add_drawer_note(txt: String, col: Color = COL_CREAM_TEXT) -> void:
	var l: Label = Label.new()
	l.text = txt
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_color_override("font_color", col)
	l.add_theme_font_size_override("font_size", 13)
	drawer_content.add_child(l)

func _render_drawer_content() -> void:
	for c in drawer_content.get_children():
		c.queue_free()

	var st: Dictionary = GameState.compute_stats()

	if current_drawer_tab == "care":
		drawer_title_lbl.text = "💛 Growth — เลี้ยงดูนักผจญภัย & ฝึกฝนค่าพลัง"
		_add_drawer_note("อิ่ม %d%% · พลังงาน %d%% · ความสุข %d%%  (ฟิตเกิน 65%% รับโบนัส ATK +22%%!)" % [
			int(GameState.hunger), int(GameState.energy), int(GameState.mood)
		])
		var g: GridContainer = GridContainer.new()
		g.columns = 2
		g.add_theme_constant_override("h_separation", 8)
		g.add_theme_constant_override("v_separation", 8)
		drawer_content.add_child(g)

		for act_var in [
			{"t": "🍎 ให้แอปเปิ้ล (ฟรี · ฟื้น HP 25%)", "fn": func() -> void: GameState.feed_hero("apple"), "dis": false},
			{"t": "🍖 จัดมื้อใหญ่ (40🪙 · ฟื้น HP 60%)", "fn": func() -> void: GameState.feed_hero("feast"), "dis": GameState.gold < 40},
			{"t": "🤗 ลูบหัวชมเชย (ฟรี · ความสุข +20)", "fn": func() -> void: GameState.cheer_hero(), "dis": false},
			{"t": "⛺ พักแคมป์ไฟ / ออกลุย", "fn": func() -> void: GameState.toggle_rest(), "dis": false},
		]:
			var act: Dictionary = act_var
			var b: Button = Button.new()
			b.text = String(act["t"])
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.disabled = bool(act["dis"])
			_style_rpg_btn(b, Color(0.22, 0.45, 0.24))
			var cb: Callable = act["fn"]
			b.pressed.connect(cb)
			g.add_child(b)

		_add_drawer_note("🏋️ ฝึกฝนพัฒนาสายอาชีพ (ใช้ 12⚡ + 25🪙 · เพิ่มสเตตัสถาวร!)", COL_GOLD_TEXT)
		var tr_row: HBoxContainer = HBoxContainer.new()
		tr_row.add_theme_constant_override("separation", 8)
		drawer_content.add_child(tr_row)
		for tr_var in [
			{"k": "str", "t": "⚔️ ฝึกดาบ STR (%d)\n+3 ATK, +12 HP" % GameState.aff_str},
			{"k": "int", "t": "🔮 ฝึกเวท INT (%d)\n+4 ATK" % GameState.aff_int},
			{"k": "agi", "t": "🏹 ฝึกความไว AGI (%d)\n+2 ATK, +1%% คริ" % GameState.aff_agi},
		]:
			var tr: Dictionary = tr_var
			var tb: Button = Button.new()
			tb.text = String(tr["t"])
			tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			tb.disabled = GameState.energy < 12.0 or GameState.gold < 25
			_style_rpg_btn(tb, Color(0.25, 0.28, 0.48))
			var kind: String = String(tr["k"])
			tb.pressed.connect(func() -> void: GameState.train_hero(kind))
			tr_row.add_child(tb)

	elif current_drawer_tab == "bag":
		drawer_title_lbl.text = "⚔️ Equipment — อาวุธยักษ์ & อุปกรณ์สวมใส่"
		for slot in ["weapon", "armor", "accessory"]:
			var eq_v: Variant = GameState.equipped.get(slot, null)
			var row: HBoxContainer = HBoxContainer.new()
			drawer_content.add_child(row)
			var l: Label = Label.new()
			l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			if typeof(eq_v) != TYPE_DICTIONARY:
				l.text = "[%s] ยังไม่ได้สวมใส่" % slot.to_upper()
				l.add_theme_color_override("font_color", Color(0.65, 0.62, 0.58))
				row.add_child(l)
			else:
				var eq: Dictionary = eq_v
				var eff: Dictionary = GameState.get_item_stats(eq)
				var rmeta: Dictionary = GameState.RARITY_META[String(eq["rarity"])]
				l.text = "[%s] %s +%d  (ATK+%d DEF+%d HP+%d)" % [
					String(rmeta["label"]), String(eq["name"]), int(eq["level"]),
					int(eff["atk"]), int(eff["def"]), int(eff["hp"])
				]
				l.add_theme_color_override("font_color", rmeta["color"])
				row.add_child(l)

				var cost: int = GameState.get_upgrade_cost(eq)
				var ub: Button = Button.new()
				ub.text = "🔨 ตีบวก (%d🪙)" % cost
				ub.disabled = GameState.gold < cost
				_style_rpg_btn(ub, Color(0.20, 0.52, 0.22))
				var eq_id: String = String(eq["id"])
				ub.pressed.connect(func() -> void: GameState.upgrade_item(eq_id))
				row.add_child(ub)

		var head_row: HBoxContainer = HBoxContainer.new()
		drawer_content.add_child(head_row)
		var bag_lbl: Label = Label.new()
		bag_lbl.text = "🎒 กระเป๋าอุปกรณ์ (%d / %d)" % [GameState.inventory.size(), GameState.MAX_INVENTORY]
		bag_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bag_lbl.add_theme_color_override("font_color", COL_GOLD_TEXT)
		head_row.add_child(bag_lbl)

		var bulk_btn: Button = Button.new()
		bulk_btn.text = "💰 ย่อยของทั่วไป"
		_style_rpg_btn(bulk_btn, Color(0.48, 0.32, 0.12))
		bulk_btn.pressed.connect(func() -> void: GameState.sell_all_low_rarity())
		head_row.add_child(bulk_btn)

		for it_var in GameState.inventory:
			var it: Dictionary = it_var
			var row: HBoxContainer = HBoxContainer.new()
			row.add_theme_constant_override("separation", 6)
			drawer_content.add_child(row)
			var eff: Dictionary = GameState.get_item_stats(it)
			var rmeta: Dictionary = GameState.RARITY_META[String(it["rarity"])]
			var il: Label = Label.new()
			il.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			il.text = "[%s] %s +%d (ATK+%d DEF+%d HP+%d)" % [
				String(rmeta["label"]), String(it["name"]), int(it["level"]),
				int(eff["atk"]), int(eff["def"]), int(eff["hp"])
			]
			il.add_theme_color_override("font_color", rmeta["color"])
			row.add_child(il)

			var iid: String = String(it["id"])
			var eb: Button = Button.new()
			eb.text = "สวมใส่"
			_style_rpg_btn(eb, Color(0.18, 0.52, 0.24))
			eb.pressed.connect(func() -> void: GameState.equip_item(iid))
			row.add_child(eb)

			var sb_btn: Button = Button.new()
			sb_btn.text = "ขาย +%d" % GameState.get_sell_value(it)
			_style_rpg_btn(sb_btn, Color(0.52, 0.18, 0.18))
			sb_btn.pressed.connect(func() -> void: GameState.sell_item(iid))
			row.add_child(sb_btn)

	elif current_drawer_tab == "costume":
		drawer_title_lbl.text = "👗 Costume & Wing — ชุดแฟชั่นและปีก 3D"
		_add_drawer_note("🪽 ปีก 3D (สวมใส่แล้วแสดงบนหลังตัวละครจริง + บัฟพลังรบ!)", COL_GOLD_TEXT)
		for wid in GameState.WINGS.keys():
			var w: Dictionary = GameState.WINGS[wid]
			var owned: bool = wid in GameState.owned_wings
			var active: bool = GameState.equipped_wing == wid
			var b: Button = Button.new()
			var status: String = "✅ กำลังสวมใส่" if active else ("สวมใส่" if owned else "ปลดล็อก %d♦️" % int(w["cost_gems"]))
			b.text = "🪽 %s  (ATK +%d%%, HP +%d%%)  —  [%s]" % [String(w["name"]), int(w["atk_pct"]), int(w["hp_pct"]), status]
			b.disabled = (not owned) and (GameState.gems < int(w["cost_gems"]))
			_style_rpg_btn(b, Color(0.22, 0.45, 0.26) if active else Color(0.24, 0.20, 0.32))
			var w_key: String = String(wid)
			b.pressed.connect(func() -> void: GameState.buy_or_equip_wing(w_key))
			drawer_content.add_child(b)

		_add_drawer_note("👗 ชุดแฟชั่นผู้กล้า (เปลี่ยนสีชุดตัวละคร 3D ทันที!)", COL_GOLD_TEXT)
		for cid in GameState.COSTUMES.keys():
			var c: Dictionary = GameState.COSTUMES[cid]
			var owned_c: bool = cid in GameState.owned_costumes
			var active_c: bool = GameState.equipped_costume == cid
			var cb_btn: Button = Button.new()
			var st_txt: String = "✅ กำลังสวมใส่" if active_c else ("สวมใส่" if owned_c else "ปลดล็อก %d♦️" % int(c["cost_gems"]))
			cb_btn.text = "👗 %s  (ATK +%d%%)  —  [%s]" % [String(c["name"]), int(c["atk_pct"]), st_txt]
			cb_btn.disabled = (not owned_c) and (GameState.gems < int(c["cost_gems"]))
			_style_rpg_btn(cb_btn, Color(0.22, 0.45, 0.26) if active_c else Color(0.28, 0.20, 0.22))
			var c_key: String = String(cid)
			cb_btn.pressed.connect(func() -> void: GameState.buy_or_equip_costume(c_key))
			drawer_content.add_child(cb_btn)

	elif current_drawer_tab == "skills":
		drawer_title_lbl.text = "🔥 Active Skills — อัปเกรดสกิลทั้ง 6 ช่อง"
		for sk_var in GameState.SKILLS:
			var sk: Dictionary = sk_var
			var sid: String = String(sk["id"])
			var slv: int = int(GameState.skill_levels.get(sid, 1))
			var unlocked: bool = GameState.level >= int(sk["unlock_lv"])
			var cost: int = GameState.get_skill_upgrade_cost(sid)
			var mult_pct: int = int(round(GameState.get_skill_damage_mult(sk) * 100.0))

			var row: HBoxContainer = HBoxContainer.new()
			drawer_content.add_child(row)
			var l: Label = Label.new()
			l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			l.text = "%s %s (Lv.%d) — %d ฮิต x %d%% ATK\n%s" % [
				String(sk["icon"]), String(sk["name"]), slv, int(sk["hits"]), mult_pct, String(sk["desc"])
			]
			l.add_theme_color_override("font_color", COL_CREAM_TEXT if unlocked else Color(0.55, 0.52, 0.50))
			l.add_theme_font_size_override("font_size", 12)
			row.add_child(l)

			var ub: Button = Button.new()
			ub.text = ("🔒 Lv.%d" % int(sk["unlock_lv"])) if not unlocked else ("อัปเกรด %d🪙" % cost)
			ub.disabled = (not unlocked) or (GameState.gold < cost)
			_style_rpg_btn(ub, Color(0.55, 0.30, 0.12))
			ub.pressed.connect(func() -> void: GameState.upgrade_skill(sid))
			row.add_child(ub)

	elif current_drawer_tab == "evolve":
		var cls: Dictionary = GameState.CLASSES.get(GameState.class_id, GameState.CLASSES["novice"])
		drawer_title_lbl.text = "🌟 Class Evolution — สายวิวัฒนาการอาชีพ"
		_add_drawer_note("อาชีพปัจจุบัน: %s (Lv.%d · จุติ x%d)\n%s\nHP %d · ATK %d · DEF %d · CRIT %d%%" % [
			String(cls["name"]), GameState.level, GameState.rebirth_count,
			String(cls["passive"]), int(st["max_hp"]), int(st["atk"]), int(st["def"]), int(st["crit"])
		])
		var children: Array = cls["children"]
		var rec: String = GameState.get_recommended_evolution()
		if not children.is_empty():
			var req_lv: int = GameState.EVOLUTION_LV_1 if int(cls["tier"]) == 0 else GameState.EVOLUTION_LV_2
			_add_drawer_note("เลือกวิวัฒนาการขั้นถัดไป (ปลดล็อกที่ Lv.%d):" % req_lv, COL_GOLD_TEXT)
			for cid_var in children:
				var cid: String = String(cid_var)
				var cdef: Dictionary = GameState.CLASSES[cid]
				var eb: Button = Button.new()
				var rec_tag: String = " ⭐แนะนำตามค่าฝึก!" if cid == rec else ""
				eb.text = "%s%s — %s" % [String(cdef["name"]), rec_tag, String(cdef["passive"])]
				eb.disabled = not GameState.can_evolve_now()
				_style_rpg_btn(eb, Color(0.56, 0.36, 0.12) if cid == rec else Color(0.32, 0.22, 0.48))
				eb.pressed.connect(func() -> void: GameState.evolve_to(cid))
				drawer_content.add_child(eb)

		var rb: Button = Button.new()
		rb.text = "♻️ จุติใหม่ (ปลดล็อก Lv.10+ · รับ Ruby + พลังรบถาวร +%d%%)" % ((GameState.rebirth_count + 1) * 18)
		rb.disabled = GameState.level < 10
		_style_rpg_btn(rb, Color(0.42, 0.18, 0.56))
		rb.pressed.connect(func() -> void: GameState.rebirth())
		drawer_content.add_child(rb)

	elif current_drawer_tab == "map":
		drawer_title_lbl.text = "🗺️ World Regions — เลือกสนามรบ 3D"
		for i in range(GameState.ZONES.size()):
			var z: Dictionary = GameState.ZONES[i]
			var unlocked_z: bool = i <= GameState.highest_zone
			var b: Button = Button.new()
			var pfx: String = "✅ " if i == GameState.current_zone else ("🌲 " if unlocked_z else "🔒 ")
			b.text = "%s%s: %s (แนะนำ Lv.%d+ · บอส: %s)" % [
				pfx, String(z["region_code"]), String(z["name"]), int(z["rec_lv"]), String(z["boss"]["name"])
			]
			b.disabled = not unlocked_z
			_style_rpg_btn(b, Color(0.20, 0.48, 0.24) if i == GameState.current_zone else Color(0.22, 0.26, 0.36))
			var z_i: int = i
			b.pressed.connect(func() -> void:
				GameState.select_zone(z_i)
				drawer_panel.visible = false
			)
			drawer_content.add_child(b)

	elif current_drawer_tab == "summon":
		drawer_title_lbl.text = "🎴 Equipment Summon — กาชาสุ่มศาสตราวุธยักษ์"
		_add_drawer_note("ใช้ 15♦️ Ruby เพื่อสุ่มอุปกรณ์ 3 ชิ้นรวด (การันตีระดับ หายาก ขึ้นไปอย่างน้อย 1 ชิ้น!)")
		var sb_gacha: Button = Button.new()
		sb_gacha.text = "🎴 สุ่มอุปกรณ์ x3  (ใช้ 15 ♦️)"
		sb_gacha.disabled = GameState.gems < 15
		_style_rpg_btn(sb_gacha, Color(0.58, 0.18, 0.32), COL_GOLD_TEXT, 15, 12)
		sb_gacha.pressed.connect(func() -> void:
			var pulled: Array = GameState.summon_gacha_x3()
			if not pulled.is_empty():
				_open_modal("gacha", pulled)
		)
		drawer_content.add_child(sb_gacha)

# --- Modal Overlay (Roguelike Relics / Offline Rewards / Gacha Results) ---
func _build_modal_overlay() -> void:
	modal_overlay = ColorRect.new()
	modal_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	modal_overlay.color = Color(0.05, 0.04, 0.03, 0.72)
	modal_overlay.visible = false
	root_ctrl.add_child(modal_overlay)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	modal_overlay.add_child(center)

	var card: PanelContainer = PanelContainer.new()
	card.custom_minimum_size = Vector2(460.0, 0.0)
	card.add_theme_stylebox_override("panel", _make_style(COL_DARK_CARD, COL_GOLD_TEXT, 18, 3))
	center.add_child(card)

	modal_vbox = VBoxContainer.new()
	modal_vbox.add_theme_constant_override("separation", 10)
	card.add_child(modal_vbox)

func _open_modal(mtype: String, payload: Variant) -> void:
	for c in modal_vbox.get_children():
		c.queue_free()
	modal_overlay.visible = true

	var title: Label = Label.new()
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_color", COL_GOLD_TEXT)
	title.add_theme_font_size_override("font_size", 18)
	modal_vbox.add_child(title)

	if mtype == "relic" and typeof(payload) == TYPE_ARRAY:
		title.text = "✨ เลือกพร Roguelike ประจำรอบนี้ 1 อย่าง!"
		var r_arr: Array = payload
		for r_var in r_arr:
			var r: Dictionary = r_var
			var b: Button = Button.new()
			b.text = "%s — %s" % [String(r["name"]), String(r["desc"])]
			_style_rpg_btn(b, Color(0.20, 0.45, 0.26), COL_GOLD_TEXT, 14, 12)
			var rid: String = String(r["id"])
			b.pressed.connect(func() -> void:
				modal_overlay.visible = false
				GameState.pick_relic(rid)
			)
			modal_vbox.add_child(b)

	elif mtype == "gacha" and typeof(payload) == TYPE_ARRAY:
		title.text = "🎴 ผลการสุ่มศาสตราวุธ x3!"
		var items: Array = payload
		for it_var in items:
			var it: Dictionary = it_var
			var rmeta: Dictionary = GameState.RARITY_META[String(it["rarity"])]
			var il: Label = Label.new()
			il.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			il.text = "★ [%s] %s (ATK+%d DEF+%d HP+%d)" % [
				String(rmeta["label"]), String(it["name"]),
				int(it["atk"]), int(it["def"]), int(it["hp"])
			]
			il.add_theme_color_override("font_color", rmeta["color"])
			il.add_theme_font_size_override("font_size", 15)
			modal_vbox.add_child(il)
		var ok_g: Button = Button.new()
		ok_g.text = "ยอดเยี่ยม!"
		_style_rpg_btn(ok_g, Color(0.22, 0.52, 0.24), COL_GOLD_TEXT, 14, 12)
		ok_g.pressed.connect(func() -> void:
			modal_overlay.visible = false
			GameState.is_modal_open = false
		)
		modal_vbox.add_child(ok_g)

	elif mtype == "offline" and typeof(payload) == TYPE_DICTIONARY:
		var sum_d: Dictionary = payload
		title.text = "🌙 รางวัลปล่อยฟาร์มอัตโนมัติ (Idle Offline)"
		var info: Label = Label.new()
		info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		info.text = "นักผจญภัยปราบมอนสเตอร์ไป %d ตัว!\nได้รับ +%s 🪙 และ +%s EXP" % [
			int(sum_d["kills"]),
			GameState.format_num(float(sum_d["gold"])),
			GameState.format_num(float(sum_d["exp"]))
		]
		info.add_theme_color_override("font_color", COL_CREAM_TEXT)
		modal_vbox.add_child(info)

		var ok_b: Button = Button.new()
		ok_b.text = "รับรางวัลทั้งหมด!"
		_style_rpg_btn(ok_b, Color(0.22, 0.55, 0.24), COL_GOLD_TEXT, 15, 12)
		ok_b.pressed.connect(func() -> void:
			modal_overlay.visible = false
			GameState.is_modal_open = false
			GameState.state_changed.emit()
		)
		modal_vbox.add_child(ok_b)
