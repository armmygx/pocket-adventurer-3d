extends Node3D
class_name PAHero3D

# ==============================================================================
# Cute Anime Chibi 3D Hero with Layered Hair, Expressive Face, 3D Flapping Wings,
# Costumes, and Oversized Stylized Fantasy Weapons (Buster Greatsword, Axe, etc.)
# Strict Godot 4.8 explicit typing
# ==============================================================================

var body_pivot: Node3D
var right_arm_pivot: Node3D
var left_arm_pivot: Node3D
var left_leg: MeshInstance3D
var right_leg: MeshInstance3D
var left_wing_pivot: Node3D
var right_wing_pivot: Node3D
var ground_ring: MeshInstance3D

var _walk_time: float = 0.0
var _attack_timer: float = 0.0
var _spin_timer: float = 0.0
var _is_moving: bool = false

func _ready() -> void:
	body_pivot = Node3D.new()
	add_child(body_pivot)

	# Subtle golden hero selection ring under feet (like action RPGs!)
	var ring_mesh: TorusMesh = TorusMesh.new()
	ring_mesh.inner_radius = 0.62
	ring_mesh.outer_radius = 0.72
	ground_ring = MeshInstance3D.new()
	ground_ring.mesh = ring_mesh
	var rmat: StandardMaterial3D = StandardMaterial3D.new()
	rmat.albedo_color = Color(1.0, 0.88, 0.35, 0.65)
	rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ground_ring.material_override = rmat
	ground_ring.position = Vector3(0.0, 0.04, 0.0)
	add_child(ground_ring)

	rebuild_fashion()
	GameState.fashion_changed.connect(rebuild_fashion)

func _make_mat(col: Color, roughness: float = 0.50, emission_energy: float = 0.0) -> StandardMaterial3D:
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = roughness
	if emission_energy > 0.0:
		m.emission_enabled = true
		m.emission = col
		m.emission_energy_multiplier = emission_energy
	return m

func _add_mesh(parent: Node3D, mesh: Mesh, mat: Material, pos: Vector3, rot_deg: Vector3 = Vector3.ZERO, scl: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.scale = scl
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	parent.add_child(mi)
	return mi

func rebuild_fashion() -> void:
	for c in body_pivot.get_children():
		c.queue_free()
	left_wing_pivot = null
	right_wing_pivot = null

	var cls: Dictionary = GameState.CLASSES.get(GameState.class_id, GameState.CLASSES["novice"])
	var eq: Dictionary = GameState.equipped

	var armor_style: String = ""
	var armor_var: Variant = eq.get("armor", null)
	if typeof(armor_var) == TYPE_DICTIONARY:
		var ad: Dictionary = armor_var
		armor_style = String(ad.get("style", ""))

	var weapon_style: String = "buster_greatsword"
	var weapon_rarity: String = "uncommon"
	var weap_var: Variant = eq.get("weapon", null)
	if typeof(weap_var) == TYPE_DICTIONARY:
		var wd: Dictionary = weap_var
		weapon_style = String(wd.get("style", "buster_greatsword"))
		weapon_rarity = String(wd.get("rarity", "common"))

	var acc_style: String = ""
	var acc_var: Variant = eq.get("accessory", null)
	if typeof(acc_var) == TYPE_DICTIONARY:
		var acd: Dictionary = acc_var
		acc_style = String(acd.get("style", ""))

	var tunic_color: Color = cls["color"]
	var accent_color: Color = cls["accent"]
	var hair_color: Color = cls["hair"]

	if armor_style == "traveler_cloak":
		tunic_color = Color(0.36, 0.54, 0.28)
	elif armor_style == "slime_armor":
		tunic_color = Color(0.18, 0.68, 0.58)
		accent_color = Color(0.68, 0.96, 0.82)
	elif armor_style == "mage_robe":
		tunic_color = Color(0.42, 0.18, 0.82)
		accent_color = Color(0.99, 0.86, 0.28)
	elif armor_style == "sun_plate":
		tunic_color = Color(0.92, 0.58, 0.08)
		accent_color = Color(1.0, 0.95, 0.72)

	# Costume Override!
	if GameState.equipped_costume != "default" and GameState.COSTUMES.has(GameState.equipped_costume):
		var cdef: Dictionary = GameState.COSTUMES[GameState.equipped_costume]
		tunic_color = cdef["color"]
		accent_color = Color(1.0, 0.86, 0.32)

	# --- Chibi Boots / Legs ---
	var leg_mesh: CapsuleMesh = CapsuleMesh.new()
	leg_mesh.radius = 0.13
	leg_mesh.height = 0.40
	var boot_mat: StandardMaterial3D = _make_mat(Color(0.26, 0.17, 0.12), 0.65)
	left_leg = _add_mesh(body_pivot, leg_mesh, boot_mat, Vector3(-0.17, 0.22, 0.0))
	right_leg = _add_mesh(body_pivot, leg_mesh, boot_mat, Vector3(0.17, 0.22, 0.0))

	# --- Flared Anime Chibi Tunic / Coat ---
	var skirt: CylinderMesh = CylinderMesh.new()
	skirt.top_radius = 0.28
	skirt.bottom_radius = 0.42
	skirt.height = 0.44
	_add_mesh(body_pivot, skirt, _make_mat(tunic_color, 0.45), Vector3(0.0, 0.56, 0.0))

	var chest: CylinderMesh = CylinderMesh.new()
	chest.top_radius = 0.29
	chest.bottom_radius = 0.31
	chest.height = 0.36
	_add_mesh(body_pivot, chest, _make_mat(tunic_color.lightened(0.08), 0.42), Vector3(0.0, 0.86, 0.0))

	# White/Accent Inner Collar Ribbon & Belt Buckle
	var belt: CylinderMesh = CylinderMesh.new()
	belt.top_radius = 0.33
	belt.bottom_radius = 0.34
	belt.height = 0.10
	_add_mesh(body_pivot, belt, _make_mat(Color(0.24, 0.15, 0.10)), Vector3(0.0, 0.68, 0.0))

	var buckle: BoxMesh = BoxMesh.new()
	buckle.size = Vector3(0.16, 0.13, 0.08)
	_add_mesh(body_pivot, buckle, _make_mat(accent_color, 0.25, 0.4), Vector3(0.0, 0.68, 0.32))

	# Flowing Back Cape
	var cape: PrismMesh = PrismMesh.new()
	cape.size = Vector3(0.76, 0.78, 0.08)
	_add_mesh(body_pivot, cape, _make_mat(tunic_color.darkened(0.22), 0.6), Vector3(0.0, 0.68, -0.34), Vector3(16.0, 0.0, 180.0))

	# --- 3D Flapping Wings (from Wing Menu or Dragon Badge!) ---
	var wing_to_show: String = GameState.equipped_wing
	if wing_to_show == "none" and acc_style == "dragon_badge":
		wing_to_show = "dragon_wings"
	if wing_to_show != "none" and GameState.WINGS.has(wing_to_show):
		_build_3d_wings(wing_to_show)

	# Accessories (Scarf / Gem)
	if acc_style == "cozy_scarf":
		var scarf: TorusMesh = TorusMesh.new()
		scarf.inner_radius = 0.22
		scarf.outer_radius = 0.35
		_add_mesh(body_pivot, scarf, _make_mat(Color(0.90, 0.18, 0.20)), Vector3(0.0, 1.03, 0.0))
	elif acc_style == "gem_necklace":
		var gem: SphereMesh = SphereMesh.new()
		gem.radius = 0.11
		gem.height = 0.22
		gem.radial_segments = 4
		gem.rings = 1
		_add_mesh(body_pivot, gem, _make_mat(Color(0.22, 0.80, 1.0), 0.15, 1.8), Vector3(0.0, 0.92, 0.33))

	# --- Oversized Expressive Anime Chibi Head (matching screenshot proportions!) ---
	var head: SphereMesh = SphereMesh.new()
	head.radius = 0.48
	head.height = 0.92
	_add_mesh(body_pivot, head, _make_mat(Color(1.0, 0.89, 0.80), 0.62), Vector3(0.0, 1.44, 0.0))

	# Anime Eyes (Outer dark iris + colored pupil + bright white highlight!)
	var iris_mesh: SphereMesh = SphereMesh.new()
	iris_mesh.radius = 0.085
	iris_mesh.height = 0.19
	var iris_mat: StandardMaterial3D = _make_mat(Color(0.32, 0.18, 0.22), 0.2)
	_add_mesh(body_pivot, iris_mesh, iris_mat, Vector3(-0.17, 1.42, 0.42), Vector3.ZERO, Vector3(0.9, 1.15, 0.45))
	_add_mesh(body_pivot, iris_mesh, iris_mat, Vector3(0.17, 1.42, 0.42), Vector3.ZERO, Vector3(0.9, 1.15, 0.45))

	var shine_mesh: SphereMesh = SphereMesh.new()
	shine_mesh.radius = 0.032
	shine_mesh.height = 0.064
	var shine_mat: StandardMaterial3D = _make_mat(Color.WHITE, 0.1, 1.2)
	_add_mesh(body_pivot, shine_mesh, shine_mat, Vector3(-0.19, 1.47, 0.46))
	_add_mesh(body_pivot, shine_mesh, shine_mat, Vector3(0.15, 1.47, 0.46))

	# Rosy Blush Cheeks
	var cheek: SphereMesh = SphereMesh.new()
	cheek.radius = 0.065
	cheek.height = 0.09
	var cheek_mat: StandardMaterial3D = _make_mat(Color(1.0, 0.54, 0.62), 0.75)
	_add_mesh(body_pivot, cheek, cheek_mat, Vector3(-0.27, 1.33, 0.38), Vector3.ZERO, Vector3(1.2, 0.7, 0.5))
	_add_mesh(body_pivot, cheek, cheek_mat, Vector3(0.27, 1.33, 0.38), Vector3.ZERO, Vector3(1.2, 0.7, 0.5))

	# --- Layered 3D Anime Hair (Back dome + Bangs + Side Locks!) ---
	var hair_mat: StandardMaterial3D = _make_mat(hair_color, 0.52)
	var hair_dome: SphereMesh = SphereMesh.new()
	hair_dome.radius = 0.52
	hair_dome.height = 0.98
	_add_mesh(body_pivot, hair_dome, hair_mat, Vector3(0.0, 1.50, -0.05))

	# Front Anime Bangs (3 sculpted locks across forehead)
	var bang_mesh: PrismMesh = PrismMesh.new()
	bang_mesh.size = Vector3(0.24, 0.34, 0.16)
	_add_mesh(body_pivot, bang_mesh, hair_mat, Vector3(0.0, 1.72, 0.40), Vector3(22.0, 0.0, 180.0))
	_add_mesh(body_pivot, bang_mesh, hair_mat, Vector3(-0.22, 1.68, 0.36), Vector3(20.0, -18.0, 168.0))
	_add_mesh(body_pivot, bang_mesh, hair_mat, Vector3(0.22, 1.68, 0.36), Vector3(20.0, 18.0, -168.0))

	# Side Hair Locks framing face
	var side_lock: CapsuleMesh = CapsuleMesh.new()
	side_lock.radius = 0.11
	side_lock.height = 0.48
	_add_mesh(body_pivot, side_lock, hair_mat, Vector3(-0.44, 1.38, 0.16), Vector3(10.0, 0.0, 10.0))
	_add_mesh(body_pivot, side_lock, hair_mat, Vector3(0.44, 1.38, 0.16), Vector3(10.0, 0.0, -10.0))

	# Class Crown / Wizard Hat / Hood Accents on top of Anime Hair
	_build_class_headpiece(GameState.class_id, tunic_color, accent_color)

	# --- Left & Right Chibi Arms + Oversized Fantasy Weapon! ---
	left_arm_pivot = Node3D.new()
	left_arm_pivot.position = Vector3(-0.36, 0.92, 0.05)
	body_pivot.add_child(left_arm_pivot)

	var arm_mesh: CapsuleMesh = CapsuleMesh.new()
	arm_mesh.radius = 0.10
	arm_mesh.height = 0.36
	_add_mesh(left_arm_pivot, arm_mesh, _make_mat(tunic_color), Vector3(-0.06, -0.10, 0.08), Vector3(30.0, 0.0, 22.0))

	if GameState.class_id in ["knight", "paladin"]:
		var shield: BoxMesh = BoxMesh.new()
		shield.size = Vector3(0.12, 0.56, 0.46)
		_add_mesh(left_arm_pivot, shield, _make_mat(accent_color, 0.28, 0.3), Vector3(-0.18, -0.14, 0.20))

	right_arm_pivot = Node3D.new()
	right_arm_pivot.position = Vector3(0.38, 0.92, 0.08)
	body_pivot.add_child(right_arm_pivot)
	_add_mesh(right_arm_pivot, arm_mesh, _make_mat(tunic_color), Vector3(0.06, -0.10, 0.10), Vector3(40.0, 0.0, -22.0))

	_build_oversized_weapon(weapon_style, weapon_rarity)

func _build_3d_wings(wing_id: String) -> void:
	var wdef: Dictionary = GameState.WINGS[wing_id]
	var wcol: Color = wdef["color"]
	var wmat: StandardMaterial3D = _make_mat(wcol, 0.25, 1.3)

	left_wing_pivot = Node3D.new()
	left_wing_pivot.position = Vector3(-0.18, 0.94, -0.34)
	body_pivot.add_child(left_wing_pivot)

	right_wing_pivot = Node3D.new()
	right_wing_pivot.position = Vector3(0.18, 0.94, -0.34)
	body_pivot.add_child(right_wing_pivot)

	for i in range(3):
		var feather: PrismMesh = PrismMesh.new()
		var len_f: float = 0.85 - float(i) * 0.18
		feather.size = Vector3(len_f, 0.26, 0.07)
		var y_off: float = 0.18 - float(i) * 0.20
		var z_rot: float = 22.0 - float(i) * 16.0
		_add_mesh(left_wing_pivot, feather, wmat, Vector3(-len_f * 0.52, y_off, -0.08), Vector3(0.0, 24.0, z_rot))
		_add_mesh(right_wing_pivot, feather, wmat, Vector3(len_f * 0.52, y_off, -0.08), Vector3(0.0, -24.0, -z_rot))

func _build_class_headpiece(cid: String, primary: Color, accent: Color) -> void:
	if cid in ["mage", "archmage", "alchemist"]:
		var brim: CylinderMesh = CylinderMesh.new()
		brim.top_radius = 0.62
		brim.bottom_radius = 0.66
		brim.height = 0.07
		_add_mesh(body_pivot, brim, _make_mat(primary), Vector3(0.0, 1.86, 0.0))
		var cone: CylinderMesh = CylinderMesh.new()
		cone.top_radius = 0.03
		cone.bottom_radius = 0.40
		cone.height = 0.68
		_add_mesh(body_pivot, cone, _make_mat(primary), Vector3(0.0, 2.20, -0.05), Vector3(-12.0, 0.0, 0.0))
	elif cid in ["paladin", "knight", "berserker"]:
		var crown: TorusMesh = TorusMesh.new()
		crown.inner_radius = 0.34
		crown.outer_radius = 0.42
		_add_mesh(body_pivot, crown, _make_mat(accent, 0.22, 0.6), Vector3(0.0, 1.92, 0.04))
	elif cid == "beastmaster":
		var ear: PrismMesh = PrismMesh.new()
		ear.size = Vector3(0.24, 0.34, 0.14)
		_add_mesh(body_pivot, ear, _make_mat(accent), Vector3(-0.26, 2.02, 0.05), Vector3(0.0, 0.0, 18.0))
		_add_mesh(body_pivot, ear, _make_mat(accent), Vector3(0.26, 2.02, 0.05), Vector3(0.0, 0.0, -18.0))

func _build_oversized_weapon(style: String, rarity: String) -> void:
	var glow: float = 0.0
	if rarity == "rare":
		glow = 0.7
	elif rarity == "epic":
		glow = 1.5
	elif rarity == "legendary":
		glow = 2.6

	var rmeta: Dictionary = GameState.RARITY_META.get(rarity, GameState.RARITY_META["common"])
	var rar_col: Color = rmeta["color"]

	var holder: Node3D = Node3D.new()
	holder.position = Vector3(0.12, -0.16, 0.20)
	# Held diagonally out to the side like an anime greatsword wielder!
	holder.rotation_degrees = Vector3(58.0, -28.0, -35.0)
	right_arm_pivot.add_child(holder)

	var hilt: CylinderMesh = CylinderMesh.new()
	hilt.top_radius = 0.055
	hilt.bottom_radius = 0.055
	hilt.height = 0.48
	_add_mesh(holder, hilt, _make_mat(Color(0.28, 0.18, 0.14)), Vector3(0.0, 0.12, 0.0))

	if style == "buster_greatsword" or style == "wooden_sword":
		var is_wood: bool = (style == "wooden_sword")
		var blade_col: Color = Color(0.76, 0.52, 0.30) if is_wood else Color(0.86, 0.84, 0.92)
		var edge_col: Color = Color(0.92, 0.72, 0.45) if is_wood else (rar_col.lightened(0.25) if glow > 0.0 else Color(0.98, 0.96, 1.0))

		var guard: BoxMesh = BoxMesh.new()
		guard.size = Vector3(0.58, 0.13, 0.16)
		_add_mesh(holder, guard, _make_mat(Color(0.32, 0.36, 0.56) if not is_wood else Color(0.48, 0.30, 0.16), 0.3), Vector3(0.0, 0.36, 0.0))

		# Massive Buster Broadsword Blade (like screenshot!)
		var blade: BoxMesh = BoxMesh.new()
		blade.size = Vector3(0.36, 1.45, 0.08)
		_add_mesh(holder, blade, _make_mat(blade_col, 0.25, glow * 0.5), Vector3(0.0, 1.12, 0.0))

		var tip: PrismMesh = PrismMesh.new()
		tip.size = Vector3(0.36, 0.42, 0.08)
		_add_mesh(holder, tip, _make_mat(edge_col, 0.2, glow), Vector3(0.0, 2.04, 0.0))
	elif style == "crimson_axe":
		var shaft: CylinderMesh = CylinderMesh.new()
		shaft.top_radius = 0.06
		shaft.bottom_radius = 0.06
		shaft.height = 1.55
		_add_mesh(holder, shaft, _make_mat(Color(0.35, 0.20, 0.14)), Vector3(0.0, 0.75, 0.0))

		var axe_blade: PrismMesh = PrismMesh.new()
		axe_blade.size = Vector3(0.68, 0.65, 0.10)
		var amat: StandardMaterial3D = _make_mat(Color(0.92, 0.20, 0.18), 0.25, maxf(0.8, glow))
		_add_mesh(holder, axe_blade, amat, Vector3(0.32, 1.32, 0.0), Vector3(0.0, 0.0, -90.0))
		_add_mesh(holder, axe_blade, amat, Vector3(-0.32, 1.32, 0.0), Vector3(0.0, 0.0, 90.0))
	elif style == "crystal_staff":
		var shaft: CylinderMesh = CylinderMesh.new()
		shaft.top_radius = 0.055
		shaft.bottom_radius = 0.055
		shaft.height = 1.65
		_add_mesh(holder, shaft, _make_mat(Color(0.45, 0.28, 0.16)), Vector3(0.0, 0.80, 0.0))

		var halo: TorusMesh = TorusMesh.new()
		halo.inner_radius = 0.24
		halo.outer_radius = 0.30
		_add_mesh(holder, halo, _make_mat(Color(1.0, 0.85, 0.30), 0.2, 1.2), Vector3(0.0, 1.72, 0.0), Vector3(90.0, 0.0, 0.0))

		var orb: SphereMesh = SphereMesh.new()
		orb.radius = 0.20
		orb.height = 0.40
		orb.radial_segments = 4
		orb.rings = 1
		_add_mesh(holder, orb, _make_mat(Color(0.25, 0.82, 1.0), 0.1, maxf(1.8, glow)), Vector3(0.0, 1.72, 0.0))
	elif style == "dragon_hammer":
		var shaft: CylinderMesh = CylinderMesh.new()
		shaft.top_radius = 0.06
		shaft.bottom_radius = 0.06
		shaft.height = 1.45
		_add_mesh(holder, shaft, _make_mat(Color(0.30, 0.18, 0.12)), Vector3(0.0, 0.72, 0.0))

		var head: BoxMesh = BoxMesh.new()
		head.size = Vector3(0.86, 0.48, 0.48)
		_add_mesh(holder, head, _make_mat(Color(0.88, 0.22, 0.14), 0.28, maxf(1.0, glow)), Vector3(0.0, 1.48, 0.0))
	else:
		# wind_dagger (Oversized Twin Emerald Blade!)
		var blade: PrismMesh = PrismMesh.new()
		blade.size = Vector3(0.24, 1.15, 0.07)
		_add_mesh(holder, blade, _make_mat(Color(0.20, 0.92, 0.65), 0.2, maxf(1.0, glow)), Vector3(0.0, 0.90, 0.0))

func trigger_attack() -> void:
	_attack_timer = 0.26

func trigger_whirlwind_spin() -> void:
	_spin_timer = 0.58

func set_moving(moving: bool) -> void:
	_is_moving = moving

func _process(delta: float) -> void:
	var spd: float = float(GameState.speed_mult)
	_walk_time += delta * (11.0 if _is_moving else 3.4) * spd
	var bob: float = absf(sin(_walk_time)) * (0.14 if _is_moving else 0.035)
	body_pivot.position.y = bob
	body_pivot.rotation_degrees.x = 7.0 if _is_moving else 0.0

	if is_instance_valid(left_leg) and is_instance_valid(right_leg):
		var swing: float = sin(_walk_time) * (0.55 if _is_moving else 0.0)
		left_leg.rotation.x = swing
		right_leg.rotation.x = -swing

	# Wing Flap Animation
	if is_instance_valid(left_wing_pivot) and is_instance_valid(right_wing_pivot):
		var flap: float = sin(_walk_time * 1.3) * 18.0
		left_wing_pivot.rotation_degrees.y = flap
		right_wing_pivot.rotation_degrees.y = -flap

	# Whirlwind 360 Spin Override
	if _spin_timer > 0.0:
		_spin_timer = maxf(0.0, _spin_timer - delta * spd)
		body_pivot.rotation.y += delta * 22.0 * spd
	else:
		body_pivot.rotation.y = 0.0

	# Sweeping Greatsword Cleave Animation
	if _attack_timer > 0.0 and is_instance_valid(right_arm_pivot):
		_attack_timer = maxf(0.0, _attack_timer - delta * spd)
		var prog: float = 1.0 - (_attack_timer / 0.26)
		var arc: float = sin(prog * PI)
		right_arm_pivot.rotation_degrees.y = -arc * 125.0
		right_arm_pivot.rotation_degrees.x = arc * 45.0
		body_pivot.position.z = arc * 0.25
	elif is_instance_valid(right_arm_pivot):
		right_arm_pivot.rotation_degrees = Vector3.ZERO
		body_pivot.position.z = 0.0
