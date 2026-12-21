extends Node3D
class_name SkierVisual

## Procedural 3D skier model: lofted racing-suit torso, bent limbs, boots,
## shaped skis with bindings, poles, helmet with goggles, face gaiter and a
## race bib. Faces +Z.

var suit_color: Color = Color(0.82, 0.12, 0.10)
var accent_color: Color = Color(0.96, 0.80, 0.18)
var bib_color: Color = Color(0.93, 0.95, 0.98)
var number_text: String = "07"
var body: Node3D

const FEET_Y := -0.85

static var _fabric_normal_cache: NoiseTexture2D
static var _fabric_albedo_cache: NoiseTexture2D

var _skis_root: Node3D
var _torso_group: Node3D
var _poles: Array[Node3D] = []
var _anim_time := 0.0
var _land_impulse := 0.0

func _ready() -> void:
	body = Node3D.new()
	body.name = "Body"
	add_child(body)
	_build()

func _build() -> void:
	var pants := _cloth(Color(0.09, 0.11, 0.19), 0.82, 0.55, 0.22)
	var jacket := _cloth(suit_color, 0.62, 0.5, 0.38)
	var jacket_dark := _cloth(suit_color.darkened(0.2), 0.66, 0.5, 0.3)
	var dark := _cloth(Color(0.05, 0.05, 0.07), 0.58, 0.45, 0.22)
	var white_cloth := _cloth(Color(0.90, 0.93, 0.97), 0.5, 0.35, 0.3)
	var helmet_white := _mat(Color(0.91, 0.94, 0.98), 0.22, 0.0, 0.35, 0.75)
	var bib := _cloth(bib_color, 0.68, 0.35, 0.2)
	var boot_dark := _mat(Color(0.06, 0.06, 0.08), 0.40, 0.0, 0.28, 0.4)
	var ski_mat := _mat(Color(1.0, 1.0, 1.0), 0.24, 0.2, 0.3, 0.55)
	ski_mat.vertex_color_use_as_albedo = true
	var metal := _mat(Color(0.62, 0.66, 0.72), 0.25, 0.85, 0.35, 0.3)
	var lens := _mat(Color(0.06, 0.15, 0.28), 0.05, 0.85, 0.5, 0.85)
	var skin := _mat(Color(0.80, 0.60, 0.47), 0.78, 0.0, 0.15)
	var accent := _cloth(accent_color, 0.55, 0.4, 0.3)

	# ----- skis, bindings, boots
	_skis_root = Node3D.new()
	_skis_root.name = "SkisRoot"
	body.add_child(_skis_root)
	var ski_mesh := _make_ski_mesh()
	for side in [-1.0, 1.0]:
		var x: float = 0.17 * side
		_part(_skis_root, "Ski", ski_mesh, ski_mat, Vector3(x, FEET_Y + 0.004, 0.04))
		_part(_skis_root, "Binding", _box(0.12, 0.018, 0.44), boot_dark, Vector3(x, FEET_Y + 0.031, 0.02))
		_part(_skis_root, "ToePiece", _box(0.095, 0.052, 0.13), boot_dark, Vector3(x, FEET_Y + 0.056, 0.205))
		_part(_skis_root, "HeelPiece", _box(0.095, 0.062, 0.12), boot_dark, Vector3(x, FEET_Y + 0.061, -0.165))
		_part(body, "Boot", _box(0.15, 0.16, 0.33), boot_dark, Vector3(x, FEET_Y + 0.14, 0.02))
		_part(body, "BootCuff", _cylinder(0.082, 0.092, 0.19), pants, Vector3(x, FEET_Y + 0.27, 0.0))
		_part(body, "Buckle", _box(0.155, 0.028, 0.03), metal, Vector3(x, FEET_Y + 0.17, 0.14))
		_part(body, "BuckleTop", _box(0.20, 0.022, 0.03), metal, Vector3(x, FEET_Y + 0.30, 0.075))

	# ----- legs: bent knees in a skiing stance
	for side in [-1.0, 1.0]:
		var x: float = 0.155 * side
		var thigh := _part(body, "Thigh", _capsule(0.088, 0.50), pants, Vector3(x, -0.26, 0.07))
		thigh.rotation.x = -0.46
		var shin := _part(body, "Shin", _capsule(0.072, 0.44), pants, Vector3(x, -0.59, 0.08))
		shin.rotation.x = 0.49
		_part(body, "KneePad", _sphere(0.091), dark, Vector3(x, -0.44, 0.165))

	# ----- hips
	var hips := _part(body, "Hips", _capsule(0.145, 0.38), pants, Vector3(0.0, -0.07, 0.02))
	hips.rotation.z = PI * 0.5

	# ----- torso group (leaning forward slightly)
	var torso := Node3D.new()
	torso.name = "TorsoGroup"
	torso.position = Vector3(0.0, -0.02, 0.0)
	torso.rotation.x = 0.30
	body.add_child(torso)
	_torso_group = torso

	_part(torso, "Torso", _make_torso_mesh(), jacket, Vector3.ZERO)
	for side in [-1.0, 1.0]:
		_part(torso, "Shoulder", _sphere(0.115), jacket, Vector3(0.225 * side, 0.585, 0.0))
	_part(torso, "Collar", _cylinder(0.085, 0.10, 0.11), jacket_dark, Vector3(0.0, 0.73, 0.02))
	var zip := _part(torso, "Zipper", _box(0.016, 0.24, 0.012), accent, Vector3(0.0, 0.565, 0.127))
	zip.rotation.x = -0.08

	# Race bib on the back with skier number.
	_part(torso, "Bib", _box(0.28, 0.32, 0.03), bib, Vector3(0.0, 0.37, -0.142))
	var number := Label3D.new()
	number.name = "BibNumber"
	number.text = number_text
	number.font_size = 72
	number.pixel_size = 0.0029
	number.modulate = Color(0.07, 0.10, 0.20)
	number.outline_size = 0
	number.shaded = false
	number.double_sided = false
	number.position = Vector3(0.0, 0.37, -0.160)
	number.rotation.y = PI
	torso.add_child(number)

	# ----- arms in a tucked racing position
	for side in [-1.0, 1.0]:
		var upper := _part(torso, "UpperArm", _capsule(0.068, 0.36), jacket, Vector3(0.255 * side, 0.47, 0.11))
		upper.rotation.x = -0.80
		upper.rotation.z = 0.26 * side
		_part(torso, "Elbow", _sphere(0.07), jacket_dark, Vector3(0.31 * side, 0.385, 0.215))
		var forearm := _part(torso, "Forearm", _capsule(0.058, 0.32), jacket, Vector3(0.335 * side, 0.255, 0.275))
		forearm.rotation.x = -0.46
		forearm.rotation.z = 0.20 * side
		_part(torso, "Cuff", _cylinder(0.064, 0.066, 0.07), white_cloth, Vector3(0.355 * side, 0.155, 0.325))
		_part(torso, "Glove", _sphere(0.075), dark, Vector3(0.37 * side, 0.10, 0.36))

	# ----- head, gaiter, helmet, goggles
	_part(torso, "Neck", _cylinder(0.075, 0.085, 0.13), skin, Vector3(0.0, 0.78, 0.035))
	_part(torso, "Head", _sphere(0.135), skin, Vector3(0.0, 0.90, 0.055))
	var gaiter := _part(torso, "Gaiter", _sphere(0.145), dark, Vector3(0.0, 0.83, 0.055))
	gaiter.scale = Vector3(1.0, 0.86, 0.98)
	_part(torso, "Helmet", _sphere(0.166), helmet_white, Vector3(0.0, 0.93, 0.035))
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
	_part(torso, "GoggleFrame", _box(0.25, 0.10, 0.05), helmet_white, Vector3(0.0, 0.925, 0.165))
	_part(torso, "Goggles", _box(0.225, 0.075, 0.06), lens, Vector3(0.0, 0.925, 0.185))
	var stripe_mesh := TorusMesh.new()
	stripe_mesh.inner_radius = 0.160
	stripe_mesh.outer_radius = 0.176
	stripe_mesh.rings = 20
	stripe_mesh.ring_segments = 8
	var stripe := _part(torso, "HelmetStripe", stripe_mesh, accent, Vector3(0.0, 0.93, 0.035))
	stripe.rotation.x = PI * 0.5

	# ----- ski poles trailing behind (pivoted for subtle sway)
	for side in [-1.0, 1.0]:
		var pole_pivot := Node3D.new()
		pole_pivot.name = "PolePivot"
		pole_pivot.position = Vector3(0.43 * side, -0.37, -0.10)
		body.add_child(pole_pivot)
		var pole := _part(pole_pivot, "Pole", _cylinder(0.013, 0.016, 1.28), metal, Vector3.ZERO)
		pole.rotation.x = 0.78
		pole.rotation.z = -0.05 * side
		var basket := _part(pole_pivot, "PoleBasket", _cylinder(0.055, 0.055, 0.022), dark, Vector3(0.025 * side, -0.41, -0.355))
		basket.rotation.x = 0.78
		_part(body, "PoleGrip", _cylinder(0.028, 0.03, 0.14), dark, Vector3(0.405 * side, 0.04, 0.35))
		_poles.append(pole_pivot)

func _make_torso_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# y, half-width, half-depth: tapered waist to broad chest and shoulders.
	var rings := [
		[0.00, 0.152, 0.104],
		[0.10, 0.148, 0.100],
		[0.28, 0.184, 0.120],
		[0.46, 0.220, 0.136],
		[0.60, 0.236, 0.126],
		[0.70, 0.188, 0.104],
		[0.755, 0.100, 0.080],
	]
	var segs := 16
	for ri in range(rings.size()):
		var ry: float = rings[ri][0]
		var rx: float = rings[ri][1]
		var rz: float = rings[ri][2]
		for s in range(segs):
			var a := TAU * float(s) / float(segs)
			st.set_uv(Vector2(float(s) / float(segs) * 2.0, ry / 0.755))
			st.add_vertex(Vector3(cos(a) * rx, ry, sin(a) * rz))
	for ri in range(rings.size() - 1):
		for s in range(segs):
			var n := (s + 1) % segs
			var a := ri * segs + s
			var b := ri * segs + n
			var c := (ri + 1) * segs + s
			var d := (ri + 1) * segs + n
			st.add_index(a)
			st.add_index(b)
			st.add_index(c)
			st.add_index(b)
			st.add_index(d)
			st.add_index(c)
	var top_ring := (rings.size() - 1) * segs
	var bottom_center := rings.size() * segs
	st.set_uv(Vector2(0.5, 0.0))
	st.add_vertex(Vector3(0.0, rings[0][0], 0.0))
	var top_center := bottom_center + 1
	st.set_uv(Vector2(0.5, 1.0))
	st.add_vertex(Vector3(0.0, rings[rings.size() - 1][0], 0.0))
	for s in range(segs):
		var n := (s + 1) % segs
		st.add_index(bottom_center)
		st.add_index(n)
		st.add_index(s)
		st.add_index(top_center)
		st.add_index(top_ring + s)
		st.add_index(top_ring + n)
	st.generate_normals()
	return st.commit()

func _make_ski_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# z, half-width, tip lift
	var stations := [
		[-0.78, 0.034, 0.0],
		[-0.66, 0.052, 0.0],
		[-0.40, 0.058, 0.0],
		[0.00, 0.060, 0.0],
		[0.40, 0.060, 0.0],
		[0.68, 0.060, 0.0],
		[0.82, 0.068, 0.016],
		[0.92, 0.076, 0.052],
		[0.99, 0.072, 0.092],
		[1.03, 0.046, 0.115],
	]
	var thick := 0.020
	var side_col := Color(0.08, 0.09, 0.12)
	var base_col := Color(0.10, 0.11, 0.14)
	var center_col := Color(0.05, 0.08, 0.15)
	for i in range(stations.size()):
		var z: float = stations[i][0]
		var w: float = stations[i][1]
		var lift: float = stations[i][2]
		var t: float = thick * (1.0 - 0.4 * clampf((z - 0.8) / 0.23, 0.0, 1.0))
		var top_y := lift + t
		# Top sheet: three longitudinal columns so the centre graphic stripe shows.
		var cols := [-w, -w * 0.32, w * 0.32, w]
		var col_colors := [accent_color, center_col, accent_color]
		for c in range(3):
			st.set_color(col_colors[c])
			st.set_uv(Vector2(float(c) / 3.0, z))
			st.add_vertex(Vector3(cols[c], top_y, z))
			st.set_color(col_colors[c])
			st.set_uv(Vector2(float(c + 1) / 3.0, z))
			st.add_vertex(Vector3(cols[c + 1], top_y, z))
		# Vertices 0..5 top columns, then bottom corners, then side corners.
		st.set_color(base_col)
		st.set_uv(Vector2(0.0, z))
		st.add_vertex(Vector3(-w, lift, z))
		st.set_color(base_col)
		st.set_uv(Vector2(1.0, z))
		st.add_vertex(Vector3(w, lift, z))
		st.set_color(side_col)
		st.set_uv(Vector2(0.0, z))
		st.add_vertex(Vector3(-w, top_y, z))
		st.set_color(side_col)
		st.set_uv(Vector2(1.0, z))
		st.add_vertex(Vector3(w, top_y, z))

	var stride := 10
	for i in range(stations.size() - 1):
		var a := i * stride
		var b := (i + 1) * stride
		# Top sheet columns.
		for c in range(3):
			var t0 := a + c * 2
			var t1 := b + c * 2
			st.add_index(t0)
			st.add_index(t0 + 1)
			st.add_index(t1 + 1)
			st.add_index(t0)
			st.add_index(t1 + 1)
			st.add_index(t1)
		# Bottom.
		var bl0 := a + 6
		var br0 := a + 7
		var bl1 := b + 6
		var br1 := b + 7
		st.add_index(bl0)
		st.add_index(bl1)
		st.add_index(br1)
		st.add_index(bl0)
		st.add_index(br1)
		st.add_index(br0)
		# Right side wall.
		var tl0 := a + 8
		var tr0 := a + 9
		var tl1 := b + 8
		var tr1 := b + 9
		st.add_index(br0)
		st.add_index(br1)
		st.add_index(tr1)
		st.add_index(br0)
		st.add_index(tr1)
		st.add_index(tr0)
		# Left side wall.
		st.add_index(bl0)
		st.add_index(tl1)
		st.add_index(bl1)
		st.add_index(bl0)
		st.add_index(tl0)
		st.add_index(tl1)
	# Tail and tip caps, appended after all station vertices.
	var z0: float = stations[0][0]
	var z1: float = stations[stations.size() - 1][0]
	var w0: float = stations[0][1]
	var h0: float = stations[0][2] + thick
	var w1: float = stations[stations.size() - 1][1]
	var l1: float = stations[stations.size() - 1][2]
	var h1: float = l1 + thick * 0.6
	var base_vertex := stations.size() * stride
	# Tail cap (normal -Z).
	var tv := base_vertex
	_add_ski_vertex(st, Vector3(-w0, 0.0, z0), side_col, Vector2(0.0, 0.0))
	_add_ski_vertex(st, Vector3(w0, 0.0, z0), side_col, Vector2(1.0, 0.0))
	_add_ski_vertex(st, Vector3(w0, h0, z0), side_col, Vector2(1.0, 0.1))
	_add_ski_vertex(st, Vector3(-w0, h0, z0), side_col, Vector2(0.0, 0.1))
	st.add_index(tv)
	st.add_index(tv + 1)
	st.add_index(tv + 2)
	st.add_index(tv)
	st.add_index(tv + 2)
	st.add_index(tv + 3)
	# Tip cap (normal +Z).
	var cv := base_vertex + 4
	_add_ski_vertex(st, Vector3(-w1, l1, z1), side_col, Vector2(0.0, 0.0))
	_add_ski_vertex(st, Vector3(-w1, h1, z1), side_col, Vector2(0.0, 0.1))
	_add_ski_vertex(st, Vector3(w1, h1, z1), side_col, Vector2(1.0, 0.1))
	_add_ski_vertex(st, Vector3(w1, l1, z1), side_col, Vector2(1.0, 0.0))
	st.add_index(cv)
	st.add_index(cv + 1)
	st.add_index(cv + 2)
	st.add_index(cv)
	st.add_index(cv + 2)
	st.add_index(cv + 3)
	st.generate_normals()
	return st.commit()

func _add_ski_vertex(st: SurfaceTool, pos: Vector3, col: Color, uv: Vector2) -> void:
	st.set_color(col)
	st.set_uv(uv)
	st.add_vertex(pos)

func _fabric_normal_tex() -> NoiseTexture2D:
	if _fabric_normal_cache != null:
		return _fabric_normal_cache
	var n := FastNoiseLite.new()
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.frequency = 0.085
	n.fractal_type = FastNoiseLite.FRACTAL_FBM
	n.fractal_octaves = 2
	n.fractal_gain = 0.5
	var t := NoiseTexture2D.new()
	t.width = 128
	t.height = 128
	t.seamless = true
	t.as_normal_map = true
	t.bump_strength = 2.5
	t.generate_mipmaps = true
	t.noise = n
	_fabric_normal_cache = t
	return t

func _fabric_albedo_tex() -> NoiseTexture2D:
	if _fabric_albedo_cache != null:
		return _fabric_albedo_cache
	var n := FastNoiseLite.new()
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.frequency = 0.06
	n.fractal_type = FastNoiseLite.FRACTAL_FBM
	n.fractal_octaves = 2
	var ramp := Gradient.new()
	ramp.set_color(0, Color(0.72, 0.72, 0.72))
	ramp.set_color(1, Color(1.0, 1.0, 1.0))
	var t := NoiseTexture2D.new()
	t.width = 128
	t.height = 128
	t.seamless = true
	t.as_normal_map = false
	t.color_ramp = ramp
	t.generate_mipmaps = true
	t.noise = n
	_fabric_albedo_cache = t
	return t

func _mat(color: Color, roughness: float, metallic: float = 0.0, rim: float = 0.0, clearcoat: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	m.metallic = metallic
	if rim > 0.0:
		m.rim_enabled = true
		m.rim = rim
		m.rim_tint = 0.55
	if clearcoat > 0.0:
		m.clearcoat_enabled = true
		m.clearcoat = clearcoat
		m.clearcoat_roughness = 0.12
	return m

func _cloth(color: Color, roughness: float, normal_scale: float = 0.5, rim: float = 0.25) -> StandardMaterial3D:
	var m := _mat(color, roughness, 0.0, rim)
	m.albedo_texture = _fabric_albedo_tex()
	m.normal_enabled = true
	m.normal_texture = _fabric_normal_tex()
	m.normal_scale = normal_scale
	m.uv1_scale = Vector3(2.5, 2.5, 2.5)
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

## Called by the controller on touchdown; absorbs into the knees and torso.
func land(strength: float) -> void:
	_land_impulse = maxf(_land_impulse, clampf(strength, 0.0, 1.0))

## Procedural movement: skis carve toward the turn, poles sway, torso tucks.
func animate(delta: float, steer: float, speed_ratio: float, grounded: bool) -> void:
	_anim_time += delta * (1.0 + speed_ratio * 5.0)
	_land_impulse = lerpf(_land_impulse, 0.0, clampf(7.0 * delta, 0.0, 1.0))
	if _skis_root != null:
		# Skis lead the turn (into the carve) and bank onto their edges, while
		# the upper body stays squarer to the fall line.
		var target_yaw := -steer * 0.20 if grounded else -steer * 0.08
		var target_bank := steer * 0.18 if grounded else steer * 0.05
		_skis_root.rotation.y = lerpf(_skis_root.rotation.y, target_yaw, clampf(10.0 * delta, 0.0, 1.0))
		_skis_root.rotation.z = lerpf(_skis_root.rotation.z, target_bank, clampf(9.0 * delta, 0.0, 1.0))
	for i in range(_poles.size()):
		var sway := sin(_anim_time * 2.2 + float(i) * 0.7) * 0.035
		if not grounded:
			sway *= 0.4
		_poles[i].rotation.x = lerpf(_poles[i].rotation.x, sway, clampf(8.0 * delta, 0.0, 1.0))
	if _torso_group != null:
		var target_tuck := 0.30 + 0.07 * speed_ratio + 0.24 * _land_impulse
		if not grounded:
			target_tuck = 0.22
		_torso_group.rotation.x = lerpf(_torso_group.rotation.x, target_tuck, clampf(6.0 * delta, 0.0, 1.0))
		var bob := sin(_anim_time * 1.7) * 0.008 * speed_ratio if grounded else 0.0
		_torso_group.position.y = lerpf(_torso_group.position.y, -0.02 + bob - 0.12 * _land_impulse, clampf(8.0 * delta, 0.0, 1.0))
		var target_twist := steer * 0.09 if grounded else steer * 0.03
		_torso_group.rotation.y = lerpf(_torso_group.rotation.y, target_twist, clampf(7.0 * delta, 0.0, 1.0))
