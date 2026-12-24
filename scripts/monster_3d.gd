extends Node3D
class_name PAMonster3D

# ==============================================================================
# Stylized 3D Monsters matching Reference Screenshot:
# - Mushroom Axe Warrior (shroom_axe / boss_shroom) with spotted red cap & battle axe!
# - Shadow Dire Wolf (dire_wolf / boss_wolf) 4-legged spiky dark wolf!
# - Jelly Slime, Crystal Golem, and Ember Dragon Boss!
# Strict Godot 4.8 explicit typing
# ==============================================================================

var mesh_pivot: Node3D
var hp_bar_bg: MeshInstance3D
var hp_bar_fill: MeshInstance3D
var name_label: Label3D

var monster_data: Dictionary = {}
var home_pos: Vector3 = Vector3.ZERO
var _bob_t: float = 0.0
var _hit_flash: float = 0.0
var _atk_cooldown: float = 1.2

func _ready() -> void:
	mesh_pivot = Node3D.new()
	add_child(mesh_pivot)
	_bob_t = randf() * TAU
	_build_overhead_hp_bar()

func _build_overhead_hp_bar() -> void:
	name_label = Label3D.new()
	name_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	name_label.font_size = 24
	name_label.outline_size = 8
	name_label.position = Vector3(0.0, 2.25, 0.0)
	add_child(name_label)

	var bg_quad: QuadMesh = QuadMesh.new()
	bg_quad.size = Vector2(1.35, 0.15)
	hp_bar_bg = MeshInstance3D.new()
	hp_bar_bg.mesh = bg_quad
	var bg_mat: StandardMaterial3D = StandardMaterial3D.new()
	bg_mat.albedo_color = Color(0.10, 0.08, 0.08, 0.85)
	bg_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bg_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bg_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	hp_bar_bg.material_override = bg_mat
	hp_bar_bg.position = Vector3(0.0, 1.92, 0.0)
	add_child(hp_bar_bg)

	var fill_quad: QuadMesh = QuadMesh.new()
	fill_quad.size = Vector2(1.29, 0.11)
	hp_bar_fill = MeshInstance3D.new()
	hp_bar_fill.mesh = fill_quad
	var fill_mat: StandardMaterial3D = StandardMaterial3D.new()
	fill_mat.albedo_color = Color(0.95, 0.25, 0.22)
	fill_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fill_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	hp_bar_fill.material_override = fill_mat
	hp_bar_fill.position = Vector3(0.0, 1.92, 0.02)
	add_child(hp_bar_fill)

func _mat(col: Color, roughness: float = 0.48, glow: float = 0.0) -> StandardMaterial3D:
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = roughness
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = col
		m.emission_energy_multiplier = glow
	return m

func _add(mesh: Mesh, mat: Material, pos: Vector3, rot: Vector3 = Vector3.ZERO, scl: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot
	mi.scale = scl
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	mesh_pivot.add_child(mi)
	return mi

func setup(data: Dictionary, spawn_pos: Vector3) -> void:
	monster_data = data.duplicate(true)
	position = spawn_pos
	home_pos = spawn_pos

	for c in mesh_pivot.get_children():
		c.queue_free()

	var mtype: String = String(monster_data.get("type", "shroom_axe"))
	var col: Color = monster_data.get("color", Color(0.90, 0.28, 0.18))
	var is_boss: bool = bool(monster_data.get("is_boss", false))
	var s: float = 1.75 if is_boss else 1.0
	mesh_pivot.scale = Vector3.ONE * s

	var eye_mat: StandardMaterial3D = _mat(Color(0.12, 0.07, 0.05), 0.2)
	var eye_m: SphereMesh = SphereMesh.new()
	eye_m.radius = 0.065
	eye_m.height = 0.13

	if mtype == "shroom_axe" or mtype == "boss_shroom":
		# Cute Mushroom Warrior with Battle-Axe (just like the screenshot!)
		var body: CylinderMesh = CylinderMesh.new()
		body.top_radius = 0.34
		body.bottom_radius = 0.38
		body.height = 0.62
		var cream_mat: StandardMaterial3D = _mat(Color(0.98, 0.86, 0.68), 0.65)
		_add(body, cream_mat, Vector3(0.0, 0.38, 0.0))

		# Stubby Feet
		var foot: SphereMesh = SphereMesh.new()
		foot.radius = 0.13
		foot.height = 0.20
		_add(foot, _mat(Color(0.62, 0.42, 0.26)), Vector3(-0.18, 0.08, 0.08))
		_add(foot, _mat(Color(0.62, 0.42, 0.26)), Vector3(0.18, 0.08, 0.08))

		# Spotted Red/Purple Mushroom Dome Cap
		var cap: SphereMesh = SphereMesh.new()
		cap.radius = 0.62
		cap.height = 0.88
		_add(cap, _mat(col, 0.45), Vector3(0.0, 0.86, 0.0), Vector3.ZERO, Vector3(1.12, 0.78, 1.12))

		# Cream Spots on Cap
		var spot: SphereMesh = SphereMesh.new()
		spot.radius = 0.12
		spot.height = 0.20
		var spot_mat: StandardMaterial3D = _mat(Color(1.0, 0.96, 0.84), 0.5)
		_add(spot, spot_mat, Vector3(-0.32, 1.02, 0.32))
		_add(spot, spot_mat, Vector3(0.30, 0.98, 0.34))
		_add(spot, spot_mat, Vector3(0.0, 1.18, -0.18))

		# Beady Eyes
		_add(eye_m, eye_mat, Vector3(-0.14, 0.46, 0.35))
		_add(eye_m, eye_mat, Vector3(0.14, 0.46, 0.35))

		# Battle Axe held horizontally in front!
		var shaft: CylinderMesh = CylinderMesh.new()
		shaft.top_radius = 0.045
		shaft.bottom_radius = 0.045
		shaft.height = 1.28
		_add(shaft, _mat(Color(0.45, 0.24, 0.14)), Vector3(0.16, 0.40, 0.36), Vector3(0.0, 0.0, 76.0))

		var blade: PrismMesh = PrismMesh.new()
		blade.size = Vector3(0.42, 0.44, 0.08)
		var steel_mat: StandardMaterial3D = _mat(Color(0.68, 0.64, 0.74), 0.28)
		_add(blade, steel_mat, Vector3(0.68, 0.54, 0.36), Vector3(0.0, 0.0, 166.0))
		_add(blade, steel_mat, Vector3(0.68, 0.24, 0.36), Vector3(0.0, 0.0, -14.0))

	elif mtype == "dire_wolf" or mtype == "boss_wolf":
		# 4-Legged Spiky Shadow Dire Wolf (matching screenshot wolves!)
		var fur_mat: StandardMaterial3D = _mat(col, 0.70)
		var light_fur: StandardMaterial3D = _mat(col.lightened(0.22), 0.75)

		var torso: CapsuleMesh = CapsuleMesh.new()
		torso.radius = 0.32
		torso.height = 1.15
		_add(torso, fur_mat, Vector3(0.0, 0.54, 0.0), Vector3(90.0, 0.0, 0.0))

		# Spiky Mane / Ruff
		var mane: SphereMesh = SphereMesh.new()
		mane.radius = 0.40
		mane.height = 0.76
		_add(mane, light_fur, Vector3(0.0, 0.62, 0.32))

		# Wolf Head & Snout
		var head: BoxMesh = BoxMesh.new()
		head.size = Vector3(0.48, 0.44, 0.52)
		_add(head, fur_mat, Vector3(0.0, 0.76, 0.62))

		var snout: BoxMesh = BoxMesh.new()
		snout.size = Vector3(0.28, 0.22, 0.36)
		_add(snout, light_fur, Vector3(0.0, 0.68, 0.92))

		# Pointed Ears
		var ear: PrismMesh = PrismMesh.new()
		ear.size = Vector3(0.18, 0.28, 0.12)
		_add(ear, fur_mat, Vector3(-0.16, 1.06, 0.54))
		_add(ear, fur_mat, Vector3(0.16, 1.06, 0.54))

		# Glowing Fierce Eyes
		var glow_eye: StandardMaterial3D = _mat(Color(1.0, 0.85, 0.22), 0.1, 2.0)
		_add(eye_m, glow_eye, Vector3(-0.16, 0.82, 0.88))
		_add(eye_m, glow_eye, Vector3(0.16, 0.82, 0.88))

		# 4 Wolf Legs
		var leg: CylinderMesh = CylinderMesh.new()
		leg.top_radius = 0.08
		leg.bottom_radius = 0.065
		leg.height = 0.48
		for lx in [-0.20, 0.20]:
			for lz in [-0.36, 0.36]:
				_add(leg, fur_mat, Vector3(float(lx), 0.24, float(lz)))

		# Bushy Tail
		var tail: CapsuleMesh = CapsuleMesh.new()
		tail.radius = 0.13
		tail.height = 0.58
		_add(tail, light_fur, Vector3(0.0, 0.66, -0.68), Vector3(-50.0, 0.0, 0.0))

	elif mtype == "slime":
		var body: SphereMesh = SphereMesh.new()
		body.radius = 0.54
		body.height = 0.92
		_add(body, _mat(col, 0.20), Vector3(0.0, 0.42, 0.0), Vector3.ZERO, Vector3(1.15, 0.85, 1.15))
		_add(eye_m, eye_mat, Vector3(-0.18, 0.50, 0.50))
		_add(eye_m, eye_mat, Vector3(0.18, 0.50, 0.50))

	elif mtype == "golem" or mtype == "crystal_golem":
		var torso: BoxMesh = BoxMesh.new()
		torso.size = Vector3(0.92, 0.98, 0.76)
		_add(torso, _mat(col, 0.55), Vector3(0.0, 0.64, 0.0))
		var spike: SphereMesh = SphereMesh.new()
		spike.radius = 0.24
		spike.height = 0.58
		spike.radial_segments = 4
		spike.rings = 1
		var cmat: StandardMaterial3D = _mat(Color(0.45, 0.88, 1.0), 0.12, 1.8)
		_add(spike, cmat, Vector3(-0.24, 1.26, 0.0))
		_add(spike, cmat, Vector3(0.24, 1.20, -0.08))
		_add(eye_m, cmat, Vector3(-0.20, 0.80, 0.40))
		_add(eye_m, cmat, Vector3(0.20, 0.80, 0.40))
	else:
		# imp / dragon
		var body: SphereMesh = SphereMesh.new()
		body.radius = 0.56
		body.height = 1.12
		_add(body, _mat(col, 0.38), Vector3(0.0, 0.66, 0.0))
		var wing: PrismMesh = PrismMesh.new()
		wing.size = Vector3(0.76, 0.56, 0.08)
		var wmat: StandardMaterial3D = _mat(Color(0.98, 0.76, 0.18), 0.3, 0.6)
		_add(wing, wmat, Vector3(-0.68, 0.82, -0.18), Vector3(0.0, 22.0, 30.0))
		_add(wing, wmat, Vector3(0.68, 0.82, -0.18), Vector3(0.0, -22.0, -30.0))
		_add(eye_m, _mat(Color(1.0, 0.95, 0.25), 0.1, 2.0), Vector3(-0.18, 0.76, 0.52))
		_add(eye_m, _mat(Color(1.0, 0.95, 0.25), 0.1, 2.0), Vector3(0.18, 0.76, 0.52))

	var y_top: float = 3.15 if is_boss else 1.85
	hp_bar_bg.position.y = y_top
	hp_bar_fill.position.y = y_top
	name_label.position.y = y_top + 0.30
	name_label.visible = is_boss
	if is_boss:
		name_label.text = "👑 %s" % String(monster_data.get("name", "Boss"))
		name_label.modulate = Color(1.0, 0.86, 0.25)

	refresh_hp_bar()

func take_damage(dmg: int) -> bool:
	var cur_hp: int = int(monster_data.get("hp", 1))
	cur_hp = maxi(0, cur_hp - dmg)
	monster_data["hp"] = cur_hp
	_hit_flash = 0.16
	refresh_hp_bar()
	return cur_hp <= 0

func refresh_hp_bar() -> void:
	var cur_hp: float = float(monster_data.get("hp", 0))
	var max_hp_v: float = maxf(1.0, float(monster_data.get("max_hp", 1)))
	var pct: float = clampf(cur_hp / max_hp_v, 0.0, 1.0)
	hp_bar_fill.scale.x = maxf(0.001, pct)

func tick_ai(delta: float, hero_pos: Vector3, arena_half: Vector2) -> int:
	var spd: float = float(GameState.speed_mult)
	_bob_t += delta * 5.2 * spd
	mesh_pivot.position.y = absf(sin(_bob_t)) * 0.14

	if _hit_flash > 0.0:
		_hit_flash = maxf(0.0, _hit_flash - delta * spd)
		mesh_pivot.position.y += 0.18

	if GameState.is_resting:
		return 0

	var to_hero: Vector3 = hero_pos - position
	to_hero.y = 0.0
	var dist: float = to_hero.length()

	# Aggro / Chase Hero when within 6.5m, otherwise patrol gently near home_pos
	if dist < 6.8 and dist > 1.45:
		var dir: Vector3 = to_hero.normalized()
		position += dir * delta * 2.2 * spd
		position.x = clampf(position.x, -arena_half.x, arena_half.x)
		position.z = clampf(position.z, -arena_half.y, arena_half.y)
		look_at(position + dir, Vector3.UP, true)
	elif dist <= 1.45:
		if dist > 0.05:
			var fdir: Vector3 = to_hero.normalized()
			look_at(position + fdir, Vector3.UP, true)
		_atk_cooldown -= delta * spd
		if _atk_cooldown <= 0.0:
			_atk_cooldown = 1.45
			return int(monster_data.get("atk", 5))
	else:
		# Gentle idle wander
		var wander_target: Vector3 = home_pos + Vector3(sin(_bob_t * 0.25) * 1.4, 0.0, cos(_bob_t * 0.2) * 1.2)
		var wdir: Vector3 = wander_target - position
		wdir.y = 0.0
		if wdir.length() > 0.2:
			var wn: Vector3 = wdir.normalized()
			position += wn * delta * 0.9 * spd
			look_at(position + wn, Vector3.UP, true)

	return 0
