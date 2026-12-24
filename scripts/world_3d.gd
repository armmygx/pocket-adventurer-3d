extends Node3D

# ==============================================================================
# Full-Screen Lush 3D Fantasy Forest Arena & Hybrid Idle/Manual Action Combat
# Compatible with Godot 4.8 strict GDScript typing (NO built-in class_name clash!)
# ==============================================================================

signal floating_damage_spawned(world_pos: Vector3, dmg_lines: Array, is_crit: bool, is_heal: bool)

const Hero3DScript = preload("res://scripts/hero_3d.gd")
const Monster3DScript = preload("res://scripts/monster_3d.gd")
const SkillVFX = preload("res://scripts/skill_vfx_3d.gd")

const ARENA_HALF: Vector2 = Vector2(10.5, 5.8)
const MAX_FIELD_MONSTERS: int = 5
const CAMP_POS: Vector3 = Vector3(-8.8, 0.0, -3.2)

var camera_rig: Node3D
var camera: Camera3D
var sun_light: DirectionalLight3D
var world_env: WorldEnvironment
var terrain_mesh_inst: MeshInstance3D
var scenery_root: Node3D
var monsters_root: Node3D
var vfx_root: Node3D
var campfire_light: OmniLight3D

var hero: PAHero3D
var field_monsters: Array = []

var _basic_atk_cd: float = 0.0
var _auto_skill_cd: float = 0.8
var _spawn_timer: float = 0.4
var _shake_strength: float = 0.0

func _ready() -> void:
	_setup_environment_and_camera()

	scenery_root = Node3D.new()
	add_child(scenery_root)

	monsters_root = Node3D.new()
	add_child(monsters_root)

	vfx_root = Node3D.new()
	add_child(vfx_root)

	hero = Hero3DScript.new()
	hero.position = Vector3(0.0, 0.0, 0.6)
	add_child(hero)

	_build_campfire()
	_rebuild_biome(GameState.current_zone)
	_populate_initial_monsters()

	GameState.zone_changed.connect(_on_zone_changed)
	GameState.boss_wave_triggered.connect(_on_boss_wave_triggered)
	GameState.skill_cast_requested.connect(_execute_skill_3d)
	GameState.manual_attack_requested.connect(_try_manual_basic_attack)

func _setup_environment_and_camera() -> void:
	# Warm Sun Light casting dappled tree shadows onto the clearing
	sun_light = DirectionalLight3D.new()
	sun_light.rotation_degrees = Vector3(-52.0, 32.0, 0.0)
	sun_light.light_color = Color(1.0, 0.96, 0.86)
	sun_light.light_energy = 1.35
	sun_light.shadow_enabled = true
	sun_light.directional_shadow_max_distance = 45.0
	add_child(sun_light)

	world_env = WorldEnvironment.new()
	var env: Environment = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.24, 0.42, 0.18)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.72, 0.84, 0.68)
	env.ambient_light_energy = 0.78
	env.glow_enabled = true
	env.glow_intensity = 0.45
	world_env.environment = env
	add_child(world_env)

	# Elevated 3/4 Landscape Action RPG Camera (matching screenshot angle!)
	camera_rig = Node3D.new()
	add_child(camera_rig)

	camera = Camera3D.new()
	camera.position = Vector3(0.0, 11.8, 12.6)
	camera.look_at(Vector3(0.0, 0.5, -0.4), Vector3.UP)
	camera.fov = 36.0
	camera_rig.add_child(camera)

	# Ground Plane
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2(48.0, 34.0)
	plane.subdivide_width = 32
	plane.subdivide_depth = 24
	terrain_mesh_inst = MeshInstance3D.new()
	terrain_mesh_inst.mesh = plane
	add_child(terrain_mesh_inst)

func _make_painterly_ground_material(col_dark: Color, col_mid: Color, col_dirt: Color) -> StandardMaterial3D:
	var grad: Gradient = Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.36, 0.72, 1.0])
	grad.colors = PackedColorArray([
		col_dirt,
		col_dark,
		col_mid,
		col_mid.lightened(0.16)
	])

	var noise: FastNoiseLite = FastNoiseLite.new()
	noise.seed = 1337 + GameState.current_zone * 77
	noise.frequency = 0.045
	noise.fractal_octaves = 4

	var ntex: NoiseTexture2D = NoiseTexture2D.new()
	ntex.width = 512
	ntex.height = 512
	ntex.seamless = true
	ntex.color_ramp = grad
	ntex.noise = noise

	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_texture = ntex
	mat.uv1_scale = Vector3(3.5, 2.5, 1.0)
	mat.roughness = 0.92
	return mat

func _mat(col: Color, rough: float = 0.75, glow: float = 0.0) -> StandardMaterial3D:
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = col
		m.emission_energy_multiplier = glow
	return m

func _add_prop(mesh: Mesh, mat: Material, pos: Vector3, rot: Vector3 = Vector3.ZERO, scl: Vector3 = Vector3.ONE) -> void:
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot
	mi.scale = scl
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	scenery_root.add_child(mi)

func _build_campfire() -> void:
	var camp: Node3D = Node3D.new()
	camp.position = CAMP_POS
	add_child(camp)

	var log_mesh: CylinderMesh = CylinderMesh.new()
	log_mesh.top_radius = 0.10
	log_mesh.bottom_radius = 0.10
	log_mesh.height = 1.0
	var log_mat: StandardMaterial3D = _mat(Color(0.38, 0.22, 0.12))
	for a in [0.0, 60.0, 120.0]:
		var lmi: MeshInstance3D = MeshInstance3D.new()
		lmi.mesh = log_mesh
		lmi.material_override = log_mat
		lmi.position = Vector3(0.0, 0.08, 0.0)
		lmi.rotation_degrees = Vector3(90.0, float(a), 0.0)
		camp.add_child(lmi)

	var flame: SphereMesh = SphereMesh.new()
	flame.radius = 0.28
	flame.height = 0.62
	flame.radial_segments = 5
	flame.rings = 1
	var fmi: MeshInstance3D = MeshInstance3D.new()
	fmi.mesh = flame
	fmi.material_override = _mat(Color(1.0, 0.56, 0.12), 0.2, 2.4)
	fmi.position = Vector3(0.0, 0.34, 0.0)
	camp.add_child(fmi)

	campfire_light = OmniLight3D.new()
	campfire_light.light_color = Color(1.0, 0.68, 0.28)
	campfire_light.light_energy = 2.0
	campfire_light.omni_range = 6.5
	campfire_light.position = Vector3(0.0, 0.9, 0.0)
	camp.add_child(campfire_light)

func _rebuild_biome(zone_idx: int) -> void:
	for c in scenery_root.get_children():
		c.queue_free()

	var z_clamped: int = clampi(zone_idx, 0, GameState.ZONES.size() - 1)
	var z_def: Dictionary = GameState.ZONES[z_clamped]
	var ga: Color = z_def["ground_a"]
	var gb: Color = z_def["ground_b"]
	var gd: Color = z_def["dirt"]
	terrain_mesh_inst.material_override = _make_painterly_ground_material(ga, gb, gd)

	# Upper & Side Forest Edge Trees (framing the clearing like the screenshot!)
	var tree_positions: Array = [
		Vector3(-13.0, 0.0, -7.8), Vector3(-9.2, 0.0, -8.4), Vector3(-5.0, 0.0, -8.0),
		Vector3(-0.8, 0.0, -8.6), Vector3(3.8, 0.0, -8.2), Vector3(8.2, 0.0, -8.5),
		Vector3(12.6, 0.0, -7.8), Vector3(-13.8, 0.0, -3.2), Vector3(13.8, 0.0, -3.0),
		Vector3(-14.2, 0.0, 2.2), Vector3(14.2, 0.0, 2.4),
	]
	for tp_var in tree_positions:
		var tp: Vector3 = tp_var
		if z_clamped == 0 or z_clamped == 1:
			var leaf_c: Color = Color(0.24, 0.62, 0.22) if z_clamped == 0 else Color(0.18, 0.56, 0.48)
			_spawn_forest_tree(tp, leaf_c)
		elif z_clamped == 2:
			_spawn_ruin_pillar_and_crystal(tp)
		else:
			_spawn_volcanic_spire(tp)

	# Lush Ground Details: Grass Tufts, Mossy Rocks, Red Mini Mushrooms & Flowers!
	var grass_mat: StandardMaterial3D = _mat(gb.lightened(0.18), 0.8)
	var blade_mesh: PrismMesh = PrismMesh.new()
	blade_mesh.size = Vector3(0.24, 0.48, 0.08)

	for i in range(38):
		var gx: float = randf_range(-12.0, 12.0)
		var gz: float = randf_range(-6.8, 6.4)
		for b in range(3):
			var off: Vector3 = Vector3(float(b - 1) * 0.14, 0.22, randf_range(-0.1, 0.1))
			_add_prop(blade_mesh, grass_mat, Vector3(gx, 0.0, gz) + off, Vector3(0.0, randf() * 180.0, float(b - 1) * 14.0))

	# Mossy Boulders & Tiny Red Forest Mushrooms
	var rock_mat: StandardMaterial3D = _mat(Color(0.46, 0.48, 0.44), 0.9)
	var rock_mesh: SphereMesh = SphereMesh.new()
	rock_mesh.radius = 0.55
	rock_mesh.height = 0.78
	rock_mesh.radial_segments = 7
	rock_mesh.rings = 3
	for rp_var in [Vector3(-6.8, 0.2, -5.8), Vector3(6.5, 0.2, -6.2), Vector3(10.8, 0.2, 4.8), Vector3(-10.5, 0.2, 4.6)]:
		var rp: Vector3 = rp_var
		_add_prop(rock_mesh, rock_mat, rp, Vector3(0.0, randf() * 90.0, 0.0), Vector3(1.3, 0.8, 1.1))
		_spawn_tiny_prop_mushrooms(rp + Vector3(0.75, -0.2, 0.35))

func _spawn_forest_tree(pos: Vector3, leaf_col: Color) -> void:
	var trunk: CylinderMesh = CylinderMesh.new()
	trunk.top_radius = 0.34
	trunk.bottom_radius = 0.56
	trunk.height = 3.4
	_add_prop(trunk, _mat(Color(0.44, 0.30, 0.18), 0.88), pos + Vector3(0.0, 1.7, 0.0))

	var canopy: SphereMesh = SphereMesh.new()
	canopy.radius = 1.65
	canopy.height = 2.6
	_add_prop(canopy, _mat(leaf_col, 0.78), pos + Vector3(0.0, 3.8, 0.0))
	_add_prop(canopy, _mat(leaf_col.lightened(0.12), 0.78), pos + Vector3(0.85, 3.2, 0.45), Vector3.ZERO, Vector3(0.72, 0.72, 0.72))

func _spawn_tiny_prop_mushrooms(pos: Vector3) -> void:
	var stem: CylinderMesh = CylinderMesh.new()
	stem.top_radius = 0.05
	stem.bottom_radius = 0.06
	stem.height = 0.26
	var cap: SphereMesh = SphereMesh.new()
	cap.radius = 0.16
	cap.height = 0.22
	var cmat: StandardMaterial3D = _mat(Color(0.95, 0.26, 0.16), 0.45, 0.25)
	_add_prop(stem, _mat(Color(0.98, 0.92, 0.80)), pos + Vector3(0.0, 0.13, 0.0))
	_add_prop(cap, cmat, pos + Vector3(0.0, 0.28, 0.0))

func _spawn_ruin_pillar_and_crystal(pos: Vector3) -> void:
	var col_m: CylinderMesh = CylinderMesh.new()
	col_m.top_radius = 0.48
	col_m.bottom_radius = 0.54
	col_m.height = 2.8
	_add_prop(col_m, _mat(Color(0.68, 0.70, 0.74), 0.85), pos + Vector3(0.0, 1.4, 0.0))

	var crys: SphereMesh = SphereMesh.new()
	crys.radius = 0.58
	crys.height = 1.6
	crys.radial_segments = 4
	crys.rings = 1
	_add_prop(crys, _mat(Color(0.28, 0.78, 1.0), 0.15, 1.6), pos + Vector3(0.85, 0.8, 0.4), Vector3(12.0, 25.0, -10.0))

func _spawn_volcanic_spire(pos: Vector3) -> void:
	var spire: CylinderMesh = CylinderMesh.new()
	spire.top_radius = 0.22
	spire.bottom_radius = 1.05
	spire.height = 3.4
	_add_prop(spire, _mat(Color(0.32, 0.20, 0.18), 0.9), pos + Vector3(0.0, 1.7, 0.0))
	var lava: SphereMesh = SphereMesh.new()
	lava.radius = 0.35
	lava.height = 0.55
	lava.radial_segments = 5
	lava.rings = 1
	_add_prop(lava, _mat(Color(1.0, 0.42, 0.08), 0.2, 2.2), pos + Vector3(0.7, 0.25, 0.5))

# --- Multi-Monster Spawning ---
func _populate_initial_monsters() -> void:
	_clear_all_monsters()
	for i in range(MAX_FIELD_MONSTERS):
		_spawn_one_monster(false)

func _clear_all_monsters() -> void:
	for m in field_monsters:
		if is_instance_valid(m):
			m.queue_free()
	field_monsters.clear()

func _spawn_one_monster(is_boss: bool) -> void:
	var m_node: PAMonster3D = Monster3DScript.new()
	monsters_root.add_child(m_node)
	var m_data: Dictionary = GameState.make_monster_instance_data(is_boss)

	var spos: Vector3 = Vector3(2.8, 0.0, 0.0)
	if not is_boss:
		for _attempt in range(6):
			var rx: float = randf_range(-ARENA_HALF.x + 1.2, ARENA_HALF.x - 1.2)
			var rz: float = randf_range(-ARENA_HALF.y + 1.0, ARENA_HALF.y - 1.0)
			var cand: Vector3 = Vector3(rx, 0.0, rz)
			if cand.distance_to(hero.position) > 2.8:
				spos = cand
				break

	m_node.setup(m_data, spos)
	field_monsters.append(m_node)

func _on_zone_changed(zone_idx: int) -> void:
	_rebuild_biome(zone_idx)
	_populate_initial_monsters()

func _on_boss_wave_triggered() -> void:
	_spawn_one_monster(true)
	_shake_strength = 0.28

# --- Keyboard + Virtual Joystick Input ---
func _get_combined_manual_input() -> Vector2:
	var joy: Vector2 = GameState.manual_move_vector
	if joy.length() > 0.08:
		return joy.limit_length(1.0)

	var kb: Vector2 = Vector2.ZERO
	if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT):
		kb.x -= 1.0
	if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT):
		kb.x += 1.0
	if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP):
		kb.y -= 1.0
	if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN):
		kb.y += 1.0
	if kb.length() > 0.05:
		return kb.normalized()
	return Vector2.ZERO

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var ke: InputEventKey = event
		if ke.keycode == KEY_1:
			GameState.request_cast_skill(0)
		elif ke.keycode == KEY_2:
			GameState.request_cast_skill(1)
		elif ke.keycode == KEY_3:
			GameState.request_cast_skill(2)
		elif ke.keycode == KEY_4:
			GameState.request_cast_skill(3)
		elif ke.keycode == KEY_5:
			GameState.request_cast_skill(4)
		elif ke.keycode == KEY_6:
			GameState.request_cast_skill(5)
		elif ke.keycode == KEY_SPACE:
			_try_manual_basic_attack()

func _process(delta: float) -> void:
	var spd: float = float(GameState.speed_mult)
	var dt: float = delta * spd

	if is_instance_valid(campfire_light):
		campfire_light.light_energy = 1.8 + sin(float(Time.get_ticks_msec()) * 0.01) * 0.35

	_basic_atk_cd = maxf(0.0, _basic_atk_cd - dt)
	_auto_skill_cd = maxf(0.0, _auto_skill_cd - dt)

	# Maintain monster pack on battlefield
	_clean_invalid_monsters()
	if not GameState.is_boss_wave and field_monsters.size() < MAX_FIELD_MONSTERS:
		_spawn_timer -= dt
		if _spawn_timer <= 0.0:
			_spawn_timer = 0.65
			_spawn_one_monster(false)

	# --- Hero Movement: Manual Joystick/WASD overrides Idle Auto-Hunt seamlessly! ---
	var manual_vec: Vector2 = _get_combined_manual_input()
	var st: Dictionary = GameState.compute_stats()
	var move_speed: float = 5.4 * (1.0 + float(st["spd_pct"]) / 100.0)

	if manual_vec.length() > 0.05:
		if GameState.is_resting:
			GameState.is_resting = false
		hero.set_moving(true)
		var dir3: Vector3 = Vector3(manual_vec.x, 0.0, manual_vec.y)
		hero.position += dir3 * move_speed * dt
		_clamp_hero_to_arena()
		hero.look_at(hero.position + dir3.normalized(), Vector3.UP, true)

		# Auto-swing while steering near enemies if auto_hunt is enabled
		var near_m: PAMonster3D = _find_nearest_monster(hero.position, 2.5)
		if near_m != null and GameState.auto_hunt and _basic_atk_cd <= 0.0:
			_perform_basic_cleave(near_m)
	elif GameState.is_resting:
		var to_camp: Vector3 = (CAMP_POS + Vector3(1.1, 0.0, 0.6)) - hero.position
		to_camp.y = 0.0
		if to_camp.length() > 0.25:
			hero.set_moving(true)
			hero.position += to_camp.normalized() * move_speed * dt
			hero.look_at(hero.position + to_camp.normalized(), Vector3.UP, true)
		else:
			hero.set_moving(false)
	elif GameState.auto_hunt:
		# Idle Auto-Hunt AI: Chase nearest monster (prioritize Boss!) and attack!
		var target_m: PAMonster3D = _find_priority_target()
		if target_m != null:
			var to_m: Vector3 = target_m.position - hero.position
			to_m.y = 0.0
			var dist_m: float = to_m.length()
			if dist_m > 1.85:
				hero.set_moving(true)
				var step_dir: Vector3 = to_m.normalized()
				hero.position += step_dir * move_speed * dt
				_clamp_hero_to_arena()
				hero.look_at(hero.position + step_dir, Vector3.UP, true)
			else:
				hero.set_moving(false)
				if dist_m > 0.05:
					hero.look_at(hero.position + to_m.normalized(), Vector3.UP, true)
				if _basic_atk_cd <= 0.0:
					_perform_basic_cleave(target_m)
		else:
			hero.set_moving(false)
	else:
		hero.set_moving(false)

	# Auto-Skill Trigger when Auto Skill is ON and monsters are in range
	if GameState.auto_skill and not GameState.is_resting and _auto_skill_cd <= 0.0:
		var skill_target: PAMonster3D = _find_nearest_monster(hero.position, 5.5)
		if skill_target != null:
			for slot_i in [5, 4, 3, 2, 1, 0]:
				if GameState.can_cast_skill(int(slot_i)):
					if int(slot_i) == 3 and float(GameState.hp) > float(st["max_hp"]) * 0.78:
						continue
					if GameState.request_cast_skill(int(slot_i)):
						_auto_skill_cd = 1.05
						break

	# Tick all field monsters AI & counter-attacks
	for m_var in field_monsters.duplicate():
		var m_node: PAMonster3D = m_var
		if is_instance_valid(m_node):
			var mon_atk_hit: int = m_node.tick_ai(delta, hero.position, ARENA_HALF)
			if mon_atk_hit > 0:
				var taken: int = GameState.apply_monster_hit_to_hero(mon_atk_hit)
				if taken > 0:
					floating_damage_spawned.emit(hero.position + Vector3(0.0, 2.1, 0.0), ["-%d" % taken], false, false)

	# Smooth Camera Follow + Action Screen Shake
	var cam_target: Vector3 = Vector3(
		clampf(hero.position.x * 0.55, -4.5, 4.5),
		0.0,
		clampf(hero.position.z * 0.45, -2.5, 2.5)
	)
	camera_rig.position = camera_rig.position.lerp(cam_target, minf(1.0, delta * 5.5))
	if _shake_strength > 0.005:
		_shake_strength = maxf(0.0, _shake_strength - delta * 1.4)
		camera_rig.position += Vector3(
			randf_range(-_shake_strength, _shake_strength),
			0.0,
			randf_range(-_shake_strength, _shake_strength)
		)

func _clamp_hero_to_arena() -> void:
	hero.position.x = clampf(hero.position.x, -ARENA_HALF.x, ARENA_HALF.x)
	hero.position.z = clampf(hero.position.z, -ARENA_HALF.y, ARENA_HALF.y)

func _clean_invalid_monsters() -> void:
	var alive: Array = []
	for m in field_monsters:
		if is_instance_valid(m):
			alive.append(m)
	field_monsters = alive

func _find_priority_target() -> PAMonster3D:
	for m_var in field_monsters:
		var m: PAMonster3D = m_var
		if is_instance_valid(m) and bool(m.monster_data.get("is_boss", false)):
			return m
	return _find_nearest_monster(hero.position, 99.0)

func _find_nearest_monster(origin: Vector3, max_dist: float) -> PAMonster3D:
	var best: PAMonster3D = null
	var best_d: float = max_dist
	for m_var in field_monsters:
		var m: PAMonster3D = m_var
		if not is_instance_valid(m):
			continue
		var d: float = origin.distance_to(m.position)
		if d < best_d:
			best_d = d
			best = m
	return best

func _try_manual_basic_attack() -> void:
	if _basic_atk_cd > 0.0:
		return
	if GameState.is_resting:
		GameState.is_resting = false
	var nearest: PAMonster3D = _find_nearest_monster(hero.position, 3.2)
	_perform_basic_cleave(nearest)

func _perform_basic_cleave(primary_target: PAMonster3D) -> void:
	var st: Dictionary = GameState.compute_stats()
	var atk_interval: float = 0.68 / (1.0 + float(st["spd_pct"]) / 100.0)
	_basic_atk_cd = maxf(0.28, atk_interval)

	if primary_target != null and is_instance_valid(primary_target):
		var dir: Vector3 = primary_target.position - hero.position
		dir.y = 0.0
		if dir.length() > 0.05:
			hero.look_at(hero.position + dir.normalized(), Vector3.UP, true)

	hero.trigger_attack()
	var cls: Dictionary = GameState.CLASSES.get(GameState.class_id, GameState.CLASSES["novice"])
	SkillVFX.spawn_basic_slash(vfx_root, hero.position, hero.rotation.y, cls["accent"])

	# Cleave up to 3 nearby enemies within 2.9m!
	var hit_count: int = 0
	for m_var in field_monsters.duplicate():
		var m: PAMonster3D = m_var
		if not is_instance_valid(m):
			continue
		if hero.position.distance_to(m.position) <= 2.95:
			_damage_monster_multi_hit(m, 2, 0.72, false)
			hit_count += 1
			if hit_count >= 3:
				break

# --- 3D Active Skill Execution (Manual Button OR Auto-Skill) ---
func _execute_skill_3d(sid: String, sk: Dictionary) -> void:
	var radius: float = float(sk.get("radius", 5.2))
	var hits: int = int(sk.get("hits", 3))
	var mult: float = GameState.get_skill_damage_mult(sk)
	var force_crit: bool = bool(sk.get("force_crit", false))

	var nearest: PAMonster3D = _find_nearest_monster(hero.position, radius + 2.0)
	var center: Vector3 = nearest.position if nearest != null else (hero.position + Vector3(2.0, 0.0, 0.0))

	if nearest != null:
		var look_d: Vector3 = center - hero.position
		look_d.y = 0.0
		if look_d.length() > 0.05:
			hero.look_at(hero.position + look_d.normalized(), Vector3.UP, true)

	if sid == "x_slash":
		hero.trigger_attack()
		SkillVFX.spawn_x_slash(vfx_root, center)
		_shake_strength = 0.22
	elif sid == "whirlwind":
		hero.trigger_whirlwind_spin()
		SkillVFX.spawn_whirlwind(vfx_root, hero)
		center = hero.position
		_shake_strength = 0.16
	elif sid == "meteor":
		hero.trigger_attack()
		SkillVFX.spawn_meteor_storm(vfx_root, center)
		_shake_strength = 0.26
	elif sid == "holy_light":
		SkillVFX.spawn_holy_pillar(vfx_root, hero.position)
		center = hero.position
		var st: Dictionary = GameState.compute_stats()
		var heal_val: int = int(round(float(st["max_hp"]) * 0.35))
		floating_damage_spawned.emit(hero.position + Vector3(0.0, 2.3, 0.0), ["+%s HP" % GameState.format_num(float(heal_val))], false, true)
	elif sid == "shadow_dash":
		var old_pos: Vector3 = hero.position
		if nearest != null:
			var dash_dest: Vector3 = center + Vector3(randf_range(-0.8, 0.8), 0.0, randf_range(-0.6, 0.6))
			hero.position = Vector3(
				clampf(dash_dest.x, -ARENA_HALF.x, ARENA_HALF.x),
				0.0,
				clampf(dash_dest.z, -ARENA_HALF.y, ARENA_HALF.y)
			)
		SkillVFX.spawn_shadow_lightning(vfx_root, old_pos, hero.position)
		hero.trigger_attack()
		center = hero.position
		_shake_strength = 0.20
	elif sid == "starlight_ult":
		hero.trigger_whirlwind_spin()
		SkillVFX.spawn_starlight_ultimate(vfx_root, hero.position)
		center = hero.position
		_shake_strength = 0.34

	# Apply multi-hit AoE damage & stacked floating numbers to all monsters in radius!
	for m_var in field_monsters.duplicate():
		var m: PAMonster3D = m_var
		if not is_instance_valid(m):
			continue
		if center.distance_to(m.position) <= radius:
			_damage_monster_multi_hit(m, hits, mult, force_crit)

func _damage_monster_multi_hit(m: PAMonster3D, hits: int, mult_per_hit: float, force_crit: bool) -> void:
	if not is_instance_valid(m):
		return
	var lines: Array = []
	var any_crit: bool = false
	var total_dmg: int = 0
	for _i in range(hits):
		var roll: Dictionary = GameState.roll_hero_damage(mult_per_hit, force_crit)
		var d: int = int(roll["dmg"])
		total_dmg += d
		if bool(roll["is_crit"]):
			any_crit = true
		lines.append(GameState.format_num(float(d)))

	var m_pos: Vector3 = m.position + Vector3(0.0, 2.2, 0.0)
	floating_damage_spawned.emit(m_pos, lines, any_crit, false)

	var died: bool = m.take_damage(total_dmg)
	if died:
		var dead_data: Dictionary = m.monster_data.duplicate(true)
		var dead_pos: Vector3 = m.position
		SkillVFX.spawn_coin_burst(vfx_root, dead_pos)
		field_monsters.erase(m)
		m.queue_free()
		GameState.register_monster_kill(dead_data)
