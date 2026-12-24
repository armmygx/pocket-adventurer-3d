extends CanvasLayer
class_name HudUI

# Mobile Portrait Casual 2.5D Glossy HUD overlaid over the live 3D Fantasy Island

var current_tab := "care"
var top_gold_lbl: Label
var top_gems_lbl: Label
var top_zone_lbl: Label
var speed_btn: Button
var log_lbl: Label
var content_vbox: VBoxContainer
var modal_overlay: ColorRect
var modal_vbox: VBoxContainer

func _ready() -> void:
	_build_root_layout()
	GameState.state_changed.connect(refresh_ui)
	GameState.modal_requested.connect(_open_modal)
	refresh_ui()

func _make_box(bg: Color, border := Color(0.18, 0.11, 0.07), radius := 14, border_w := 3) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.border_width_bottom = border_w + 3
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 7
	sb.content_margin_bottom = 7
	return sb

func _style_btn(btn: Button, bg: Color, text_col := Color.WHITE) -> void:
	btn.add_theme_stylebox_override("normal", _make_box(bg))
	btn.add_theme_stylebox_override("hover", _make_box(bg.lightened(0.08)))
	btn.add_theme_stylebox_override("pressed", _make_box(bg.darkened(0.12)))
	btn.add_theme_stylebox_override("disabled", _make_box(Color(0.65, 0.62, 0.60)))
	btn.add_theme_color_override("font_color", text_col)
	btn.add_theme_color_override("font_outline_color", Color(0.18, 0.11, 0.07))
	btn.add_theme_constant_override("outline_size", 4)
	btn.add_theme_font_size_override("font_size", 15)

func _build_root_layout() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	# --- TOP HUD BAR ---
	var top_bar := HBoxContainer.new()
	top_bar.anchor_left = 0.02
	top_bar.anchor_right = 0.98
	top_bar.anchor_top = 0.015
	top_bar.anchor_bottom = 0.08
	top_bar.add_theme_constant_override("separation", 8)
	root.add_child(top_bar)

	top_gold_lbl = _create_pill(top_bar, "🪙 50", Color(1.0, 0.98, 0.92))
	top_gems_lbl = _create_pill(top_bar, "💎 0", Color(0.90, 0.97, 1.0))

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_bar.add_child(spacer)

	speed_btn = Button.new()
	speed_btn.text = "1x ⚡"
	_style_btn(speed_btn, Color(0.97, 0.45, 0.09))
	speed_btn.pressed.connect(func():
		GameState.speed_mult = 2 if GameState.speed_mult == 1 else 1
		refresh_ui()
	)
	top_bar.add_child(speed_btn)

	# Zone Signboard below Top Bar
	var zone_panel := PanelContainer.new()
	zone_panel.anchor_left = 0.02
	zone_panel.anchor_right = 0.98
	zone_panel.anchor_top = 0.085
	zone_panel.anchor_bottom = 0.135
	zone_panel.add_theme_stylebox_override("panel", _make_box(Color(1.0, 0.96, 0.88, 0.92), Color(0.18, 0.11, 0.07), 12, 2))
	root.add_child(zone_panel)

	top_zone_lbl = Label.new()
	top_zone_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	top_zone_lbl.add_theme_color_override("font_color", Color(0.18, 0.11, 0.07))
	top_zone_lbl.add_theme_font_size_override("font_size", 14)
	zone_panel.add_child(top_zone_lbl)

	# --- BOTTOM PANEL (46% height, leaves top 54% open for 3D Island!) ---
	var bottom_panel := PanelContainer.new()
	bottom_panel.anchor_left = 0.0
	bottom_panel.anchor_right = 1.0
	bottom_panel.anchor_top = 0.54
	bottom_panel.anchor_bottom = 1.0
	bottom_panel.add_theme_stylebox_override("panel", _make_box(Color(1.0, 0.97, 0.93), Color(0.18, 0.11, 0.07), 20, 3))
	root.add_child(bottom_panel)

	var main_vbox := VBoxContainer.new()
	main_vbox.add_theme_constant_override("separation", 6)
	bottom_panel.add_child(main_vbox)

	# Latest Adventure Log Ticker
	log_lbl = Label.new()
	log_lbl.add_theme_color_override("font_color", Color(0.48, 0.30, 0.16))
	log_lbl.add_theme_font_size_override("font_size", 13)
	log_lbl.clip_text = true
	main_vbox.add_child(log_lbl)

	# Scrollable Tab Content
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	main_vbox.add_child(scroll)

	content_vbox = VBoxContainer.new()
	content_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content_vbox.add_theme_constant_override("separation", 8)
	scroll.add_child(content_vbox)

	# Bottom 4 Navigation Tabs
	var nav_bar := HBoxContainer.new()
	nav_bar.add_theme_constant_override("separation", 6)
	main_vbox.add_child(nav_bar)

	for tab_def in [
		{"id": "care", "label": "💛 ดูแล & ฝึก", "col": Color(0.97, 0.45, 0.09)},
		{"id": "bag", "label": "👗 แฟชั่น", "col": Color(0.22, 0.72, 0.16)},
		{"id": "evolve", "label": "🌟 อาชีพ", "col": Color(0.54, 0.36, 0.96)},
		{"id": "map", "label": "🗺️ เกาะ 3D", "col": Color(0.15, 0.40, 0.92)},
	]:
		var b := Button.new()
		b.text = tab_def["label"]
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_style_btn(b, tab_def["col"])
		var tid: String = tab_def["id"]
		b.pressed.connect(func():
			current_tab = tid
			refresh_ui()
		)
		nav_bar.add_child(b)

	# --- MODAL OVERLAY ---
	modal_overlay = ColorRect.new()
	modal_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	modal_overlay.color = Color(0.12, 0.08, 0.06, 0.65)
	modal_overlay.visible = false
	root.add_child(modal_overlay)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	modal_overlay.add_child(center)

	var modal_card := PanelContainer.new()
	modal_card.custom_minimum_size = Vector2(420, 0)
	modal_card.add_theme_stylebox_override("panel", _make_box(Color(1.0, 0.98, 0.94), Color(0.18, 0.11, 0.07), 20, 3))
	center.add_child(modal_card)

	modal_vbox = VBoxContainer.new()
	modal_vbox.add_theme_constant_override("separation", 10)
	modal_card.add_child(modal_vbox)

func _create_pill(parent: Node, text: String, bg: Color) -> Label:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", _make_box(bg, Color(0.18, 0.11, 0.07), 12, 2))
	parent.add_child(p)
	var lbl := Label.new()
	lbl.text = text
	lbl.add_theme_color_override("font_color", Color(0.18, 0.11, 0.07))
	lbl.add_theme_font_size_override("font_size", 15)
	p.add_child(lbl)
	return lbl

func refresh_ui() -> void:
	if not is_instance_valid(content_vbox):
		return
	var st := GameState.compute_stats()
	var z: Dictionary = GameState.ZONES[clampi(GameState.current_zone, 0, GameState.ZONES.size() - 1)]
	var cls: Dictionary = GameState.CLASSES[GameState.class_id]

	top_gold_lbl.text = "🪙 %d" % GameState.gold
	top_gems_lbl.text = "💎 %d" % GameState.gems
	speed_btn.text = "%dx ⚡" % GameState.speed_mult
	_style_btn(speed_btn, Color(0.22, 0.72, 0.16) if GameState.speed_mult == 2 else Color(0.97, 0.45, 0.09))

	var stage_txt := "👑 บอส!" if GameState.stage_in_zone >= 5 else "ด่าน %d/5" % GameState.stage_in_zone
	top_zone_lbl.text = "%s (%s) · %s Lv.%d · ATK %d · DEF %d" % [
		z["name"], stage_txt, cls["name"], GameState.level, st["atk"], st["def"]
	]
	log_lbl.text = GameState.logs[0] if GameState.logs.size() > 0 else "ลากนิ้วบนเกาะ 3D เพื่อหมุนกล้องได้!"

	for c in content_vbox.get_children():
		c.queue_free()

	if current_tab == "care":
		_render_care_tab(st)
	elif current_tab == "bag":
		_render_bag_tab()
	elif current_tab == "evolve":
		_render_evolve_tab(st)
	else:
		_render_map_tab()

func _add_heading(text: String) -> void:
	var lbl := Label.new()
	lbl.text = text
	lbl.add_theme_color_override("font_color", Color(0.18, 0.11, 0.07))
	lbl.add_theme_font_size_override("font_size", 16)
	content_vbox.add_child(lbl)

func _render_care_tab(st: Dictionary) -> void:
	var cond_txt := "✨ ฟิตเต็มร้อย (+20% ATK)" if st["condition"] == "inspired" else ("💤 เหนื่อย (-20% ATK)" if st["condition"] == "tired" else "😊 ปกติ")
	_add_heading("💛 อิ่ม %d%% · พลังงาน %d%% · ความสุข %d%%  [%s]" % [int(GameState.hunger), int(GameState.energy), int(GameState.mood), cond_txt])

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	content_vbox.add_child(grid)

	var b1 := Button.new()
	b1.text = "🍎 ให้แอปเปิ้ล (ฟรี)"
	b1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_btn(b1, Color(0.22, 0.72, 0.16))
	b1.pressed.connect(func(): GameState.feed_hero("apple"))
	grid.add_child(b1)

	var b2 := Button.new()
	b2.text = "🍖 จัดมื้อใหญ่ (35🪙)"
	b2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b2.disabled = GameState.gold < 35
	_style_btn(b2, Color(0.97, 0.45, 0.09))
	b2.pressed.connect(func(): GameState.feed_hero("feast"))
	grid.add_child(b2)

	var b3 := Button.new()
	b3.text = "⚔️ ออกลุยต่อ" if GameState.is_resting else "⛺ พักกองไฟ 3D"
	b3.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_btn(b3, Color(0.15, 0.40, 0.92))
	b3.pressed.connect(GameState.toggle_rest)
	grid.add_child(b3)

	var b4 := Button.new()
	b4.text = "🤗 ลูบหัวชมเชย (ฟรี)"
	b4.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_btn(b4, Color(0.58, 0.25, 0.92))
	b4.pressed.connect(GameState.cheer_hero)
	grid.add_child(b4)

	_add_heading("🏋️ ฝึกฝนสายอาชีพ (ใช้ 15⚡ + 20🪙)")
	var trow := HBoxContainer.new()
	trow.add_theme_constant_override("separation", 6)
	content_vbox.add_child(trow)
	for tr in [
		{"k": "str", "t": "⚔️ ดาบ (%d)" % GameState.aff_str, "c": Color(0.15, 0.40, 0.92)},
		{"k": "int", "t": "🔮 เวท (%d)" % GameState.aff_int, "c": Color(0.54, 0.36, 0.96)},
		{"k": "agi", "t": "🏹 ไว (%d)" % GameState.aff_agi, "c": Color(0.08, 0.65, 0.45)},
	]:
		var tb := Button.new()
		tb.text = tr["t"]
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tb.disabled = GameState.energy < 15.0 or GameState.gold < 20
		_style_btn(tb, tr["c"])
		var k: String = tr["k"]
		tb.pressed.connect(func(): GameState.train_hero(k))
		trow.add_child(tb)

func _render_bag_tab() -> void:
	_add_heading("👗 อุปกรณ์ 3D ที่สวมใส่อยู่ (เปลี่ยนแล้วชุดบนเกาะเปลี่ยนทันที!)")
	for slot in ["weapon", "armor", "accessory"]:
		var eq = GameState.equipped[slot]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		content_vbox.add_child(row)
		var lbl := Label.new()
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.add_theme_color_override("font_color", Color(0.18, 0.11, 0.07))
		if eq == null:
			lbl.text = "[%s] ยังว่างอยู่" % slot
			row.add_child(lbl)
		else:
			var eff := GameState.get_item_stats(eq)
			lbl.text = "[%s] %s +%d (ATK+%d DEF+%d HP+%d)" % [
				GameState.RARITY_META[eq["rarity"]]["label"], eq["name"], int(eq["level"]),
				eff["atk"], eff["def"], eff["hp"]
			]
			row.add_child(lbl)
			var up := Button.new()
			var cost := GameState.get_upgrade_cost(eq)
			up.text = "UP %d🪙" % cost
			up.disabled = GameState.gold < cost
			_style_btn(up, Color(0.22, 0.72, 0.16))
			var eq_id: String = eq["id"]
			up.pressed.connect(func(): GameState.upgrade_item(eq_id))
			row.add_child(up)

	_add_heading("🎒 กระเป๋า (%d/%d)" % [GameState.inventory.size(), GameState.MAX_INVENTORY])
	if GameState.inventory.is_empty():
		var empty := Label.new()
		empty.text = "ปล่อยให้ตัวละครล่ามอนสเตอร์บนเกาะ 3D เพื่อดรอปอาวุธและชุดแฟชั่น!"
		empty.add_theme_color_override("font_color", Color(0.45, 0.40, 0.35))
		content_vbox.add_child(empty)
		return

	for item in GameState.inventory:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		content_vbox.add_child(row)
		var lbl := Label.new()
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var eff := GameState.get_item_stats(item)
		lbl.text = "[%s] %s (ATK+%d DEF+%d HP+%d)" % [
			GameState.RARITY_META[item["rarity"]]["label"], item["name"], eff["atk"], eff["def"], eff["hp"]
		]
		lbl.add_theme_color_override("font_color", GameState.RARITY_META[item["rarity"]]["color"])
		row.add_child(lbl)

		var iid: String = item["id"]
		var eq_btn := Button.new()
		eq_btn.text = "สวมใส่"
		_style_btn(eq_btn, Color(0.22, 0.72, 0.16))
		eq_btn.pressed.connect(func(): GameState.equip_item(iid))
		row.add_child(eq_btn)

		var sell_btn := Button.new()
		sell_btn.text = "ขาย +%d" % GameState.get_sell_value(item)
		_style_btn(sell_btn, Color(0.90, 0.24, 0.24))
		sell_btn.pressed.connect(func(): GameState.sell_item(iid))
		row.add_child(sell_btn)

func _render_evolve_tab(st: Dictionary) -> void:
	var cls: Dictionary = GameState.CLASSES[GameState.class_id]
	_add_heading("🌟 อาชีพปัจจุบัน: %s (Lv.%d · จุติ x%d)" % [cls["name"], GameState.level, GameState.rebirth_count])
	var p_lbl := Label.new()
	p_lbl.text = "สกิลติดตัว: %s\nHP %d · ATK %d · DEF %d · CRIT %d%%" % [
		cls["passive"], st["max_hp"], st["atk"], st["def"], st["crit"]
	]
	p_lbl.add_theme_color_override("font_color", Color(0.30, 0.22, 0.18))
	content_vbox.add_child(p_lbl)

	var children: Array = cls["children"]
	var rec := GameState.get_recommended_evolution()
	if not children.is_empty():
		var req := GameState.EVOLUTION_LV_1 if cls["tier"] == 0 else GameState.EVOLUTION_LV_2
		_add_heading("สายวิวัฒนาการถัดไป (ปลดล็อกที่ Lv.%d):" % req)
		for cid in children:
			var c: Dictionary = GameState.CLASSES[cid]
			var b := Button.new()
			var tag := " ⭐(แนะนำ)" if cid == rec else ""
			b.text = "%s%s — %s" % [c["name"], tag, c["passive"]]
			b.disabled = not GameState.can_evolve_now()
			_style_btn(b, Color(0.97, 0.45, 0.09) if cid == rec else Color(0.54, 0.36, 0.96))
			var target_id: String = cid
			b.pressed.connect(func(): GameState.evolve_to(target_id))
			content_vbox.add_child(b)

	var rb := Button.new()
	rb.text = "♻️ จุติใหม่ (Lv.10+ · บัฟถาวร +%d%%)" % ((GameState.rebirth_count + 1) * 15)
	rb.disabled = GameState.level < 10
	_style_btn(rb, Color(0.45, 0.25, 0.85))
	rb.pressed.connect(GameState.rebirth)
	content_vbox.add_child(rb)

func _render_map_tab() -> void:
	_add_heading("🗺️ เลือกเกาะแฟนตาซี 3D (ลากนิ้วด้านบนเพื่อหมุนกล้อง!)")
	for i in range(GameState.ZONES.size()):
		var z: Dictionary = GameState.ZONES[i]
		var unlocked := i <= GameState.highest_zone
		var b := Button.new()
		var prefix := "✅ " if i == GameState.current_zone else ("🏝️ " if unlocked else "🔒 ")
		b.text = "%s%s (แนะนำ Lv.%d+ · บอส: %s)" % [prefix, z["name"], z["rec_lv"], z["boss"]["name"]]
		b.disabled = not unlocked
		_style_btn(b, Color(0.22, 0.72, 0.16) if i == GameState.current_zone else Color(0.15, 0.40, 0.92))
		var zidx := i
		b.pressed.connect(func(): GameState.select_zone(zidx))
		content_vbox.add_child(b)

	_add_heading("✨ บัฟ Roguelike ที่สะสม: %d ชิ้น" % GameState.active_relics.size())

func _open_modal(mtype: String, payload: Variant) -> void:
	for c in modal_vbox.get_children():
		c.queue_free()
	modal_overlay.visible = true

	var title := Label.new()
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_color", Color(0.18, 0.11, 0.07))
	title.add_theme_font_size_override("font_size", 18)
	modal_vbox.add_child(title)

	if mtype == "relic":
		title.text = "✨ เลือกพร Roguelike 1 อย่าง!"
		for r in payload:
			var b := Button.new()
			b.text = "%s\n%s" % [r["name"], r["desc"]]
			_style_btn(b, Color(0.22, 0.72, 0.16))
			var rid: String = r["id"]
			b.pressed.connect(func():
				modal_overlay.visible = false
				GameState.pick_relic(rid)
			)
			modal_vbox.add_child(b)
	elif mtype == "evolve":
		title.text = "🌟 ได้เวลาวิวัฒนาการอาชีพ!"
		var rec := GameState.get_recommended_evolution()
		for cid in payload:
			var c: Dictionary = GameState.CLASSES[cid]
			var b := Button.new()
			b.text = "%s %s\n%s" % [c["name"], "⭐แนะนำ" if cid == rec else "", c["passive"]]
			_style_btn(b, Color(0.97, 0.45, 0.09) if cid == rec else Color(0.54, 0.36, 0.96))
			var tid: String = cid
			b.pressed.connect(func():
				modal_overlay.visible = false
				GameState.evolve_to(tid)
			)
			modal_vbox.add_child(b)
	elif mtype == "offline":
		title.text = "🌙 ยินดีต้อนรับกลับ!"
		var info := Label.new()
		info.text = "ระหว่างที่คุณไม่อยู่ %s ฟาร์มไป %d ตัว!\nได้รับ +%d🪙 และ +%d EXP" % [
			GameState.hero_name, payload["kills"], payload["gold"], payload["exp"]
		]
		info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		info.add_theme_color_override("font_color", Color(0.30, 0.22, 0.18))
		modal_vbox.add_child(info)
		var ok := Button.new()
		ok.text = "รับรางวัลทั้งหมด!"
		_style_btn(ok, Color(0.22, 0.72, 0.16))
		ok.pressed.connect(func():
			modal_overlay.visible = false
			GameState.is_modal_open = false
			GameState.state_changed.emit()
		)
		modal_vbox.add_child(ok)
