extends Node3D
class_name SkierVisual

## Procedural skier model built from primitives: skis, boots, legs, jacket,
## arms with poles, helmet and goggles. Faces +Z like the ski controller.

var suit_color: Color = Color(0.82, 0.12, 0.10)
var accent_color: Color = Color(0.95, 0.82, 0.20)
var body: Node3D

const FEET_Y := -0.85

func _ready() -> void:
	body = Node3D.new()
	body.name = "Body"
	add_child(body)
	_build()

func _build() -> void:
	var pants := _mat(Color(0.10, 0.12, 0.18), 0.85)
	var jacket := _mat(suit_color, 0.7)
	var dark := _mat(Color(0.06, 0.06, 0.08), 0.6)
	var white := _mat(Color(0.92, 0.93, 0.96), 0.45)
	var ski_mat := _mat(accent_color, 0.35)
	var metal := _mat(Color(0.55, 0.58, 0.62), 0.35)
	metal.metallic = 0.6
	var goggle_mat := _mat(Color(0.05, 0.12, 0.22), 0.1)
	goggle_mat.metallic = 0.7
	var skin := _mat(Color(0.78, 0.58, 0.45), 0.8)

	# Skis + upturned tips.
	for side in [-1.0, 1.0]:
		var ski := _part(body, "Ski", _box(0.12, 0.035, 1.78), ski_mat, Vector3(0.17 * side, FEET_Y + 0.02, 0.10))
		ski.rotation.x = 0.0
		var tip := _part(body, "SkiTip", _box(0.12, 0.035, 0.42), ski_mat, Vector3(0.17 * side, FEET_Y + 0.12, 1.08))
		tip.rotation.x = -0.45
		_part(body, "Boot", _box(0.16, 0.24, 0.36), dark, Vector3(0.17 * side, FEET_Y + 0.20, 0.0))
		# Legs (bent forward at the knees).
		var leg := _part(body, "Leg", _cylinder(0.075, 0.085, 0.62), pants, Vector3(0.16 * side, -0.38, 0.02))
		leg.rotation.x = 0.22

	_part(body, "Hips", _box(0.36, 0.22, 0.26), pants, Vector3(0.0, -0.06, 0.02))

	var torso := _part(body, "Torso", _capsule(0.20, 0.80), jacket, Vector3(0.0, 0.30, 0.06))
	torso.rotation.x = 0.22

	for side in [-1.0, 1.0]:
		var arm := _part(body, "Arm", _cylinder(0.062, 0.07, 0.58), jacket, Vector3(0.31 * side, 0.38, 0.10))
		arm.rotation.x = 0.45
		arm.rotation.z = 0.28 * side
		_part(body, "Glove", _sphere(0.07), dark, Vector3(0.42 * side, 0.14, 0.34))
		var pole := _part(body, "Pole", _cylinder(0.017, 0.017, 1.15), metal, Vector3(0.44 * side, 0.02, 0.18))
		pole.rotation.x = -0.35
		var basket := _part(body, "PoleBasket", _cylinder(0.06, 0.06, 0.025), dark, Vector3(0.44 * side, -0.44, 0.52))
		basket.rotation.x = -0.35

	_part(body, "Neck", _cylinder(0.075, 0.085, 0.12), skin, Vector3(0.0, 0.68, 0.10))
	_part(body, "Head", _sphere(0.145), skin, Vector3(0.0, 0.84, 0.11))
	_part(body, "Helmet", _sphere(0.172), white, Vector3(0.0, 0.87, 0.09))
	_part(body, "Goggles", _box(0.25, 0.075, 0.06), goggle_mat, Vector3(0.0, 0.86, 0.25))
	_part(body, "GoggleStrap", _box(0.355, 0.045, 0.24), dark, Vector3(0.0, 0.86, 0.12))

func _mat(color: Color, roughness: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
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
	m.radial_segments = 10
	return m

func _sphere(radius: float) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = radius
	m.height = radius * 2.0
	m.radial_segments = 14
	m.rings = 8
	return m

func _capsule(radius: float, height: float) -> CapsuleMesh:
	var m := CapsuleMesh.new()
	m.radius = radius
	m.height = height
	m.radial_segments = 14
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
