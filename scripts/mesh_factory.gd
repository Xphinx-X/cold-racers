extends RefCounted
class_name MeshFactory

## Procedural meshes for the mountain environment. Everything is generated in
## code so the project ships without large external art assets.

static func make_rock_mesh(seed_value: float, radius: float = 1.6) -> ArrayMesh:
	var sphere := SphereMesh.new()
	sphere.radius = radius
	sphere.height = radius * 2.0
	sphere.radial_segments = 24
	sphere.rings = 14
	var arrays := sphere.get_mesh_arrays()
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]

	var positions: Array[Vector3] = []
	var colors: Array[Color] = []
	for v in verts:
		var d := v.normalized()
		# Fractured boulder: broad lobes, sharp clefts and broken facets rather
		# than a smooth melted lump.
		var lobes := 0.26 * sin(d.x * 4.1 + seed_value) * cos(d.z * 3.3 + seed_value * 1.3) \
			+ 0.22 * sin(d.y * 5.3 + seed_value * 1.7 + d.x * 2.1) \
			+ 0.16 * sin((d.x + d.z) * 7.3 + d.y * 4.7 + seed_value * 0.7)
		var clefts := -0.20 * absf(sin(d.x * 3.1 + d.y * 2.3 + seed_value * 2.0)) \
			- 0.15 * absf(sin(d.z * 4.3 - d.y * 1.9 + seed_value * 0.9))
		var k := clampf(1.0 + lobes + clefts + 0.08, 0.56, 1.30)
		positions.append(Vector3(v.x * k, v.y * k * 0.80, v.z * k))
		colors.append(_rock_color(d, seed_value))

	# Unindexed triangles + flat normals give faceted, chiselled boulders.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(0, indices.size(), 3):
		for k in range(3):
			var idx := indices[i + k]
			st.set_color(colors[idx])
			st.add_vertex(positions[idx])
	st.generate_normals()
	return st.commit()

static func _rock_color(d: Vector3, seed_value: float) -> Color:
	var rock_dark := Color(0.11, 0.115, 0.14)
	var rock_light := Color(0.30, 0.29, 0.30)
	var rock_t := 0.5 + 0.5 * sin(d.x * 7.0 + d.z * 5.0 + seed_value)
	var base := rock_dark.lerp(rock_light, rock_t)
	var warm := 0.5 + 0.5 * sin(d.y * 4.0 + seed_value * 1.3)
	return base.lerp(Color(0.33, 0.27, 0.22), warm * 0.26)

static func make_pine_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)

	_add_cylinder(st, 0.0, 0.17, 0.09, 1.9, 7, Color(0.19, 0.13, 0.085))

	var dark := Color(0.030, 0.080, 0.050)
	var mid := Color(0.048, 0.118, 0.068)
	var tip := Color(0.072, 0.160, 0.090)

	# Eleven overlapping, irregular branch tiers give a fuller spruce silhouette
	# with a tapering leader at the crown (base y, radius, height).
	var tiers := [
		[0.70, 1.34, 1.05],
		[1.20, 1.27, 1.02],
		[1.68, 1.19, 1.00],
		[2.14, 1.11, 0.98],
		[2.58, 1.03, 0.96],
		[3.00, 0.94, 0.94],
		[3.42, 0.85, 0.92],
		[3.84, 0.75, 0.90],
		[4.26, 0.63, 0.88],
		[4.68, 0.49, 0.86],
		[5.08, 0.33, 0.78],
	]
	for ti in range(tiers.size()):
		var base_y: float = tiers[ti][0]
		var radius: float = tiers[ti][1]
		var height: float = tiers[ti][2]
		_add_pine_tier(st, base_y, radius, height, 13, ti, dark, mid, tip)

	st.generate_normals()
	return st.commit()

static func _add_pine_tier(st: SurfaceTool, base_y: float, radius: float, height: float, segments: int, tier_index: float, dark: Color, mid: Color, tip: Color) -> void:
	var inner_r := radius * 0.13
	var inner_y := base_y + height
	var under_r := radius * 0.11
	var under_y := base_y + height * 0.74
	var inner: Array[Vector3] = []
	var inner_under: Array[Vector3] = []
	var outer: Array[Vector3] = []
	for s in range(segments):
		var a := TAU * float(s) / float(segments) + float(tier_index) * 0.37
		inner.append(Vector3(cos(a) * inner_r, inner_y, sin(a) * inner_r))
		inner_under.append(Vector3(cos(a) * under_r, under_y, sin(a) * under_r))
		# Irregular branch lengths with drooping tips give a natural ragged rim.
		var len_t := 0.84 + 0.16 * sin(float(s) * 2.15 + float(tier_index) * 1.7)
		len_t += 0.08 * sin(float(s) * 4.3 + float(tier_index) * 0.9)
		var r_out := radius * len_t
		var y_out := base_y - 0.06 + 0.09 * sin(float(s) * 1.7 + float(tier_index) * 0.8)
		outer.append(Vector3(cos(a) * r_out, y_out, sin(a) * r_out))

	# Lower tiers sit in the tree's own shade; the crown catches more light.
	var shade := clampf(0.72 + 0.28 * clampf(base_y / 5.0, 0.0, 1.0), 0.70, 1.0)
	for s in range(segments):
		var n := (s + 1) % segments
		var rim_col := mid.lerp(tip, 0.55 + 0.35 * sin(float(s) * 1.3 + float(tier_index))) * shade
		var under_col := dark * (0.66 * shade)
		# Top surface (snow-catching side).
		_add_tri(st, inner[s], outer[s], inner[n], dark, rim_col, dark)
		_add_tri(st, inner[n], outer[s], outer[n], dark, rim_col, rim_col)
		# Underside, slightly below the top shell.
		_add_tri(st, inner_under[s], inner_under[n], outer[s], under_col, under_col, under_col)
		_add_tri(st, inner_under[n], outer[n], outer[s], under_col, under_col, under_col)

static func _add_cylinder(st: SurfaceTool, base_y: float, bottom_radius: float, top_radius: float, height: float, segments: int, color: Color) -> void:
	for i in range(segments):
		var a0 := TAU * float(i) / float(segments)
		var a1 := TAU * float(i + 1) / float(segments)
		var p0 := Vector3(cos(a0) * bottom_radius, base_y, sin(a0) * bottom_radius)
		var p1 := Vector3(cos(a1) * bottom_radius, base_y, sin(a1) * bottom_radius)
		var q0 := Vector3(cos(a0) * top_radius, base_y + height, sin(a0) * top_radius)
		var q1 := Vector3(cos(a1) * top_radius, base_y + height, sin(a1) * top_radius)
		_add_tri(st, p0, p1, q1, color, color, color)
		_add_tri(st, p0, q1, q0, color, color, color)

static func _add_tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, ca: Color, cb: Color, cc: Color) -> void:
	st.set_color(ca)
	st.add_vertex(a)
	st.set_color(cb)
	st.add_vertex(b)
	st.set_color(cc)
	st.add_vertex(c)

## Packs snow-shader data (piste mask + 16-bit lateral coordinate) as colour.
static func _snow_data(lat: float, piste: float = 1.0) -> Color:
	var scaled := clampf(lat, 0.0, 1.0) * 255.0
	return Color(piste, floor(scaled) / 255.0, scaled - floor(scaled), 1.0)

static func make_ramp_mesh(width: float, length: float, height: float) -> ArrayMesh:
	var hw := width * 0.5
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var left_top := _snow_data(0.0)
	var right_top := _snow_data(1.0)
	# Sides, back slope and underside use powder snow data so they read as snow.
	var bank_side := _snow_data(0.5, 0.0)

	# The kicker is a closed snow wedge: behind the lip a steep (~55 degree)
	# back face runs down into the hillside and the base sits below the terrain,
	# so there is no visible gap from the side, behind or underneath. The back
	# face is steeper than the controller's floor limit, so riding off the lip
	# still becomes a jump instead of sticking to the back face.
	var back_tan := 1.43
	var back_run := (height + 0.27 * length + 1.6) / (back_tan - 0.27)
	var back_z := length + back_run
	var back_y := -(0.27 * back_z + 1.6)
	var front_base_y := -1.2

	# Top deck: low at z = 0, high at z = length.
	var fl := Vector3(-hw, 0.0, 0.0)
	var fr := Vector3(hw, 0.0, 0.0)
	var tl := Vector3(-hw, height, length)
	var tr := Vector3(hw, height, length)
	_add_tri(st, fl, fr, tr, left_top, right_top, right_top)
	_add_tri(st, fl, tr, tl, left_top, right_top, left_top)

	# Base corners buried in the slope.
	var fl_b := Vector3(-hw, front_base_y, 0.0)
	var fr_b := Vector3(hw, front_base_y, 0.0)
	var bl_b := Vector3(-hw, back_y, back_z)
	var br_b := Vector3(hw, back_y, back_z)

	# Back slope down from the lip into the hill.
	_add_tri(st, tl, tr, br_b, bank_side, bank_side, bank_side)
	_add_tri(st, tl, br_b, bl_b, bank_side, bank_side, bank_side)
	# Left side wall.
	_add_tri(st, fl_b, fl, tl, bank_side, bank_side, bank_side)
	_add_tri(st, fl_b, tl, bl_b, bank_side, bank_side, bank_side)
	# Right side wall.
	_add_tri(st, fr_b, tr, fr, bank_side, bank_side, bank_side)
	_add_tri(st, fr_b, br_b, tr, bank_side, bank_side, bank_side)
	# Underside.
	_add_tri(st, fl_b, bl_b, br_b, bank_side, bank_side, bank_side)
	_add_tri(st, fl_b, br_b, fr_b, bank_side, bank_side, bank_side)

	st.generate_normals()
	return st.commit()

static func make_mountain_range() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 987654
	var peaks := 92
	for i in range(peaks):
		var angle := TAU * float(i) / float(peaks) + rng.randf_range(-0.04, 0.04)
		var dist := rng.randf_range(800.0, 1320.0)
		var base_center := Vector3(cos(angle) * dist, -230.0, 80.0 + sin(angle) * dist)
		var peak_h := rng.randf_range(220.0, 430.0)
		var base_r := rng.randf_range(230.0, 440.0)
		_add_mountain(st, base_center, base_r, peak_h, angle)

	st.generate_normals()
	return st.commit()

static func _add_mountain(st: SurfaceTool, base_center: Vector3, base_radius: float, height: float, seed_angle: float) -> void:
	var segments := 18
	var levels := 7
	var rings: Array = []
	for l in range(levels):
		var t := float(l) / float(levels)
		var y := base_center.y + height * pow(t, 1.15)
		var r := base_radius * (1.0 - t * 0.80)
		var ring: Array = []
		for s in range(segments):
			var a := TAU * float(s) / float(segments) + seed_angle
			# Broad buttresses, spurs and finer gullies break up the cone shape.
			var buttress := 0.20 * sin(a * 3.0 + seed_angle * 4.0) * (1.0 - t)
			var spur := 0.16 * sin(a * 5.0 + seed_angle * 6.0 + float(l) * 0.8) * (1.0 - 0.45 * t)
			var gully := 0.09 * sin(a * 9.0 + seed_angle * 9.0 + float(l) * 1.4)
			var rr := r * (0.86 + buttress + spur + gully * (0.40 + 0.60 * (1.0 - t)))
			# Ridge crests wander up and down instead of forming flat rings.
			var ridge := height * 0.09 * sin(a * 2.0 + seed_angle * 2.6 + float(l) * 0.9) * t * (1.0 - t) * 2.4
			ring.append(Vector3(base_center.x + cos(a) * rr, y + ridge, base_center.z + sin(a) * rr))
		rings.append(ring)
	var apex := Vector3(
		base_center.x + cos(seed_angle * 2.1) * base_radius * 0.05,
		base_center.y + height,
		base_center.z + sin(seed_angle * 2.1) * base_radius * 0.05)
	# Snow caps the upper half; rock faces stay exposed on the lower flanks.
	var snow_line := base_center.y + height * 0.54

	for l in range(levels - 1):
		for s in range(segments):
			var a0: Vector3 = rings[l][s]
			var a1: Vector3 = rings[l][(s + 1) % segments]
			var b0: Vector3 = rings[l + 1][s]
			var b1: Vector3 = rings[l + 1][(s + 1) % segments]
			_add_mountain_tri(st, a0, a1, b1, snow_line)
			_add_mountain_tri(st, a0, b1, b0, snow_line)
	var top: Array = rings[levels - 1]
	for s in range(segments):
		var p0: Vector3 = top[s]
		var p1: Vector3 = top[(s + 1) % segments]
		_add_mountain_tri(st, p0, p1, apex, snow_line)

static func _mountain_color(y: float, snow_line: float) -> Color:
	var t := smoothstep(snow_line - 45.0, snow_line + 55.0, y)
	return Color(t, t, t)

static func _add_mountain_tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, snow_line: float) -> void:
	_add_tri(st, a, b, c, _mountain_color(a.y, snow_line), _mountain_color(b.y, snow_line), _mountain_color(c.y, snow_line))
