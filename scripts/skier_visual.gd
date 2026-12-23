extends Node3D
class_name SkierVisual

## Procedural 3D skier model: lofted racing-suit torso, articulated legs with
## inside-knee drive, shaped boots, carved skis with bindings, tucked poles,
## helmet with wraparound goggles, face gaiter and a race bib. Faces +Z.
##
## Feet stay planted on the snow: the skis bank onto their edges and lead the
## turn, the torso leans and counter-twists from the hips, the head stays level
## and looks into the turn. The root is never tipped over as a rigid body.

var suit_color: Color = Color(0.68, 0.075, 0.062)
var accent_color: Color = Color(0.96, 0.80, 0.18)
var bib_color: Color = Color(0.93, 0.95, 0.98)
var number_text: String = "07"
var body: Node3D

const FEET_Y := -0.85

static var _fabric_normal_cache: NoiseTexture2D
static var _fabric_albedo_cache: NoiseTexture2D

var _skis_root: Node3D
var _torso_group: Node3D
var _head_group: Node3D
var _poles: Array[Node3D] = []
var _legs: Array[Dictionary] = []
var _anim_time := 0.0
var _land_impulse := 0.0

func _ready() -> void:
	body = Node3D.new()
	body.name = "Body"
	add_child(body)
	_build()

func _build() -> void:
	var pants_color := Color(0.072, 0.082, 0.118)
	var pants := _cloth(pants_color, 0.82, 0.24, 0.08)
	var pants_panel := _cloth_vc(0.82, 0.24, 0.08)
	var jacket := _cloth(suit_color, 0.70, 0.22, 0.10)
	var jacket_torso := _cloth_vc(0.70, 0.22, 0.10)
	var jacket_dark := _cloth(suit_color.darkened(0.28), 0.74, 0.22, 0.08)
	var dark := _cloth(Color(0.040, 0.042, 0.055), 0.66, 0.22, 0.08)
	var white_cloth := _cloth(Color(0.89, 0.92, 0.96), 0.64, 0.18, 0.08)
	var helmet_white := _mat(Color(0.86, 0.89, 0.93), 0.26, 0.0, 0.26, 0.46)
	var helmet_stripe := _mat(Color(0.085, 0.095, 0.125), 0.34, 0.1, 0.22, 0.4)
	var bib := _cloth(bib_color, 0.76, 0.16, 0.06)
	var boot_shell := _mat(Color(0.075, 0.085, 0.115), 0.36, 0.08, 0.20, 0.45)
	var boot_cuff := _mat(Color(0.74, 0.78, 0.85), 0.32, 0.08, 0.22, 0.46)
	var ski_mat := _mat(Color(1.0, 1.0, 1.0), 0.20, 0.25, 0.28, 0.65)
	ski_mat.vertex_color_use_as_albedo = true
	var metal := _mat(Color(0.62, 0.66, 0.72), 0.24, 0.88, 0.30, 0.3)
	var lens := _mat(Color(0.14, 0.32, 0.56), 0.05, 0.88, 0.60, 0.95)
	var skin := _mat(Color(0.80, 0.59, 0.46), 0.76, 0.0, 0.12)
	var accent := _cloth(accent_color, 0.52, 0.18, 0.12)
	var stripe_white := Color(0.90, 0.925, 0.96)

	# ----- skis, bindings, boots
	_skis_root = Node3D.new()
	_skis_root.name = "SkisRoot"
	body.add_child(_skis_root)
	var ski_mesh := _make_ski_mesh()
	var boot_mesh := _make_boot_mesh()
	for side in [-1.0, 1.0]:
		var x: float = 0.17 * side
		_part(_skis_root, "Ski", ski_mesh, ski_mat, Vector3(x, FEET_Y + 0.004, 0.04))
		_part(_skis_root, "Binding", _box(0.105, 0.016, 0.40), boot_shell, Vector3(x, FEET_Y + 0.028, 0.02))
		_part(_skis_root, "ToePiece", _box(0.082, 0.042, 0.11), boot_shell, Vector3(x, FEET_Y + 0.050, 0.195))
		_part(_skis_root, "HeelPiece", _box(0.082, 0.052, 0.10), boot_shell, Vector3(x, FEET_Y + 0.055, -0.155))
		_part(_skis_root, "Sole", _box(0.126, 0.022, 0.40), dark, Vector3(x, FEET_Y + 0.017, 0.055))
		# Shaped boot shell: dark lower, slim pale cuff, metal buckles.
		_part(body, "Boot", boot_mesh, boot_shell, Vector3(x, FEET_Y, 0.0))
		_part(body, "BootCuff", _cylinder(0.066, 0.076, 0.155), boot_cuff, Vector3(x, FEET_Y + 0.222, 0.0))
		_part(body, "CuffStrap", _cylinder(0.070, 0.074, 0.020), boot_shell, Vector3(x, FEET_Y + 0.246, 0.0))
		_part(body, "Buckle", _box(0.128, 0.016, 0.022), metal, Vector3(x, FEET_Y + 0.126, 0.132))
		_part(body, "BuckleTop", _box(0.152, 0.014, 0.020), metal, Vector3(x, FEET_Y + 0.256, 0.058))

	# ----- legs: tapered racing pants bent at the knees, tracked for
	# inside-knee drive. Shaped limbs instead of uniform capsules read as an
	# athletic silhouette rather than stacked tubes.
	var knee_pad := _cloth(Color(0.05, 0.06, 0.10), 0.62, 0.5, 0.2)
	for side in [-1.0, 1.0]:
		var x: float = 0.142 * side
		var thigh := _part(body, "Thigh", _limb_panel(0.099, 0.072, 0.50, pants_color, stripe_white, side), pants_panel, Vector3(x, -0.26, 0.065))
		thigh.rotation.x = -0.46
		var shin := _part(body, "Shin", _limb_panel(0.072, 0.054, 0.46, pants_color, stripe_white, side), pants_panel, Vector3(x, -0.585, 0.082))
		shin.rotation.x = 0.49
		var knee := _part(body, "KneePad", _sphere(0.077), knee_pad, Vector3(x, -0.44, 0.160))
		knee.scale = Vector3(1.0, 1.16, 0.62)
		_legs.append({
			"side": side, "thigh": thigh, "shin": shin, "knee": knee,
			"thigh_pos": thigh.position, "shin_pos": shin.position, "knee_pos": knee.position,
		})

	# ----- hips
	var hips := _part(body, "Hips", _capsule(0.118, 0.30), pants, Vector3(0.0, -0.068, 0.012))
	hips.rotation.z = PI * 0.5
	hips.scale = Vector3(1.0, 1.0, 0.78)

	# ----- torso group: pivots at the hips
	var torso := Node3D.new()
	torso.name = "TorsoGroup"
	torso.position = Vector3(0.0, -0.02, 0.0)
	torso.rotation.x = 0.30
	body.add_child(torso)
	_torso_group = torso

	_part(torso, "Torso", _make_torso_mesh(), jacket_torso, Vector3.ZERO)
	# Jacket hem overlapping the waistband so the suit reads as one piece.
	var hem := _part(torso, "JacketHem", _cylinder(0.148, 0.160, 0.13), jacket, Vector3(0.0, -0.050, 0.005))
	hem.scale = Vector3(1.0, 1.0, 0.82)
	for side in [-1.0, 1.0]:
		var shoulder := _part(torso, "Shoulder", _sphere(0.070), jacket, Vector3(0.183 * side, 0.550, 0.006))
		shoulder.scale = Vector3(0.95, 0.86, 0.92)
	_part(torso, "Collar", _cylinder(0.074, 0.092, 0.10), jacket_dark, Vector3(0.0, 0.72, 0.022))
	var zip := _part(torso, "Zipper", _box(0.013, 0.25, 0.010), accent, Vector3(0.0, 0.575, 0.121))
	zip.rotation.x = -0.08

	# Race bib on the back with skier number.
	_part(torso, "Bib", _box(0.255, 0.30, 0.014), bib, Vector3(0.0, 0.37, -0.136))
	var number := Label3D.new()
	number.name = "BibNumber"
	number.text = number_text
	number.font_size = 72
	number.pixel_size = 0.0029
	number.modulate = Color(0.07, 0.10, 0.20)
	number.outline_size = 0
	number.shaded = false
	number.double_sided = false
	number.position = Vector3(0.0, 0.37, -0.149)
	number.rotation.y = PI
	torso.add_child(number)

	# ----- arms tucked close to the body, hands together in front holding poles
	for side in [-1.0, 1.0]:
		var upper := _part(torso, "UpperArm", _limb(0.060, 0.050, 0.34), jacket, Vector3(0.204 * side, 0.487, 0.100))
		upper.rotation.x = -0.78
		upper.rotation.z = 0.08 * side
		# Racing-suit contrast bands wrapped around the sleeve.
		var arm_axis := Basis.from_euler(Vector3(-0.78, 0.0, 0.08 * side)) * Vector3.UP
		var band_a := _part(torso, "ArmBand", _cylinder(0.0605, 0.0630, 0.032), white_cloth, Vector3(0.204 * side, 0.487, 0.100) + arm_axis * 0.050)
		band_a.rotation.x = -0.78
		band_a.rotation.z = 0.08 * side
		var band_b := _part(torso, "ArmBandLower", _cylinder(0.0585, 0.0610, 0.026), white_cloth, Vector3(0.204 * side, 0.487, 0.100) - arm_axis * 0.058)
		band_b.rotation.x = -0.78
		band_b.rotation.z = 0.08 * side
		var elbow := _part(torso, "Elbow", _sphere(0.051), jacket, Vector3(0.222 * side, 0.397, 0.194))
		elbow.scale = Vector3(1.0, 1.04, 1.0)
		var forearm := _part(torso, "Forearm", _limb(0.050, 0.040, 0.30), jacket_dark, Vector3(0.232 * side, 0.273, 0.268))
		forearm.rotation.x = -0.62
		forearm.rotation.z = 0.03 * side
		_part(torso, "Cuff", _cylinder(0.046, 0.049, 0.060), white_cloth, Vector3(0.238 * side, 0.182, 0.312))
		var glove := _part(torso, "Glove", _sphere(0.050), dark, Vector3(0.242 * side, 0.132, 0.334))
		glove.scale = Vector3(0.86, 0.96, 1.20)

	# ----- head group: pivots at the neck so it can stay level and look ahead
	_part(torso, "Neck", _cylinder(0.064, 0.076, 0.13), dark, Vector3(0.0, 0.775, 0.030))
	var hp := Vector3(0.0, 0.80, 0.035)
	_head_group = Node3D.new()
	_head_group.name = "HeadGroup"
	_head_group.position = hp
	torso.add_child(_head_group)
	var head := _part(_head_group, "Head", _sphere(0.112), skin, Vector3(0.0, 0.892, 0.048) - hp)
	head.scale = Vector3(0.92, 0.98, 1.02)
	# Neck gaiter pulled up over the chin, leaving a strip of skin at the nose.
	var gaiter := _part(_head_group, "Gaiter", _sphere(0.118), dark, Vector3(0.0, 0.800, 0.050) - hp)
	gaiter.scale = Vector3(0.95, 0.56, 0.98)
	# Aerodynamic race helmet: snug shell stretched front-to-back with a low
	# aero tail over the nape rather than a balloon around the head.
	var helmet := _part(_head_group, "Helmet", _sphere(0.143), helmet_white, Vector3(0.0, 0.928, 0.028) - hp)
	helmet.scale = Vector3(0.92, 0.99, 1.12)
	var tail := _part(_head_group, "HelmetTail", _sphere(0.105), helmet_white, Vector3(0.0, 0.918, -0.070) - hp)
	tail.scale = Vector3(0.72, 0.68, 0.92)
	# Flush vent slits, soft ear pads and a thin dark stripe over the helmet.
	for side in [-1.0, 1.0]:
		var ear_pad := _part(_head_group, "EarPad", _sphere(0.050), helmet_stripe, Vector3(0.122 * side, 0.900, 0.032) - hp)
		ear_pad.scale = Vector3(0.52, 1.20, 1.02)
	# Flush dark air vents across the crown of the helmet.
	for vx in [-0.036, 0.0, 0.036]:
		var vent_len := 0.080 if absf(vx) > 0.01 else 0.10
		var vent := _part(_head_group, "HelmetVent", _box(0.014, 0.012, vent_len), helmet_stripe, Vector3(vx, 0.263, 0.018) - hp)
		vent.rotation.x = -0.06
	var strap := TorusMesh.new()
	strap.inner_radius = 0.128
	strap.outer_radius = 0.146
	strap.rings = 24
	strap.ring_segments = 8
	var strap_node := _part(_head_group, "GoggleStrap", strap, dark, Vector3(0.0, 0.922, 0.028) - hp)
	strap_node.scale = Vector3(0.95, 1.0, 1.15)
	var stripe_mesh := TorusMesh.new()
	stripe_mesh.inner_radius = 0.140
	stripe_mesh.outer_radius = 0.147
	stripe_mesh.rings = 28
	stripe_mesh.ring_segments = 6
	var stripe := _part(_head_group, "HelmetStripe", stripe_mesh, helmet_stripe, Vector3(0.0, 0.928, 0.028) - hp)
	stripe.rotation.x = PI * 0.5
	# Wraparound mirrored goggles: white frame with a glossy lens shell that
	# sits proud of the helmet brow so the full lens band reads from the front.
	var frame := _part(_head_group, "GoggleFrame", _sphere(0.136), helmet_white, Vector3(0.0, 0.916, 0.120) - hp)
	frame.scale = Vector3(1.00, 0.46, 0.64)
	var goggles := _part(_head_group, "Goggles", _sphere(0.133), lens, Vector3(0.0, 0.916, 0.132) - hp)
	goggles.scale = Vector3(0.90, 0.38, 0.60)
	goggles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# ----- ski poles tucked under the arms, trailing behind the hips
	for side in [-1.0, 1.0]:
		var pole_pivot := Node3D.new()
		pole_pivot.name = "PolePivot"
		pole_pivot.position = Vector3(0.242 * side, 0.132, 0.334)
		torso.add_child(pole_pivot)
		# Local shaft direction ~ (0, 0.57, 0.82); the torso's forward tuck
		# turns it into a near-horizontal pole pointing back and down.
		var theta := 0.97
		var axis := Vector3(0.0, cos(theta), sin(theta))
		var grip := _part(pole_pivot, "PoleGrip", _cylinder(0.024, 0.026, 0.13), dark, axis * 0.02)
		grip.rotation.x = theta
		var pole := _part(pole_pivot, "Pole", _cylinder(0.011, 0.014, 1.25), metal, -axis * 0.52)
		pole.rotation.x = theta
		var basket := _part(pole_pivot, "PoleBasket", _cylinder(0.048, 0.048, 0.016), dark, -axis * 1.06)
		basket.rotation.x = theta
		_poles.append(pole_pivot)

func _limb(r_top: float, r_bottom: float, length: float) -> ArrayMesh:
	# Lofted limb along Y with rounded ends and a gentle muscle taper.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs := 14
	var cap := 3
	var y_bot := -length * 0.5 + r_bottom
	var y_top := length * 0.5 - r_top
	var rings: Array = []  # [y, radius]
	for i in range(cap - 1, 0, -1):
		var a := (PI * 0.5) * float(i) / float(cap)
		rings.append([y_bot - r_bottom * sin(a), r_bottom * cos(a)])
	for i in range(5):
		var t := float(i) / 4.0
		rings.append([lerpf(y_bot, y_top, t), lerpf(r_bottom, r_top, t) * (1.0 + 0.04 * sin(t * PI))])
	for i in range(1, cap):
		var a := (PI * 0.5) * float(i) / float(cap)
		rings.append([y_top + r_top * sin(a), r_top * cos(a)])
	for ri in range(rings.size()):
		var ry: float = rings[ri][0]
		var rr: float = rings[ri][1]
		for s in range(segs + 1):
			var a := TAU * float(s) / float(segs)
			st.set_uv(Vector2(float(s) / float(segs), (ry + length * 0.5) / length))
			st.add_vertex(Vector3(cos(a) * rr, ry, sin(a) * rr))
	var stride := segs + 1
	for ri in range(rings.size() - 1):
		for s in range(segs):
			var a := ri * stride + s
			var b := a + 1
			var c := (ri + 1) * stride + s
			var d := c + 1
			st.add_index(a)
			st.add_index(b)
			st.add_index(c)
			st.add_index(b)
			st.add_index(d)
			st.add_index(c)
	# Rounded end caps as triangle fans.
	var base := rings.size() * stride
	var bot_center := base
	st.set_uv(Vector2(0.5, 0.0))
	st.add_vertex(Vector3(0.0, -length * 0.5, 0.0))
	var top_center := base + 1
	st.set_uv(Vector2(0.5, 1.0))
	st.add_vertex(Vector3(0.0, length * 0.5, 0.0))
	var top_ring := (rings.size() - 1) * stride
	for s in range(segs):
		st.add_index(bot_center)
		st.add_index(s + 1)
		st.add_index(s)
		st.add_index(top_center)
		st.add_index(top_ring + s)
		st.add_index(top_ring + s + 1)
	st.generate_normals()
	return st.commit()

func _torso_panel_color(a: float, y: float) -> Color:
	# Colour-blocked race suit: red body, navy side panels under the arms, a
	# white chest band and white shoulder yoke.
	var navy := Color(0.052, 0.064, 0.110)
	var white := Color(0.90, 0.925, 0.96)
	var side := absf(cos(a))
	var front := sin(a)
	if y >= 0.585:
		return white
	if y >= 0.425 and y <= 0.515 and (side > 0.78 or front > 0.15):
		return white
	if side > 0.78:
		return navy
	return suit_color

func _torso_vert(st: SurfaceTool, p: Vector3, n: Vector3, col: Color, uv: Vector2) -> void:
	st.set_color(col)
	st.set_normal(n)
	st.set_uv(uv)
	st.add_vertex(p)

func _make_torso_mesh() -> ArrayMesh:
	# Built face-by-face from a lofted grid with analytic smooth normals, so the
	# colour-blocked panels have crisp seams while the shading stays smooth.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# y, half-width, half-depth: tapered waist to broad chest and shoulders.
	var rings := [
		[0.00, 0.140, 0.095],
		[0.12, 0.142, 0.096],
		[0.26, 0.165, 0.110],
		[0.38, 0.188, 0.122],
		[0.45, 0.200, 0.126],
		[0.52, 0.208, 0.124],
		[0.58, 0.214, 0.118],
		[0.64, 0.206, 0.110],
		[0.70, 0.176, 0.096],
		[0.755, 0.092, 0.074],
	]
	var segs := 20
	var rc := rings.size()
	var pos: Array = []
	var nrm: Array = []
	for ri in range(rc):
		var ry: float = rings[ri][0]
		var rx: float = rings[ri][1]
		var rz: float = rings[ri][2]
		var prow: Array = []
		for s in range(segs):
			var a := TAU * float(s) / float(segs)
			prow.append(Vector3(cos(a) * rx, ry, sin(a) * rz))
		pos.append(prow)
		var r_prev: int = maxi(ri - 1, 0)
		var r_next: int = mini(ri + 1, rc - 1)
		var dy := maxf(float(rings[r_next][0]) - float(rings[r_prev][0]), 0.0001)
		var drx := (float(rings[r_next][1]) - float(rings[r_prev][1])) / dy
		var drz := (float(rings[r_next][2]) - float(rings[r_prev][2])) / dy
		var nrow: Array = []
		for s in range(segs):
			var a := TAU * float(s) / float(segs)
			var ta := Vector3(-sin(a) * rx, 0.0, cos(a) * rz)
			var ty := Vector3(cos(a) * drx, 1.0, sin(a) * drz)
			var n := ta.cross(ty)
			if n.dot(Vector3(cos(a), 0.0, sin(a))) < 0.0:
				n = -n
			nrow.append(n.normalized())
		nrm.append(nrow)
	var navy_lin := Color(0.052, 0.064, 0.110).srgb_to_linear()
	var white_lin := Color(0.90, 0.925, 0.96).srgb_to_linear()
	for ri in range(rc - 1):
		var y0: float = rings[ri][0]
		var y1: float = rings[ri + 1][0]
		var y_mid := (y0 + y1) * 0.5
		for s in range(segs):
			var n := (s + 1) % segs
			var a_mid := TAU * (float(s) + 0.5) / float(segs)
			var col := _torso_panel_color(a_mid, y_mid).srgb_to_linear()
			var uv00 := Vector2(float(s) / float(segs) * 2.0, y0 / 0.755)
			var uv01 := Vector2(float(s + 1) / float(segs) * 2.0, y0 / 0.755)
			var uv10 := Vector2(float(s) / float(segs) * 2.0, y1 / 0.755)
			var uv11 := Vector2(float(s + 1) / float(segs) * 2.0, y1 / 0.755)
			_torso_vert(st, pos[ri][s], nrm[ri][s], col, uv00)
			_torso_vert(st, pos[ri][n], nrm[ri][n], col, uv01)
			_torso_vert(st, pos[ri + 1][s], nrm[ri + 1][s], col, uv10)
			_torso_vert(st, pos[ri][n], nrm[ri][n], col, uv01)
			_torso_vert(st, pos[ri + 1][n], nrm[ri + 1][n], col, uv11)
			_torso_vert(st, pos[ri + 1][s], nrm[ri + 1][s], col, uv10)
	# Bottom and top caps.
	var top_y: float = rings[rc - 1][0]
	for s in range(segs):
		var n := (s + 1) % segs
		_torso_vert(st, Vector3.ZERO, Vector3.DOWN, navy_lin, Vector2(0.5, 0.0))
		_torso_vert(st, pos[0][n], nrm[0][n], navy_lin, Vector2(float(s + 1) / float(segs) * 2.0, 0.0))
		_torso_vert(st, pos[0][s], nrm[0][s], navy_lin, Vector2(float(s) / float(segs) * 2.0, 0.0))
		_torso_vert(st, Vector3(0.0, top_y, 0.0), Vector3.UP, white_lin, Vector2(0.5, 1.0))
		_torso_vert(st, pos[rc - 1][s], nrm[rc - 1][s], white_lin, Vector2(float(s) / float(segs) * 2.0, 1.0))
		_torso_vert(st, pos[rc - 1][n], nrm[rc - 1][n], white_lin, Vector2(float(s + 1) / float(segs) * 2.0, 1.0))
	return st.commit()

func _limb_panel(r_top: float, r_bottom: float, length: float, base_color: Color, stripe_color: Color, side: float) -> ArrayMesh:
	# Lofted racing pants limb with a contrast stripe down the outer side.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs := 18
	var cap := 3
	var y_bot := -length * 0.5 + r_bottom
	var y_top := length * 0.5 - r_top
	var rings: Array = []
	for i in range(cap - 1, 0, -1):
		var a := (PI * 0.5) * float(i) / float(cap)
		rings.append([y_bot - r_bottom * sin(a), r_bottom * cos(a)])
	for i in range(5):
		var t := float(i) / 4.0
		rings.append([lerpf(y_bot, y_top, t), lerpf(r_bottom, r_top, t) * (1.0 + 0.04 * sin(t * PI))])
	for i in range(1, cap):
		var a := (PI * 0.5) * float(i) / float(cap)
		rings.append([y_top + r_top * sin(a), r_top * cos(a)])
	for ri in range(rings.size()):
		var ry: float = rings[ri][0]
		var rr: float = rings[ri][1]
		for s in range(segs + 1):
			var a := TAU * float(s) / float(segs)
			# Contrast stripe sweeps down the outer-rear of each leg so it
			# reads from the chase camera and from the front-side.
			var outward := cos(a) * side * 0.74 - sin(a) * 0.67
			if outward > 0.80:
				st.set_color(stripe_color.srgb_to_linear())
			else:
				st.set_color(base_color.srgb_to_linear())
			st.set_uv(Vector2(float(s) / float(segs), (ry + length * 0.5) / length))
			st.add_vertex(Vector3(cos(a) * rr, ry, sin(a) * rr))
	var stride := segs + 1
	for ri in range(rings.size() - 1):
		for s in range(segs):
			var a := ri * stride + s
			var b := a + 1
			var c := (ri + 1) * stride + s
			var d := c + 1
			st.add_index(a)
			st.add_index(b)
			st.add_index(c)
			st.add_index(b)
			st.add_index(d)
			st.add_index(c)
	var base := rings.size() * stride
	var bot_center := base
	st.set_color(base_color.srgb_to_linear())
	st.set_uv(Vector2(0.5, 0.0))
	st.add_vertex(Vector3(0.0, -length * 0.5, 0.0))
	var top_center := base + 1
	st.set_color(base_color.srgb_to_linear())
	st.set_uv(Vector2(0.5, 1.0))
	st.add_vertex(Vector3(0.0, length * 0.5, 0.0))
	var top_ring := (rings.size() - 1) * stride
	for s in range(segs):
		st.add_index(bot_center)
		st.add_index(s + 1)
		st.add_index(s)
		st.add_index(top_center)
		st.add_index(top_ring + s)
		st.add_index(top_ring + s + 1)
	st.generate_normals()
	return st.commit()

func _make_boot_mesh() -> ArrayMesh:
	# Lofted ski-boot shell: rounded heel cup, rising ankle, sloping instep and
	# tapered toe box instead of a pair of boxes.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# z, half-width, bottom y, top y (relative to FEET_Y)
	var stations := [
		[-0.130, 0.038, 0.058, 0.106],
		[-0.112, 0.054, 0.048, 0.134],
		[-0.070, 0.064, 0.048, 0.152],
		[-0.010, 0.066, 0.048, 0.158],
		[0.050, 0.065, 0.048, 0.150],
		[0.110, 0.063, 0.048, 0.134],
		[0.165, 0.059, 0.049, 0.114],
		[0.208, 0.051, 0.052, 0.094],
		[0.236, 0.036, 0.058, 0.078],
		[0.248, 0.016, 0.064, 0.072],
	]
	var segs := 12
	for si in range(stations.size()):
		var z: float = stations[si][0]
		var w: float = stations[si][1]
		var b: float = stations[si][2]
		var t: float = stations[si][3]
		var cy := (b + t) * 0.5
		var hh := (t - b) * 0.5
		for s in range(segs):
			var a := TAU * float(s) / float(segs)
			var ca := cos(a)
			var sa := sin(a)
			# Superellipse ring: flat sole, rounded upper.
			var rx := signf(ca) * pow(absf(ca), 0.72) * w
			var ry := signf(sa) * pow(absf(sa), 0.72) * hh
			st.set_uv(Vector2(float(s) / float(segs), (z + 0.13) / 0.378))
			st.add_vertex(Vector3(rx, cy + ry, z))
	for si in range(stations.size() - 1):
		for s in range(segs):
			var n := (s + 1) % segs
			var a := si * segs + s
			var b2 := si * segs + n
			var c := (si + 1) * segs + s
			var d := (si + 1) * segs + n
			st.add_index(a)
			st.add_index(c)
			st.add_index(b2)
			st.add_index(b2)
			st.add_index(c)
			st.add_index(d)
	for end in range(2):
		var si := 0 if end == 0 else stations.size() - 1
		var zc: float = stations[si][0]
		var yc: float = (stations[si][2] + stations[si][3]) * 0.5
		var center := stations.size() * segs + end
		st.set_uv(Vector2(0.5, 0.5))
		st.add_vertex(Vector3(0.0, yc, zc))
		var base := si * segs
		for s in range(segs):
			var n := (s + 1) % segs
			if end == 0:
				st.add_index(center)
				st.add_index(base + s)
				st.add_index(base + n)
			else:
				st.add_index(center)
				st.add_index(base + n)
				st.add_index(base + s)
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
	var side_col := Color(0.07, 0.08, 0.10)
	var base_col := Color(0.09, 0.10, 0.13)
	var top_white := Color(0.93, 0.95, 0.98)
	var top_red := Color(0.80, 0.13, 0.11)
	for i in range(stations.size()):
		var z: float = stations[i][0]
		var w: float = stations[i][1]
		var lift: float = stations[i][2]
		var t: float = thick * (1.0 - 0.4 * clampf((z - 0.8) / 0.23, 0.0, 1.0))
		var top_y := lift + t
		# Top sheet: three longitudinal columns so the centre graphic stripe shows.
		var cols := [-w, -w * 0.32, w * 0.32, w]
		var col_colors := [top_white, top_red, top_white]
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
	n.frequency = 0.11
	n.fractal_type = FastNoiseLite.FRACTAL_FBM
	n.fractal_octaves = 2
	n.fractal_gain = 0.5
	var t := NoiseTexture2D.new()
	t.width = 128
	t.height = 128
	t.seamless = true
	t.as_normal_map = true
	t.bump_strength = 1.8
	t.generate_mipmaps = true
	t.noise = n
	_fabric_normal_cache = t
	return t

func _fabric_albedo_tex() -> NoiseTexture2D:
	if _fabric_albedo_cache != null:
		return _fabric_albedo_cache
	var n := FastNoiseLite.new()
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.frequency = 0.08
	n.fractal_type = FastNoiseLite.FRACTAL_FBM
	n.fractal_octaves = 2
	var ramp := Gradient.new()
	ramp.set_color(0, Color(0.93, 0.93, 0.93))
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
	m.normal_scale = normal_scale * 0.55
	m.uv1_scale = Vector3(2.2, 2.2, 2.2)
	return m

func _cloth_vc(roughness: float, normal_scale: float = 0.5, rim: float = 0.25) -> StandardMaterial3D:
	# Cloth whose colour comes from vertex colours (suit panels, leg stripes).
	var m := _cloth(Color(1.0, 1.0, 1.0), roughness, normal_scale, rim)
	m.vertex_color_use_as_albedo = true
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

## Procedural movement. `lean` is the controller's turn-lean intent (positive
## when turning right). Feet and skis stay planted; the torso leans and
## counter-twists from the hips, the head stays level and looks into the turn.
func animate(delta: float, steer: float, speed_ratio: float, grounded: bool, lean: float = 0.0) -> void:
	_anim_time += delta * (1.0 + speed_ratio * 5.0)
	_land_impulse = lerpf(_land_impulse, 0.0, clampf(7.0 * delta, 0.0, 1.0))
	var p := clampf(10.0 * delta, 0.0, 1.0)
	var q := clampf(7.0 * delta, 0.0, 1.0)

	# Skis lead the turn, bank onto their edges and drive off the inside edge.
	if _skis_root != null:
		var target_yaw := -steer * 0.20 if grounded else -steer * 0.08
		var target_bank := steer * 0.24 if grounded else steer * 0.04
		_skis_root.rotation.y = lerpf(_skis_root.rotation.y, target_yaw, p)
		_skis_root.rotation.z = lerpf(_skis_root.rotation.z, target_bank, clampf(9.0 * delta, 0.0, 1.0))
		# Bank around the downhill edges: lifting the root by the low-side drop
		# keeps both skis on the snow instead of digging one under the piste.
		_skis_root.position.y = 0.17 * absf(sin(_skis_root.rotation.z))

	# Inside knee drives toward the turn; both knees absorb landings.
	for leg in _legs:
		var side: float = leg["side"]
		var inside := clampf(-steer * side, 0.0, 1.0) * (1.0 if grounded else 0.25)
		var inside_dir := -signf(steer)
		var shift_x := inside_dir * 0.055 * inside
		var drop := 0.028 * inside + 0.05 * _land_impulse
		var knee: MeshInstance3D = leg["knee"]
		var shin: MeshInstance3D = leg["shin"]
		var thigh: MeshInstance3D = leg["thigh"]
		var knee_base: Vector3 = leg["knee_pos"]
		var shin_base: Vector3 = leg["shin_pos"]
		var thigh_base: Vector3 = leg["thigh_pos"]
		knee.position = knee.position.lerp(knee_base + Vector3(shift_x * 1.25, -drop * 0.9, 0.0), p)
		shin.position = shin.position.lerp(shin_base + Vector3(shift_x * 0.85, -drop * 0.45, 0.0), p)
		thigh.position = thigh.position.lerp(thigh_base + Vector3(shift_x * 0.35, 0.0, 0.0), p)

	# Poles sway slightly with the turn and tuck tighter at speed.
	for i in range(_poles.size()):
		var sway := sin(_anim_time * 2.2 + float(i) * 0.7) * 0.03
		sway += 0.05 * steer * (1.0 if i == 0 else -0.4)
		if not grounded:
			sway *= 0.4
		_poles[i].rotation.x = lerpf(_poles[i].rotation.x, sway, q)

	if _torso_group != null:
		var target_tuck := 0.30 + 0.07 * speed_ratio + 0.24 * _land_impulse
		if not grounded:
			target_tuck = 0.22
		_torso_group.rotation.x = lerpf(_torso_group.rotation.x, target_tuck, clampf(6.0 * delta, 0.0, 1.0))
		_torso_group.rotation.y = lerpf(_torso_group.rotation.y, steer * 0.10 if grounded else steer * 0.03, q)
		# Upper body leans into the turn around the hips and shifts weight
		# toward the inside, while the legs and feet stay planted.
		var torso_lean := lean * 0.44 if grounded else lean * 0.25
		_torso_group.rotation.z = lerpf(_torso_group.rotation.z, torso_lean, q)
		_torso_group.position.x = lerpf(_torso_group.position.x, -lean * 0.20, q)
		var bob := sin(_anim_time * 1.7) * 0.008 * speed_ratio if grounded else 0.0
		_torso_group.position.y = lerpf(_torso_group.position.y, -0.02 + bob - 0.12 * _land_impulse, clampf(8.0 * delta, 0.0, 1.0))

	if _head_group != null:
		# Keep the eyes level with the horizon and look into the turn.
		var torso_roll := _torso_group.rotation.z + body.rotation.z if _torso_group != null else 0.0
		var level := clampf(-torso_roll * 0.85, -0.4, 0.4)
		_head_group.rotation.z = lerpf(_head_group.rotation.z, level, p)
		var torso_pitch := _torso_group.rotation.x if _torso_group != null else 0.0
		_head_group.rotation.x = lerpf(_head_group.rotation.x, -torso_pitch * 0.48, q)
		_head_group.rotation.y = lerpf(_head_group.rotation.y, -steer * 0.20 * (0.35 + 0.65 * speed_ratio), q)
