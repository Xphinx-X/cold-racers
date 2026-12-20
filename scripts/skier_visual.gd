extends Node3D
class_name SkierVisual

## Procedural 3D skier model: rounded torso, bent limbs, boots, skis with
## bindings, poles, helmet with goggles and a race bib. Faces +Z.

var suit_color: Color = Color(0.82, 0.12, 0.10)
var accent_color: Color = Color(0.96, 0.80, 0.18)
var bib_color: Color = Color(0.93, 0.95, 0.98)
var number_text: String = "07"
var body: Node3D

const FEET_Y := -0.85

var _skis_root: Node3D
var _torso_group: Node3D
var _poles: Array[Node3D] = []
var _anim_time := 0.0

func _ready() -> void:
	body = Node3D.new()
	body.name = "Body"
	add_child(body)
	_build()

func _build() -> void:
	var pants := _mat(Color(0.09, 0.11, 0.19), 0.82, 0.0, 0.28)
	var jacket := _mat(suit_color, 0.62, 0.0, 0.4)
	var jacket_dark := _mat(suit_color.darkened(0.18), 0.66, 0.0, 0.32)
	var dark := _mat(Color(0.05, 0.05, 0.07), 0.55, 0.0, 0.25)
	var white := _mat(Color(0.90, 0.93, 0.97), 0.45, 0.0, 0.35)
	var ski_mat := _mat(accent_color, 0.28, 0.25, 0.3)
	var metal := _mat(Color(0.60, 0.64, 0.70), 0.3, 0.75, 0.3)
	var lens := _mat(Color(0.05, 0.13, 0.24), 0.08, 0.75, 0.5)
	var skin := _mat(Color(0.80, 0.60, 0.47), 0.78, 0.0, 0.15)
	var bib := _mat(bib_color, 0.7, 0.0, 0.2)

	# ----- skis, bindings, boots
	_skis_root = Node3D.new()
	_skis_root.name = "SkisRoot"
	body.add_child(_skis_root)
	for side in [-1.0, 1.0]:
		var x: float = 0.17 * side
		_part(_skis_root, "Ski", _box(0.115, 0.032, 1.62), ski_mat, Vector3(x, FEET_Y + 0.016, 0.04))
		var tip := _part(_skis_root, "SkiTip", _box(0.115, 0.030, 0.40), ski_mat, Vector3(x, FEET_Y + 0.105, 0.97))
		tip.rotation.x = -0.44
		_part(_skis_root, "Binding", _box(0.13, 0.022, 0.44), dark, Vector3(x, FEET_Y + 0.044, 0.04))
		_part(body, "Boot", _box(0.15, 0.16, 0.33), dark, Vector3(x, FEET_Y + 0.14, 0.02))
		_part(body, "BootCuff", _cylinder(0.082, 0.092, 0.19), pants, Vector3(x, FEET_Y + 0.27, 0.0))
		_part(body, "Buckle", _box(0.155, 0.028, 0.03), metal, Vector3(x, FEET_Y + 0.17, 0.14))

	# ----- legs: bent knees in a skiing stance
	for side in [-1.0, 1.0]:
		var x: float = 0.155 * side
		var thigh := _part(body, "Thigh", _capsule(0.088, 0.50), pants, Vector3(x, -0.26, 0.07))
		thigh.rotation.x = -0.46
		var shin := _part(body, "Shin", _capsule(0.072, 0.44), pants, Vector3(x, -0.59, 0.08))
		shin.rotation.x = 0.49
		_part(body, "Knee", _sphere(0.088), pants, Vector3(x, -0.44, 0.165))

	# ----- hips
	var hips := _part(body, "Hips", _capsule(0.145, 0.40), pants, Vector3(0.0, -0.07, 0.02))
	hips.rotation.z = PI * 0.5

	# ----- torso group (leaning forward slightly)
	var torso := Node3D.new()
	torso.name = "TorsoGroup"
	torso.position = Vector3(0.0, -0.02, 0.0)
	torso.rotation.x = 0.30
	body.add_child(torso)
	_torso_group = torso

	_part(torso, "Torso", _capsule(0.205, 0.76), jacket, Vector3(0.0, 0.34, 0.0))
	for side in [-1.0, 1.0]:
		_part(torso, "Shoulder", _sphere(0.12), jacket, Vector3(0.235 * side, 0.58, 0.0))
	_part(torso, "Collar", _cylinder(0.085, 0.10, 0.11), jacket_dark, Vector3(0.0, 0.73, 0.02))

	# Race bib on the back with skier number.
	_part(torso, "Bib", _box(0.30, 0.34, 0.028), bib, Vector3(0.0, 0.37, -0.198))
	var number := Label3D.new()
	number.name = "BibNumber"
	number.text = number_text
	number.font_size = 72
	number.pixel_size = 0.0029
	number.modulate = Color(0.07, 0.10, 0.20)
	number.outline_size = 0
	number.shaded = false
	number.double_sided = false
	number.position = Vector3(0.0, 0.37, -0.216)
	number.rotation.y = PI
	torso.add_child(number)

	# ----- arms in a tucked racing position
	for side in [-1.0, 1.0]:
		var upper := _part(torso, "UpperArm", _capsule(0.068, 0.36), jacket, Vector3(0.265 * side, 0.47, 0.11))
		upper.rotation.x = -0.80
		upper.rotation.z = 0.26 * side
		_part(torso, "Elbow", _sphere(0.07), jacket_dark, Vector3(0.31 * side, 0.385, 0.215))
		var forearm := _part(torso, "Forearm", _capsule(0.058, 0.32), jacket, Vector3(0.335 * side, 0.255, 0.275))
		forearm.rotation.x = -0.46
		forearm.rotation.z = 0.20 * side
		_part(torso, "Cuff", _cylinder(0.064, 0.066, 0.07), white, Vector3(0.355 * side, 0.155, 0.325))
		_part(torso, "Glove", _sphere(0.075), dark, Vector3(0.37 * side, 0.10, 0.36))

	# ----- head, helmet, goggles
	_part(torso, "Neck", _cylinder(0.075, 0.085, 0.13), skin, Vector3(0.0, 0.78, 0.035))
	_part(torso, "Head", _sphere(0.135), skin, Vector3(0.0, 0.90, 0.055))
	_part(torso, "Helmet", _sphere(0.166), white, Vector3(0.0, 0.93, 0.035))
	# Helmet vents.
	for side in [-1.0, 1.0]:
		_part(torso, "Vent", _box(0.028, 0.022, 0.21), dark, Vector3(0.055 * side, 1.078, 0.03))
	# Strap ring around the helmet.
	var strap := TorusMesh.new()
	strap.inner_radius = 0.148
	strap.outer_radius = 0.175
	strap.rings = 20
	strap.ring_segments = 8
	_part(torso, "GoggleStrap", strap, dark, Vector3(0.0, 0.93, 0.035))
	_part(torso, "GoggleFrame", _box(0.25, 0.10, 0.05), white, Vector3(0.0, 0.925, 0.165))
	_part(torso, "Goggles", _box(0.225, 0.075, 0.06), lens, Vector3(0.0, 0.925, 0.185))
	var stripe_mesh := TorusMesh.new()
	stripe_mesh.inner_radius = 0.160
	stripe_mesh.outer_radius = 0.176
	stripe_mesh.rings = 20
	stripe_mesh.ring_segments = 8
	var stripe := _part(torso, "HelmetStripe", stripe_mesh, jacket_dark, Vector3(0.0, 0.93, 0.035))
	stripe.rotation.x = PI * 0.5

	# ----- ski poles trailing behind (pivoted for subtle sway)
	for side in [-1.0, 1.0]:
		var pole_pivot := Node3D.new()
		pole_pivot.name = "PolePivot"
		pole_pivot.position = Vector3(0.43 * side, -0.37, -0.10)
		body.add_child(pole_pivot)
		var pole := _part(pole_pivot, "Pole", _cylinder(0.014, 0.016, 1.28), metal, Vector3.ZERO)
		pole.rotation.x = 0.78
		pole.rotation.z = -0.05 * side
		var basket := _part(pole_pivot, "PoleBasket", _cylinder(0.055, 0.055, 0.022), dark, Vector3(0.025 * side, -0.41, -0.355))
		basket.rotation.x = 0.78
		_part(body, "PoleGrip", _cylinder(0.028, 0.03, 0.14), dark, Vector3(0.405 * side, 0.04, 0.35))
		_poles.append(pole_pivot)

func _mat(color: Color, roughness: float, metallic: float = 0.0, rim: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	m.metallic = metallic
	if rim > 0.0:
		m.rim_enabled = true
		m.rim = rim
		m.rim_tint = 0.55
	return m

func _box(x: float, y: float, z: float) -> BoxMesh:
	var m := BoxMesh.new()
	m.size = Vector3(x, y, z)
	return m

func _cylinder(top: float, bottom: float, height: float) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = top
	m.bottom_radius = bottom
	m.height = height
	m.radial_segments = 14
	return m

func _sphere(radius: float) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = radius
	m.height = radius * 2.0
	m.radial_segments = 18
	m.rings = 10
	return m

func _capsule(radius: float, height: float) -> CapsuleMesh:
	var m := CapsuleMesh.new()
	m.radius = radius
	m.height = height
	m.radial_segments = 16
	m.rings = 8
	return m

func _part(parent: Node3D, part_name: String, mesh: Mesh, mat: Material, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = part_name
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi

## Procedural movement: skis carve toward the turn, poles sway, torso tucks.
func animate(delta: float, steer: float, speed_ratio: float, grounded: bool) -> void:
	_anim_time += delta * (1.0 + speed_ratio * 5.0)
	if _skis_root != null:
		var target_yaw := steer * 0.20 if grounded else steer * 0.08
		_skis_root.rotation.y = lerpf(_skis_root.rotation.y, target_yaw, clampf(10.0 * delta, 0.0, 1.0))
	for i in range(_poles.size()):
		var sway := sin(_anim_time * 2.2 + float(i) * 0.7) * 0.035
		if not grounded:
			sway *= 0.4
		_poles[i].rotation.x = lerpf(_poles[i].rotation.x, sway, clampf(8.0 * delta, 0.0, 1.0))
	if _torso_group != null:
		var target_tuck := 0.30 + 0.07 * speed_ratio
		if not grounded:
			target_tuck = 0.22
		_torso_group.rotation.x = lerpf(_torso_group.rotation.x, target_tuck, clampf(6.0 * delta, 0.0, 1.0))
		var bob := sin(_anim_time * 1.7) * 0.008 * speed_ratio if grounded else 0.0
		_torso_group.position.y = lerpf(_torso_group.position.y, -0.02 + bob, clampf(8.0 * delta, 0.0, 1.0))
