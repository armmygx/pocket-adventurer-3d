extends Node3D
class_name Monster3D

# Stylized 3D Monsters & Bosses for Pocket Adventurer 3D

var mesh_pivot: Node3D
var hp_label: Label3D
var _bob_t := 0.0
var _hit_flash := 0.0
var is_ambient := false

func _ready() -> void:
	mesh_pivot = Node3D.new()
	add_child(mesh_pivot)

	hp_label = Label3D.new()
	hp_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	hp_label.font_size = 26
	hp_label.outline_size = 8
	hp_label.position = Vector3(0, 2.0, 0)
	add_child(hp_label)

func _mat(col: Color, roughness := 0.45, glow := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = roughness
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = col
		m.emission_energy_multiplier = glow
	return m

func _add(mesh: Mesh, mat: Material, pos: Vector3, rot := Vector3.ZERO, scl := Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot
	mi.scale = scl
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	mesh_pivot.add_child(mi)
	return mi

func setup(data: Dictionary, ambient := false) -> void:
	is_ambient = ambient
	for c in mesh_pivot.get_children():
		c.queue_free()

	var mtype: String = data.get("type", "slime")
	var col: Color = data.get("color", Color(0.4, 0.85, 0.55))
	var is_boss: bool = data.get("is_boss", false) and not ambient
	var s := 1.45 if is_boss else (0.72 if ambient else 1.0)
	mesh_pivot.scale = Vector3.ONE * s

	var eye_mat := _mat(Color(0.12, 0.08, 0.06), 0.2)
	var eye_m := SphereMesh.new()
	eye_m.radius = 0.08

	if mtype in ["slime", "king_slime"]:
		var body := SphereMesh.new()
		body.radius = 0.58
		_add(body, _mat(col, 0.25), Vector3(0, 0.46, 0), Vector3.ZERO, Vector3(1.15, 0.85, 1.15))
		_add(eye_m, eye_mat, Vector3(-0.20, 0.54, 0.54))
		_add(eye_m, eye_mat, Vector3(0.20, 0.54, 0.54))
		if mtype == "king_slime":
			var crown := CylinderMesh.new()
			crown.top_radius = 0.34
			crown.bottom_radius = 0.24
			crown.height = 0.28
			_add(crown, _mat(Color(0.98, 0.80, 0.12), 0.25, 0.6), Vector3(0, 1.08, 0))
	elif mtype in ["shroom", "elder_shroom"]:
		var stem := CylinderMesh.new()
		stem.top_radius = 0.28
		stem.bottom_radius = 0.34
		stem.height = 0.65
		_add(stem, _mat(Color(1.0, 0.95, 0.88)), Vector3(0, 0.34, 0))
		var cap := SphereMesh.new()
		cap.radius = 0.62
		_add(cap, _mat(col, 0.4, 0.35), Vector3(0, 0.78, 0), Vector3.ZERO, Vector3(1.1, 0.65, 1.1))
		_add(eye_m, eye_mat, Vector3(-0.14, 0.42, 0.31))
		_add(eye_m, eye_mat, Vector3(0.14, 0.42, 0.31))
	elif mtype in ["golem", "crystal_golem"]:
		var torso := BoxMesh.new()
		torso.size = Vector3(0.92, 0.96, 0.78)
		_add(torso, _mat(col, 0.6), Vector3(0, 0.62, 0))
		var spike := SphereMesh.new()
		spike.radius = 0.24
		spike.height = 0.56
		spike.radial_segments = 4
		spike.rings = 1
		var cmat := _mat(Color(0.45, 0.86, 1.0), 0.15, 1.5)
		_add(spike, cmat, Vector3(-0.24, 1.24, 0))
		_add(spike, cmat, Vector3(0.24, 1.18, -0.08))
		_add(eye_m, cmat, Vector3(-0.20, 0.78, 0.41))
		_add(eye_m, cmat, Vector3(0.20, 0.78, 0.41))
	else:
		# imp / dragon
		var body := SphereMesh.new()
		body.radius = 0.56
		_add(body, _mat(col, 0.4), Vector3(0, 0.64, 0))
		var wing := PrismMesh.new()
		wing.size = Vector3(0.68, 0.52, 0.08)
		var wmat := _mat(Color(0.98, 0.78, 0.22), 0.35, 0.4)
		_add(wing, wmat, Vector3(-0.66, 0.78, -0.18), Vector3(0, 20, 30))
		_add(wing, wmat, Vector3(0.66, 0.78, -0.18), Vector3(0, -20, -30))
		var horn := CylinderMesh.new()
		horn.top_radius = 0.02
		horn.bottom_radius = 0.10
		horn.height = 0.34
		_add(horn, wmat, Vector3(-0.22, 1.24, 0), Vector3(0, 0, 20))
		_add(horn, wmat, Vector3(0.22, 1.24, 0), Vector3(0, 0, -20))
		_add(eye_m, _mat(Color(1.0, 0.95, 0.3), 0.2, 1.5), Vector3(-0.18, 0.74, 0.52))
		_add(eye_m, _mat(Color(1.0, 0.95, 0.3), 0.2, 1.5), Vector3(0.18, 0.74, 0.52))

	hp_label.visible = not ambient
	hp_label.position.y = 2.45 if is_boss else 1.75
	update_hp(data)

func update_hp(data: Dictionary) -> void:
	if is_ambient:
		return
	var prefix := "👑 " if data.get("is_boss", false) else ""
	hp_label.text = "%s%s\nHP %d/%d" % [prefix, data.get("name", ""), int(data.get("hp", 0)), int(data.get("max_hp", 1))]

func trigger_hit() -> void:
	_hit_flash = 0.18

func _process(delta: float) -> void:
	_bob_t += delta * (3.2 if is_ambient else 4.6)
	var squash := 1.0 + sin(_bob_t) * 0.08
	mesh_pivot.position.y = abs(sin(_bob_t)) * 0.16
	if _hit_flash > 0.0:
		_hit_flash = max(0.0, _hit_flash - delta)
		mesh_pivot.position.y += 0.22
	else:
		mesh_pivot.scale.y = mesh_pivot.scale.x * squash
