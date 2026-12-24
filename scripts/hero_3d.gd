extends Node3D
class_name Hero3D

# Stylized Chibi 3D Hero with real-time 3D Equipment Fashion & Class Headgear

var body_pivot: Node3D
var right_hand: Node3D
var left_leg: MeshInstance3D
var right_leg: MeshInstance3D
var overhead_label: Label3D

var _walk_time := 0.0
var _attack_timer := 0.0
var _is_moving := false

func _ready() -> void:
	body_pivot = Node3D.new()
	add_child(body_pivot)

	overhead_label = Label3D.new()
	overhead_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	overhead_label.font_size = 28
	overhead_label.outline_size = 8
	overhead_label.modulate = Color(1.0, 0.96, 0.65)
	overhead_label.position = Vector3(0, 2.35, 0)
	add_child(overhead_label)

	rebuild_fashion()
	GameState.fashion_changed.connect(rebuild_fashion)
	GameState.state_changed.connect(_update_label)
	_update_label()

func _make_mat(col: Color, roughness := 0.55, emission_energy := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = roughness
	if emission_energy > 0.0:
		m.emission_enabled = true
		m.emission = col
		m.emission_energy_multiplier = emission_energy
	return m

func _add_mesh(parent: Node3D, mesh: Mesh, mat: Material, pos: Vector3, rot_deg := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	parent.add_child(mi)
	return mi

func rebuild_fashion() -> void:
	for c in body_pivot.get_children():
		c.queue_free()

	var cls: Dictionary = GameState.CLASSES[GameState.class_id]
	var eq: Dictionary = GameState.equipped
	var armor_style: String = eq["armor"]["style"] if eq["armor"] != null else ""
	var weapon_style: String = eq["weapon"]["style"] if eq["weapon"] != null else "wooden_sword"
	var weapon_rarity: String = eq["weapon"]["rarity"] if eq["weapon"] != null else "common"
	var acc_style: String = eq["accessory"]["style"] if eq["accessory"] != null else ""

	var tunic_color: Color = cls["color"]
	var accent_color: Color = cls["accent"]
	if armor_style == "traveler_cloak":
		tunic_color = Color(0.42, 0.56, 0.31)
	elif armor_style == "slime_armor":
		tunic_color = Color(0.22, 0.70, 0.67)
		accent_color = Color(0.65, 0.95, 0.82)
	elif armor_style == "mage_robe":
		tunic_color = Color(0.43, 0.16, 0.85)
		accent_color = Color(0.99, 0.88, 0.28)
	elif armor_style == "sun_plate":
		tunic_color = Color(0.96, 0.62, 0.04)
		accent_color = Color(0.99, 0.95, 0.78)

	# Legs / Boots
	var leg_mesh := CapsuleMesh.new()
	leg_mesh.radius = 0.14
	leg_mesh.height = 0.42
	var boot_mat := _make_mat(Color(0.36, 0.22, 0.13), 0.7)
	left_leg = _add_mesh(body_pivot, leg_mesh, boot_mat, Vector3(-0.18, 0.24, 0))
	right_leg = _add_mesh(body_pivot, leg_mesh, boot_mat, Vector3(0.18, 0.24, 0))

	# Torso / Armor
	var torso := CylinderMesh.new()
	torso.top_radius = 0.32
	torso.bottom_radius = 0.38
	torso.height = 0.68
	_add_mesh(body_pivot, torso, _make_mat(tunic_color, 0.45), Vector3(0, 0.74, 0))

	# Belt
	var belt := CylinderMesh.new()
	belt.top_radius = 0.37
	belt.bottom_radius = 0.38
	belt.height = 0.12
	_add_mesh(body_pivot, belt, _make_mat(Color(0.29, 0.18, 0.11)), Vector3(0, 0.58, 0))

	# Shoulder Pads for Sun Plate or Knights
	if armor_style == "sun_plate" or GameState.class_id in ["knight", "paladin", "berserker"]:
		var pad := SphereMesh.new()
		pad.radius = 0.18
		_add_mesh(body_pivot, pad, _make_mat(accent_color, 0.3), Vector3(-0.42, 0.96, 0))
		_add_mesh(body_pivot, pad, _make_mat(accent_color, 0.3), Vector3(0.42, 0.96, 0))

	# Back Cape
	var cape := BoxMesh.new()
	cape.size = Vector3(0.66, 0.68, 0.08)
	_add_mesh(body_pivot, cape, _make_mat(tunic_color.darkened(0.2)), Vector3(0, 0.74, -0.34), Vector3(12, 0, 0))

	# Accessory Fashion: Cozy Scarf / Gem Necklace / Dragon Wings!
	if acc_style == "cozy_scarf":
		var scarf := TorusMesh.new()
		scarf.inner_radius = 0.24
		scarf.outer_radius = 0.38
		_add_mesh(body_pivot, scarf, _make_mat(Color(0.92, 0.24, 0.24)), Vector3(0, 1.07, 0))
	elif acc_style == "gem_necklace":
		var gem := SphereMesh.new()
		gem.radius = 0.13
		gem.height = 0.26
		gem.radial_segments = 4
		gem.rings = 1
		_add_mesh(body_pivot, gem, _make_mat(Color(0.22, 0.74, 0.97), 0.15, 1.6), Vector3(0, 0.94, 0.37))
	elif acc_style == "dragon_badge":
		var wing := PrismMesh.new()
		wing.size = Vector3(0.65, 0.55, 0.08)
		var wmat := _make_mat(Color(0.96, 0.68, 0.08), 0.3, 0.6)
		_add_mesh(body_pivot, wing, wmat, Vector3(-0.48, 0.92, -0.40), Vector3(0, 22, 28))
		_add_mesh(body_pivot, wing, wmat, Vector3(0.48, 0.92, -0.40), Vector3(0, -22, -28))

	# Chibi Head
	var head := SphereMesh.new()
	head.radius = 0.42
	_add_mesh(body_pivot, head, _make_mat(Color(1.0, 0.89, 0.77), 0.65), Vector3(0, 1.42, 0))

	# Eyes & Rosy Cheeks (facing +Z)
	var eye := SphereMesh.new()
	eye.radius = 0.065
	var eye_mat := _make_mat(Color(0.16, 0.10, 0.08), 0.2)
	_add_mesh(body_pivot, eye, eye_mat, Vector3(-0.15, 1.44, 0.38))
	_add_mesh(body_pivot, eye, eye_mat, Vector3(0.15, 1.44, 0.38))

	var cheek := SphereMesh.new()
	cheek.radius = 0.055
	var cheek_mat := _make_mat(Color(1.0, 0.56, 0.65), 0.8)
	_add_mesh(body_pivot, cheek, cheek_mat, Vector3(-0.24, 1.35, 0.34))
	_add_mesh(body_pivot, cheek, cheek_mat, Vector3(0.24, 1.35, 0.34))

	# Class 3D Headgear
	_build_headgear(GameState.class_id, cls["color"], cls["accent"])

	# Right Hand Weapon Anchor (Dynamic 3D Weapon!)
	right_hand = Node3D.new()
	right_hand.position = Vector3(0.48, 0.82, 0.14)
	body_pivot.add_child(right_hand)
	_build_weapon_3d(weapon_style, weapon_rarity)

	# Left Hand Shield for Knight/Paladin
	if GameState.class_id in ["knight", "paladin"]:
		var shield := BoxMesh.new()
		shield.size = Vector3(0.12, 0.52, 0.44)
		_add_mesh(body_pivot, shield, _make_mat(accent_color, 0.3), Vector3(-0.50, 0.78, 0.16))

func _build_headgear(cid: String, primary: Color, accent: Color) -> void:
	if cid in ["mage", "archmage", "alchemist"]:
		var brim := CylinderMesh.new()
		brim.top_radius = 0.58
		brim.bottom_radius = 0.60
		brim.height = 0.08
		_add_mesh(body_pivot, brim, _make_mat(primary), Vector3(0, 1.72, 0))
		var cone := CylinderMesh.new()
		cone.top_radius = 0.03
		cone.bottom_radius = 0.38
		cone.height = 0.68
		_add_mesh(body_pivot, cone, _make_mat(primary), Vector3(0, 2.06, -0.04), Vector3(-10, 0, 0))
		var orb := SphereMesh.new()
		orb.radius = 0.09
		_add_mesh(body_pivot, orb, _make_mat(accent, 0.2, 1.8), Vector3(0, 2.38, -0.10))
	elif cid in ["knight", "paladin", "berserker"]:
		var helm := SphereMesh.new()
		helm.radius = 0.45
		_add_mesh(body_pivot, helm, _make_mat(accent, 0.28), Vector3(0, 1.48, -0.02))
		var plume := BoxMesh.new()
		plume.size = Vector3(0.12, 0.34, 0.46)
		_add_mesh(body_pivot, plume, _make_mat(primary), Vector3(0, 1.96, -0.06))
	elif cid in ["rogue", "assassin", "beastmaster"]:
		var hood := SphereMesh.new()
		hood.radius = 0.45
		_add_mesh(body_pivot, hood, _make_mat(primary), Vector3(0, 1.48, -0.04))
		if cid == "beastmaster":
			var ear := PrismMesh.new()
			ear.size = Vector3(0.22, 0.32, 0.14)
			_add_mesh(body_pivot, ear, _make_mat(accent), Vector3(-0.24, 1.94, 0), Vector3(0, 0, 18))
			_add_mesh(body_pivot, ear, _make_mat(accent), Vector3(0.24, 1.94, 0), Vector3(0, 0, -18))
	else:
		# Novice cozy headband
		var band := TorusMesh.new()
		band.inner_radius = 0.36
		band.outer_radius = 0.44
		_add_mesh(body_pivot, band, _make_mat(accent), Vector3(0, 1.60, 0))

func _build_weapon_3d(style: String, rarity: String) -> void:
	var glow := 0.0
	if rarity == "rare":
		glow = 0.7
	elif rarity == "epic":
		glow = 1.4
	elif rarity == "legendary":
		glow = 2.4

	var grip := CylinderMesh.new()
	grip.top_radius = 0.045
	grip.bottom_radius = 0.045
	grip.height = 0.34
	_add_mesh(right_hand, grip, _make_mat(Color(0.36, 0.22, 0.12)), Vector3(0, 0, 0.12), Vector3(70, 0, 0))

	if style == "crystal_staff":
		var shaft := CylinderMesh.new()
		shaft.top_radius = 0.05
		shaft.bottom_radius = 0.05
		shaft.height = 1.25
		_add_mesh(right_hand, shaft, _make_mat(Color(0.45, 0.28, 0.15)), Vector3(0, 0.35, 0.18), Vector3(18, 0, 0))
		var crystal := SphereMesh.new()
		crystal.radius = 0.22
		crystal.height = 0.44
		crystal.radial_segments = 4
		crystal.rings = 1
		_add_mesh(right_hand, crystal, _make_mat(Color(0.22, 0.78, 1.0), 0.15, max(1.6, glow)), Vector3(0, 1.02, 0.38))
	elif style == "dragon_hammer":
		var shaft := CylinderMesh.new()
		shaft.top_radius = 0.055
		shaft.bottom_radius = 0.055
		shaft.height = 0.95
		_add_mesh(right_hand, shaft, _make_mat(Color(0.32, 0.20, 0.12)), Vector3(0, 0.25, 0.18), Vector3(24, 0, 0))
		var head := BoxMesh.new()
		head.size = Vector3(0.34, 0.34, 0.56)
		_add_mesh(right_hand, head, _make_mat(Color(0.88, 0.18, 0.18), 0.3, max(0.8, glow)), Vector3(0, 0.72, 0.38), Vector3(24, 0, 0))
	elif style == "wind_dagger":
		var blade := PrismMesh.new()
		blade.size = Vector3(0.14, 0.62, 0.06)
		_add_mesh(right_hand, blade, _make_mat(Color(0.20, 0.85, 0.62), 0.2, max(0.5, glow)), Vector3(0, 0.22, 0.38), Vector3(72, 0, 0))
	elif style == "silver_sword":
		var guard := BoxMesh.new()
		guard.size = Vector3(0.38, 0.08, 0.10)
		_add_mesh(right_hand, guard, _make_mat(Color(0.96, 0.72, 0.12), 0.25), Vector3(0, 0.14, 0.24), Vector3(25, 0, 0))
		var blade := BoxMesh.new()
		blade.size = Vector3(0.14, 0.92, 0.05)
		_add_mesh(right_hand, blade, _make_mat(Color(0.88, 0.93, 0.98), 0.2, glow), Vector3(0, 0.58, 0.44), Vector3(25, 0, 0))
	else:
		# wooden_sword
		var guard := BoxMesh.new()
		guard.size = Vector3(0.32, 0.08, 0.09)
		_add_mesh(right_hand, guard, _make_mat(Color(0.55, 0.34, 0.16)), Vector3(0, 0.14, 0.22), Vector3(25, 0, 0))
		var blade := BoxMesh.new()
		blade.size = Vector3(0.13, 0.78, 0.06)
		_add_mesh(right_hand, blade, _make_mat(Color(0.76, 0.54, 0.34), 0.7, glow), Vector3(0, 0.52, 0.38), Vector3(25, 0, 0))

func trigger_attack() -> void:
	_attack_timer = 0.28

func set_moving(moving: bool) -> void:
	_is_moving = moving

func _update_label() -> void:
	var st := GameState.compute_stats()
	overhead_label.text = "%s Lv.%d\nHP %d/%d" % [GameState.hero_name, GameState.level, GameState.hp, st["max_hp"]]

func _process(delta: float) -> void:
	_walk_time += delta * (9.5 if _is_moving else 3.2)
	var bob: float = absf(sin(_walk_time)) * (0.14 if _is_moving else 0.04)
	body_pivot.position.y = bob

	if is_instance_valid(left_leg) and is_instance_valid(right_leg):
		var swing := sin(_walk_time) * (0.45 if _is_moving else 0.0)
		left_leg.rotation.x = swing
		right_leg.rotation.x = -swing

	if _attack_timer > 0.0 and is_instance_valid(right_hand):
		_attack_timer = max(0.0, _attack_timer - delta)
		var t := sin((_attack_timer / 0.28) * PI)
		right_hand.rotation_degrees.x = t * 75.0
		body_pivot.position.z = t * 0.28
	elif is_instance_valid(right_hand):
		right_hand.rotation_degrees.x = 0.0
		body_pivot.position.z = 0.0
