extends Node3D

# ==============================================================================
# 3D Skill & Combat Visual Effects Spawner (Abyssal X-Slash, Whirlwind, Meteor,
# Holy Pillar, Shadow Lightning, Starlight Ultimate, Crescent Slash, Coin Drops)
# Strict Godot 4.8 explicit typing
# ==============================================================================

static func _make_mat(col: Color, alpha: float = 1.0, glow: float = 1.2, unshaded: bool = true) -> StandardMaterial3D:
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.albedo_color = Color(col.r, col.g, col.b, alpha)
	if alpha < 0.99:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if unshaded:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	else:
		m.roughness = 0.35
		m.emission_enabled = true
		m.emission = col
		m.emission_energy_multiplier = glow
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m

# Basic Attack Crescent Slash Arc
static func spawn_basic_slash(parent: Node3D, pos: Vector3, yaw: float, tint: Color) -> void:
	var root: Node3D = Node3D.new()
	root.position = pos + Vector3(0.0, 0.95, 0.0)
	root.rotation.y = yaw
	parent.add_child(root)

	var torus: TorusMesh = TorusMesh.new()
	torus.inner_radius = 1.15
	torus.outer_radius = 1.65
	torus.rings = 18
	torus.ring_segments = 8

	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.mesh = torus
	var mat: StandardMaterial3D = _make_mat(tint, 0.88, 2.0, true)
	mi.material_override = mat
	mi.scale = Vector3(1.0, 0.25, 0.65)
	mi.position = Vector3(0.0, 0.0, 0.7)
	root.add_child(mi)

	var tw: Tween = root.create_tween()
	tw.set_parallel(true)
	tw.tween_property(mi, "scale", Vector3(1.45, 0.15, 1.15), 0.22)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.22)
	tw.chain().tween_callback(root.queue_free)

# Skill 1: Abyssal X-Slash (Iconic Giant Black Ink Cross + Golden 4-Point Sparkles from Screenshot!)
static func spawn_x_slash(parent: Node3D, center: Vector3) -> void:
	var root: Node3D = Node3D.new()
	root.position = Vector3(center.x, 0.06, center.z)
	parent.add_child(root)

	var black_mat: StandardMaterial3D = _make_mat(Color(0.04, 0.03, 0.05), 0.95, 0.0, true)
	var gold_edge_mat: StandardMaterial3D = _make_mat(Color(1.0, 0.86, 0.22), 0.92, 2.5, true)

	# Two intersecting razor-sharp tapered X-blades on the ground
	for angle_deg in [-38.0, 38.0]:
		var arm_holder: Node3D = Node3D.new()
		arm_holder.rotation_degrees.y = float(angle_deg)
		root.add_child(arm_holder)

		var blade: PrismMesh = PrismMesh.new()
		blade.size = Vector3(1.15, 6.8, 0.12)

		var b1: MeshInstance3D = MeshInstance3D.new()
		b1.mesh = blade
		b1.material_override = black_mat
		b1.rotation_degrees = Vector3(90.0, 0.0, 0.0)
		b1.position = Vector3(0.0, 0.02, 0.0)
		arm_holder.add_child(b1)

		var core_line: BoxMesh = BoxMesh.new()
		core_line.size = Vector3(0.16, 0.05, 5.8)
		var g1: MeshInstance3D = MeshInstance3D.new()
		g1.mesh = core_line
		g1.material_override = gold_edge_mat
		g1.position = Vector3(0.0, 0.05, 0.0)
		arm_holder.add_child(g1)

	# Golden 4-Point Sparkle Stars bursting out
	for i in range(9):
		var star: Node3D = _make_sparkle_star(gold_edge_mat)
		var ang: float = float(i) * (TAU / 9.0) + randf_range(-0.2, 0.2)
		var rad: float = randf_range(0.8, 2.9)
		star.position = Vector3(cos(ang) * rad, randf_range(0.35, 1.4), sin(ang) * rad)
		root.add_child(star)
		var stw: Tween = root.create_tween()
		stw.set_parallel(true)
		stw.tween_property(star, "position:y", star.position.y + 0.9, 0.55)
		stw.tween_property(star, "scale", Vector3.ZERO, 0.55)

	root.scale = Vector3(0.25, 1.0, 0.25)
	var tw: Tween = root.create_tween()
	tw.tween_property(root, "scale", Vector3(1.12, 1.0, 1.12), 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.28)
	tw.set_parallel(true)
	tw.tween_property(black_mat, "albedo_color:a", 0.0, 0.30)
	tw.tween_property(gold_edge_mat, "albedo_color:a", 0.0, 0.30)
	tw.chain().tween_callback(root.queue_free)

static func _make_sparkle_star(mat: StandardMaterial3D) -> Node3D:
	var s: Node3D = Node3D.new()
	var bar_a: BoxMesh = BoxMesh.new()
	bar_a.size = Vector3(0.55, 0.09, 0.09)
	var bar_b: BoxMesh = BoxMesh.new()
	bar_b.size = Vector3(0.09, 0.55, 0.09)
	var ma: MeshInstance3D = MeshInstance3D.new()
	ma.mesh = bar_a
	ma.material_override = mat
	var mb: MeshInstance3D = MeshInstance3D.new()
	mb.mesh = bar_b
	mb.material_override = mat
	s.add_child(ma)
	s.add_child(mb)
	return s

# Skill 2: Whirlwind Cyclone Cleave
static func spawn_whirlwind(parent: Node3D, hero_ref: Node3D) -> void:
	var root: Node3D = Node3D.new()
	root.position = hero_ref.position + Vector3(0.0, 0.4, 0.0)
	parent.add_child(root)

	var mat_outer: StandardMaterial3D = _make_mat(Color(0.25, 0.88, 1.0), 0.80, 2.2, true)
	var mat_inner: StandardMaterial3D = _make_mat(Color(1.0, 0.92, 0.45), 0.85, 2.5, true)

	for i in range(3):
		var ring: TorusMesh = TorusMesh.new()
		var r_base: float = 1.6 + float(i) * 0.85
		ring.inner_radius = r_base - 0.16
		ring.outer_radius = r_base
		var mi: MeshInstance3D = MeshInstance3D.new()
		mi.mesh = ring
		mi.material_override = mat_outer if i % 2 == 0 else mat_inner
		mi.position = Vector3(0.0, float(i) * 0.35, 0.0)
		root.add_child(mi)

	var tw: Tween = root.create_tween()
	tw.set_parallel(true)
	tw.tween_property(root, "rotation:y", TAU * 2.0, 0.60)
	tw.tween_property(root, "scale", Vector3(1.35, 1.2, 1.35), 0.60)
	tw.tween_property(mat_outer, "albedo_color:a", 0.0, 0.60)
	tw.tween_property(mat_inner, "albedo_color:a", 0.0, 0.60)
	tw.chain().tween_callback(root.queue_free)

# Skill 3: Meteor Storm
static func spawn_meteor_storm(parent: Node3D, center: Vector3) -> void:
	for i in range(3):
		var offset: Vector3 = Vector3(randf_range(-2.2, 2.2), 0.0, randf_range(-1.8, 1.8))
		if i == 0:
			offset = Vector3.ZERO
		var impact_pos: Vector3 = Vector3(center.x + offset.x, 0.08, center.z + offset.z)
		_spawn_single_meteor(parent, impact_pos, float(i) * 0.16)

static func _spawn_single_meteor(parent: Node3D, impact: Vector3, delay: float) -> void:
	var root: Node3D = Node3D.new()
	parent.add_child(root)

	var warn_ring: CylinderMesh = CylinderMesh.new()
	warn_ring.top_radius = 1.9
	warn_ring.bottom_radius = 1.9
	warn_ring.height = 0.04
	var warn_mat: StandardMaterial3D = _make_mat(Color(1.0, 0.28, 0.10), 0.55, 2.0, true)
	var w_mi: MeshInstance3D = MeshInstance3D.new()
	w_mi.mesh = warn_ring
	w_mi.material_override = warn_mat
	w_mi.position = impact
	root.add_child(w_mi)

	var rock_mesh: SphereMesh = SphereMesh.new()
	rock_mesh.radius = 0.78
	rock_mesh.height = 1.56
	var rock_mat: StandardMaterial3D = _make_mat(Color(1.0, 0.45, 0.10), 0.98, 3.0, false)
	var rock_mi: MeshInstance3D = MeshInstance3D.new()
	rock_mi.mesh = rock_mesh
	rock_mi.material_override = rock_mat
	rock_mi.position = impact + Vector3(-2.5, 9.0, -1.5)
	root.add_child(rock_mi)

	var tw: Tween = root.create_tween()
	if delay > 0.0:
		tw.tween_interval(delay)
	tw.tween_property(rock_mi, "position", impact + Vector3(0.0, 0.4, 0.0), 0.26).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.set_parallel(true)
	tw.tween_property(rock_mi, "scale", Vector3(2.4, 0.4, 2.4), 0.24)
	tw.tween_property(w_mi, "scale", Vector3(1.5, 1.0, 1.5), 0.24)
	tw.tween_property(rock_mat, "albedo_color:a", 0.0, 0.26)
	tw.tween_property(warn_mat, "albedo_color:a", 0.0, 0.26)
	tw.chain().tween_callback(root.queue_free)

# Skill 4: Holy Sanctuary Pillar
static func spawn_holy_pillar(parent: Node3D, center: Vector3) -> void:
	var root: Node3D = Node3D.new()
	root.position = Vector3(center.x, 0.05, center.z)
	parent.add_child(root)

	var beam_mat: StandardMaterial3D = _make_mat(Color(0.55, 1.0, 0.68), 0.55, 2.5, true)
	var gold_mat: StandardMaterial3D = _make_mat(Color(1.0, 0.92, 0.38), 0.85, 2.5, true)

	var beam: CylinderMesh = CylinderMesh.new()
	beam.top_radius = 1.6
	beam.bottom_radius = 2.2
	beam.height = 7.5
	var b_mi: MeshInstance3D = MeshInstance3D.new()
	b_mi.mesh = beam
	b_mi.material_override = beam_mat
	b_mi.position = Vector3(0.0, 3.75, 0.0)
	root.add_child(b_mi)

	var ring: TorusMesh = TorusMesh.new()
	ring.inner_radius = 2.1
	ring.outer_radius = 2.45
	var r_mi: MeshInstance3D = MeshInstance3D.new()
	r_mi.mesh = ring
	r_mi.material_override = gold_mat
	r_mi.position = Vector3(0.0, 0.1, 0.0)
	root.add_child(r_mi)

	var tw: Tween = root.create_tween()
	tw.set_parallel(true)
	tw.tween_property(r_mi, "scale", Vector3(1.6, 1.0, 1.6), 0.55)
	tw.tween_property(b_mi, "scale", Vector3(0.3, 1.2, 0.3), 0.55)
	tw.tween_property(beam_mat, "albedo_color:a", 0.0, 0.55)
	tw.tween_property(gold_mat, "albedo_color:a", 0.0, 0.55)
	tw.chain().tween_callback(root.queue_free)

# Skill 5: Shadow Lightning Dash
static func spawn_shadow_lightning(parent: Node3D, from_pos: Vector3, to_pos: Vector3) -> void:
	var root: Node3D = Node3D.new()
	parent.add_child(root)
	var mat: StandardMaterial3D = _make_mat(Color(0.78, 0.38, 1.0), 0.92, 3.0, true)

	var mid: Vector3 = (from_pos + to_pos) * 0.5 + Vector3(0.0, 0.75, 0.0)
	var dist: float = maxf(0.5, from_pos.distance_to(to_pos))

	var streak: BoxMesh = BoxMesh.new()
	streak.size = Vector3(0.32, 0.32, dist + 1.2)
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.mesh = streak
	mi.material_override = mat
	mi.position = mid
	root.add_child(mi)
	if Vector2(to_pos.x - from_pos.x, to_pos.z - from_pos.z).length() > 0.05:
		mi.look_at(Vector3(to_pos.x, mid.y, to_pos.z), Vector3.UP)

	# Vertical lightning bolt at destination
	var bolt: CylinderMesh = CylinderMesh.new()
	bolt.top_radius = 0.08
	bolt.bottom_radius = 0.45
	bolt.height = 6.5
	var bmi: MeshInstance3D = MeshInstance3D.new()
	bmi.mesh = bolt
	bmi.material_override = mat
	bmi.position = Vector3(to_pos.x, 3.25, to_pos.z)
	root.add_child(bmi)

	var tw: Tween = root.create_tween()
	tw.set_parallel(true)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.35)
	tw.tween_property(bmi, "scale", Vector3(2.0, 1.0, 2.0), 0.35)
	tw.chain().tween_callback(root.queue_free)

# Skill 6: Starlight Judgment Ultimate
static func spawn_starlight_ultimate(parent: Node3D, center: Vector3) -> void:
	var root: Node3D = Node3D.new()
	root.position = Vector3(center.x, 0.08, center.z)
	parent.add_child(root)

	var gold_mat: StandardMaterial3D = _make_mat(Color(1.0, 0.88, 0.25), 0.92, 3.0, true)
	var violet_mat: StandardMaterial3D = _make_mat(Color(0.65, 0.38, 1.0), 0.72, 2.8, true)

	for i in range(2):
		var ring: TorusMesh = TorusMesh.new()
		var rad: float = 3.2 + float(i) * 2.2
		ring.inner_radius = rad - 0.22
		ring.outer_radius = rad
		var rmi: MeshInstance3D = MeshInstance3D.new()
		rmi.mesh = ring
		rmi.material_override = gold_mat if i == 0 else violet_mat
		root.add_child(rmi)

	# Crossed magic circle bars
	for a in [0.0, 45.0, 90.0, 135.0]:
		var bar: BoxMesh = BoxMesh.new()
		bar.size = Vector3(0.18, 0.04, 9.6)
		var bmi: MeshInstance3D = MeshInstance3D.new()
		bmi.mesh = bar
		bmi.material_override = gold_mat
		bmi.rotation_degrees.y = float(a)
		root.add_child(bmi)

	# Sky Judgment Pillars
	for k in range(6):
		var ang: float = float(k) * (TAU / 6.0)
		var ppos: Vector3 = Vector3(cos(ang) * 3.6, 4.0, sin(ang) * 3.6)
		var col_mesh: CylinderMesh = CylinderMesh.new()
		col_mesh.top_radius = 0.35
		col_mesh.bottom_radius = 0.65
		col_mesh.height = 8.0
		var cmi: MeshInstance3D = MeshInstance3D.new()
		cmi.mesh = col_mesh
		cmi.material_override = violet_mat
		cmi.position = ppos
		root.add_child(cmi)

	root.scale = Vector3(0.3, 1.0, 0.3)
	var tw: Tween = root.create_tween()
	tw.tween_property(root, "scale", Vector3(1.15, 1.0, 1.15), 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.set_parallel(true)
	tw.tween_property(root, "rotation:y", PI * 0.75, 0.75)
	tw.tween_property(gold_mat, "albedo_color:a", 0.0, 0.75)
	tw.tween_property(violet_mat, "albedo_color:a", 0.0, 0.75)
	tw.chain().tween_callback(root.queue_free)

# 3D Bouncing Gold Coins on Monster Defeat
static func spawn_coin_burst(parent: Node3D, pos: Vector3) -> void:
	var coin_mat: StandardMaterial3D = _make_mat(Color(1.0, 0.82, 0.14), 1.0, 1.4, false)
	var coin_mesh: CylinderMesh = CylinderMesh.new()
	coin_mesh.top_radius = 0.18
	coin_mesh.bottom_radius = 0.18
	coin_mesh.height = 0.06

	for i in range(4):
		var c: MeshInstance3D = MeshInstance3D.new()
		c.mesh = coin_mesh
		c.material_override = coin_mat
		c.position = pos + Vector3(0.0, 0.4, 0.0)
		c.rotation_degrees.x = 75.0
		parent.add_child(c)

		var target_off: Vector3 = Vector3(randf_range(-1.1, 1.1), 0.12, randf_range(-1.1, 1.1))
		var tw: Tween = c.create_tween()
		tw.tween_property(c, "position", pos + target_off + Vector3(0.0, 1.1, 0.0), 0.20).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(c, "position", pos + target_off, 0.22).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		tw.tween_interval(0.25)
		tw.tween_property(c, "scale", Vector3.ZERO, 0.18)
		tw.tween_callback(c.queue_free)
