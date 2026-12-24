extends Node3D
class_name IslandWorld3D

# Stylized 3D Floating Fantasy Island (Amber Valley-inspired Cozy 3D RPG)
# Features 4 dynamic 3D biomes, roaming hero hunting 3D monsters, campfire, and drag-to-orbit camera!

var camera_pivot: Node3D
var camera: Camera3D
var sun_light: DirectionalLight3D
var world_env: WorldEnvironment
var island_props: Node3D
var campfire_node: Node3D
var campfire_light: OmniLight3D

var hero: Hero3D
var active_monster_node: Monster3D
var ambient_nodes: Array = []

var _target_spot := Vector3(3.2, 0.0, 0.6)
var _camp_spot := Vector3(-3.2, 0.0, 2.2)
var _combat_timer := 0.0
var _orbit_yaw := 0.0
var _dragging := false

const HUNT_SPOTS := [
	Vector3(3.2, 0.0, 0.8),
	Vector3(-2.6, 0.0, -2.4),
	Vector3(3.0, 0.0, -2.6),
	Vector3(0.4, 0.0, 2.8),
	Vector3(-3.0, 0.0, 0.5),
	Vector3(2.2, 0.0, 2.4),
]

func _ready() -> void:
	_setup_lighting_and_camera()
	island_props = Node3D.new()
	add_child(island_props)

	hero = Hero3D.new()
	hero.position = Vector3(-1.2, 0.0, 1.5)
	add_child(hero)

	active_monster_node = Monster3D.new()
	add_child(active_monster_node)

	_build_campfire()
	_rebuild_biome(GameState.current_zone)
	_on_monster_spawned(GameState.active_monster)

	GameState.zone_changed.connect(_rebuild_biome)
	GameState.monster_spawned.connect(_on_monster_spawned)
	GameState.combat_hit.connect(_on_combat_hit)
	GameState.state_changed.connect(_on_state_changed)

func _setup_lighting_and_camera() -> void:
	# Cozy Sun Light with crisp shadows
	sun_light = DirectionalLight3D.new()
	sun_light.rotation_degrees = Vector3(-52, 36, 0)
	sun_light.light_energy = 1.25
	sun_light.shadow_enabled = true
	add_child(sun_light)

	# Soft Sky & Stylized Glow
	world_env = WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.45, 0.78, 0.98)
	sky_mat.sky_horizon_color = Color(0.88, 0.95, 1.0)
	sky_mat.ground_bottom_color = Color(0.65, 0.85, 0.95)
	sky.sky_material = sky_mat
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.65
	env.glow_enabled = true
	env.glow_intensity = 0.55
	world_env.environment = env
	add_child(world_env)

	# 3/4 Isometric-style Camera Rig (supports touch drag orbit!)
	camera_pivot = Node3D.new()
	camera_pivot.position = Vector3(0, 0.6, 0)
	add_child(camera_pivot)

	camera = Camera3D.new()
	camera.position = Vector3(0, 9.5, 11.2)
	camera.look_at(Vector3(0, 0.6, 0), Vector3.UP)
	camera.fov = 42.0
	camera_pivot.add_child(camera)

func _mat(col: Color, rough := 0.75, glow := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = col
		m.emission_energy_multiplier = glow
	return m

func _add_prop(mesh: Mesh, mat: Material, pos: Vector3, rot := Vector3.ZERO, scl := Vector3.ONE) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot
	mi.scale = scl
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	island_props.add_child(mi)

func _build_campfire() -> void:
	campfire_node = Node3D.new()
	campfire_node.position = _camp_spot
	add_child(campfire_node)

	# Cozy Tent
	var tent := PrismMesh.new()
	tent.size = Vector3(1.5, 1.2, 1.6)
	var tmi := MeshInstance3D.new()
	tmi.mesh = tent
	tmi.material_override = _mat(Color(0.95, 0.55, 0.22), 0.7)
	tmi.position = Vector3(-0.9, 0.6, -0.4)
	tmi.rotation_degrees = Vector3(0, 32, 0)
	campfire_node.add_child(tmi)

	# Fire Flame
	var flame := SphereMesh.new()
	flame.radius = 0.28
	flame.height = 0.58
	flame.radial_segments = 5
	flame.rings = 1
	var fmi := MeshInstance3D.new()
	fmi.mesh = flame
	fmi.material_override = _mat(Color(1.0, 0.55, 0.12), 0.2, 2.2)
	fmi.position = Vector3(0.35, 0.28, 0.45)
	campfire_node.add_child(fmi)

	campfire_light = OmniLight3D.new()
	campfire_light.light_color = Color(1.0, 0.68, 0.30)
	campfire_light.light_energy = 2.0
	campfire_light.omni_range = 5.0
	campfire_light.position = Vector3(0.35, 0.8, 0.45)
	campfire_node.add_child(campfire_light)

func _rebuild_biome(zone_idx: int) -> void:
	for c in island_props.get_children():
		c.queue_free()
	for a in ambient_nodes:
		if is_instance_valid(a):
			a.queue_free()
	ambient_nodes.clear()

	var top_cols := [
		Color(0.45, 0.79, 0.34), # Slime Meadow
		Color(0.24, 0.55, 0.44), # Glowing Forest
		Color(0.68, 0.72, 0.78), # Crystal Ruins
		Color(0.75, 0.44, 0.28), # Dragon Peak
	]
	var cliff_cols := [
		Color(0.56, 0.38, 0.24),
		Color(0.32, 0.26, 0.36),
		Color(0.42, 0.46, 0.56),
		Color(0.42, 0.20, 0.16),
	]
	var z := clampi(zone_idx, 0, 3)

	# Floating 3D Island Top Disk
	var top_disk := CylinderMesh.new()
	top_disk.top_radius = 6.8
	top_disk.bottom_radius = 6.5
	top_disk.height = 0.65
	top_disk.radial_segments = 24
	_add_prop(top_disk, _mat(top_cols[z], 0.85), Vector3(0, -0.325, 0))

	# Floating Island Tapered Earth Cliff Underside
	var cliff := CylinderMesh.new()
	cliff.top_radius = 6.3
	cliff.bottom_radius = 2.2
	cliff.height = 3.2
	cliff.radial_segments = 16
	_add_prop(cliff, _mat(cliff_cols[z], 0.9), Vector3(0, -2.2, 0))

	# Winding Stone/Dirt Trail Pads
	var pad := CylinderMesh.new()
	pad.top_radius = 0.85
	pad.bottom_radius = 0.88
	pad.height = 0.08
	var path_mat := _mat(Color(0.92, 0.80, 0.58), 0.9)
	for p in [Vector3(-2.0, 0.02, 2.0), Vector3(-0.6, 0.02, 1.0), Vector3(0.9, 0.02, 0.2), Vector3(2.4, 0.02, -0.6)]:
		_add_prop(pad, path_mat, p)

	# Biome-specific 3D Scenery around the island rim
	var ring_angles := [0.2, 0.9, 1.7, 2.5, 3.4, 4.3, 5.1, 5.8]
	for ang in ring_angles:
		var pos := Vector3(cos(ang) * 5.2, 0.0, sin(ang) * 5.2)
		if z == 0:
			_spawn_tree(pos, Color(0.24, 0.68, 0.28))
		elif z == 1:
			_spawn_giant_shroom(pos)
		elif z == 2:
			_spawn_crystal_spire(pos)
		else:
			_spawn_volcanic_rock(pos)

	# Spawn 2 ambient wandering 3D monsters for lively island feel
	var z_def: Dictionary = GameState.ZONES[z]
	for i in range(2):
		var amb := Monster3D.new()
		add_child(amb)
		var m_def: Dictionary = z_def["monsters"][i % z_def["monsters"].size()]
		amb.setup(m_def, true)
		amb.position = HUNT_SPOTS[(i * 2 + 1) % HUNT_SPOTS.size()]
		ambient_nodes.append(amb)

func _spawn_tree(pos: Vector3, leaf_col: Color) -> void:
	var trunk := CylinderMesh.new()
	trunk.top_radius = 0.16
	trunk.bottom_radius = 0.24
	trunk.height = 1.1
	_add_prop(trunk, _mat(Color(0.48, 0.30, 0.16)), pos + Vector3(0, 0.55, 0))
	var foliage := SphereMesh.new()
	foliage.radius = 0.78
	_add_prop(foliage, _mat(leaf_col, 0.75), pos + Vector3(0, 1.45, 0))

func _spawn_giant_shroom(pos: Vector3) -> void:
	var stem := CylinderMesh.new()
	stem.top_radius = 0.20
	stem.bottom_radius = 0.26
	stem.height = 1.0
	_add_prop(stem, _mat(Color(0.98, 0.92, 0.85)), pos + Vector3(0, 0.5, 0))
	var cap := SphereMesh.new()
	cap.radius = 0.75
	var glow_col := Color(0.76, 0.35, 0.98) if randf() > 0.5 else Color(0.98, 0.35, 0.45)
	_add_prop(cap, _mat(glow_col, 0.4, 0.65), pos + Vector3(0, 1.15, 0), Vector3.ZERO, Vector3(1.1, 0.6, 1.1))

func _spawn_crystal_spire(pos: Vector3) -> void:
	var spire := SphereMesh.new()
	spire.radius = 0.60
	spire.height = 1.65
	spire.radial_segments = 4
	spire.rings = 1
	var col := Color(0.25, 0.78, 1.0) if randf() > 0.4 else Color(0.70, 0.42, 0.98)
	_add_prop(spire, _mat(col, 0.15, 1.3), pos + Vector3(0, 0.85, 0), Vector3(8, randf() * 90.0, -8))

func _spawn_volcanic_rock(pos: Vector3) -> void:
	var rock := SphereMesh.new()
	rock.radius = 0.62
	rock.height = 1.1
	rock.radial_segments = 6
	rock.rings = 2
	_add_prop(rock, _mat(Color(0.38, 0.24, 0.20), 0.9), pos + Vector3(0, 0.55, 0))
	var ember := SphereMesh.new()
	ember.radius = 0.24
	ember.height = 0.48
	ember.radial_segments = 4
	ember.rings = 1
	_add_prop(ember, _mat(Color(1.0, 0.45, 0.08), 0.2, 2.0), pos + Vector3(0.45, 0.28, 0.35))

func _on_monster_spawned(data: Dictionary) -> void:
	if data.is_empty():
		return
	var idx := (GameState.monsters_defeated + GameState.current_zone * 2) % HUNT_SPOTS.size()
	_target_spot = Vector3(0.0, 0.0, -0.4) if data.get("is_boss", false) else HUNT_SPOTS[idx]
	active_monster_node.position = _target_spot
	active_monster_node.setup(data, false)

func _on_state_changed() -> void:
	if is_instance_valid(active_monster_node) and not GameState.active_monster.is_empty():
		active_monster_node.visible = not GameState.is_resting
		active_monster_node.update_hp(GameState.active_monster)

func _on_combat_hit(target: String, text: String, is_crit: bool, is_heal: bool, is_skill: bool) -> void:
	var spawn_pos := hero.position + Vector3(0, 2.4, 0)
	if target == "monster":
		hero.trigger_attack()
		active_monster_node.trigger_hit()
		spawn_pos = active_monster_node.position + Vector3(0, 2.1, 0)

	var lbl := Label3D.new()
	lbl.text = text
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.font_size = 44 if (is_crit or is_skill) else 34
	lbl.outline_size = 10
	lbl.modulate = Color(0.3, 0.95, 0.45) if is_heal else (Color(1.0, 0.85, 0.15) if is_crit else (Color(0.85, 0.45, 1.0) if is_skill else Color.WHITE))
	lbl.position = spawn_pos
	add_child(lbl)

	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(lbl, "position:y", spawn_pos.y + 1.4, 0.65)
	tw.tween_property(lbl, "modulate:a", 0.0, 0.65)
	tw.chain().tween_callback(lbl.queue_free)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		_dragging = event.pressed and event.position.y < get_viewport().get_visible_rect().size.y * 0.55
	elif event is InputEventMouseMotion and _dragging:
		_orbit_yaw -= event.relative.x * 0.008
		camera_pivot.rotation.y = _orbit_yaw
	elif event is InputEventScreenDrag and event.position.y < get_viewport().get_visible_rect().size.y * 0.55:
		_orbit_yaw -= event.relative.x * 0.008
		camera_pivot.rotation.y = _orbit_yaw

func _process(delta: float) -> void:
	# Flicker campfire light warmly
	if is_instance_valid(campfire_light):
		campfire_light.light_energy = 1.8 + sin(Time.get_ticks_msec() * 0.01) * 0.35

	# Smoothly move hero across the 3D island to hunt monster or rest at camp!
	var dest := _camp_spot + Vector3(0.9, 0, 0.5) if GameState.is_resting else _target_spot
	var to_dest := dest - hero.position
	to_dest.y = 0.0
	var dist := to_dest.length()
	var stop_dist := 0.25 if GameState.is_resting else 1.55

	if dist > stop_dist:
		hero.set_moving(true)
		var step: float = minf(dist - stop_dist, delta * 3.8 * float(GameState.speed_mult))
		hero.position += to_dest.normalized() * step
		var look_target := hero.position + to_dest.normalized()
		hero.look_at(look_target, Vector3.UP, true)
	else:
		hero.set_moving(false)
		if not GameState.is_resting and active_monster_node.visible:
			var m_dir := active_monster_node.position - hero.position
			m_dir.y = 0.0
			if m_dir.length() > 0.05:
				hero.look_at(hero.position + m_dir.normalized(), Vector3.UP, true)
				active_monster_node.look_at(active_monster_node.position - m_dir.normalized(), Vector3.UP, true)

		# Advance combat/rest tick when hero has arrived
		_combat_timer += delta * GameState.speed_mult
		if _combat_timer >= 1.15:
			_combat_timer = 0.0
			GameState.step_combat_tick()
