extends RefCounted
class_name MeshFactory

## Procedural meshes for the mountain environment. Everything is generated in
## code so the project ships without large external art assets.

static func make_rock_mesh(seed_value: float, radius: float = 1.6) -> ArrayMesh:
	var sphere := SphereMesh.new()
	sphere.radius = radius
	sphere.height = radius * 2.0
	sphere.radial_segments = 32
	sphere.rings = 20
	var arrays := sphere.get_mesh_arrays()
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]

	var positions: Array[Vector3] = []
	var colors: Array[Color] = []
	for v in verts:
		var d := v.normalized()
		# Fractured boulder: broad lobes, sharp clefts, chiselled ridges and
		# broken fracture planes rather than a smooth melted lump.
		var lobes := 0.26 * sin(d.x * 4.1 + seed_value) * cos(d.z * 3.3 + seed_value * 1.3) \
			+ 0.22 * sin(d.y * 5.3 + seed_value * 1.7 + d.x * 2.1) \
			+ 0.16 * sin((d.x + d.z) * 7.3 + d.y * 4.7 + seed_value * 0.7)
		var clefts := -0.20 * absf(sin(d.x * 3.1 + d.y * 2.3 + seed_value * 2.0)) \
			- 0.15 * absf(sin(d.z * 4.3 - d.y * 1.9 + seed_value * 0.9))
		var ridges := 0.075 * (1.0 - absf(sin(d.x * 8.3 + d.y * 5.1 + seed_value * 1.9))) \
			+ 0.055 * (1.0 - absf(sin(d.z * 9.7 - d.x * 3.9 + d.y * 6.3 + seed_value * 0.4)))
		var fracture := 0.06 * sin(d.z * 12.0 + d.y * 7.0 + seed_value * 3.0) * sin(d.x * 6.0 - seed_value)
		var k := clampf(1.0 + lobes + clefts + ridges + fracture - 0.02, 0.55, 1.32)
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
	var rock_dark := Color(0.085, 0.090, 0.115)
	var rock_light := Color(0.235, 0.225, 0.245)
	var rock_t := 0.5 + 0.5 * sin(d.x * 7.0 + d.z * 5.0 + seed_value)
	var base := rock_dark.lerp(rock_light, rock_t)
	var warm := 0.5 + 0.5 * sin(d.y * 4.0 + seed_value * 1.3)
	return base.lerp(Color(0.30, 0.24, 0.20), warm * 0.28)

static func make_pine_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)

	_add_cylinder(st, 0.0, 0.18, 0.09, 1.9, 8, Color(0.17, 0.115, 0.075))

	var dark := Color(0.020, 0.062, 0.040)
	var mid := Color(0.038, 0.105, 0.062)
	var tip := Color(0.070, 0.155, 0.088)

	# Twelve overlapping, irregular branch tiers give a fuller spruce silhouette
	# with a tapering leader at the crown (base y, radius, height).
	var tiers := [
		[0.62, 1.42, 1.04],
		[1.04, 1.36, 1.02],
		[1.46, 1.29, 1.00],
		[1.88, 1.21, 0.98],
		[2.30, 1.13, 0.96],
		[2.71, 1.04, 0.95],
		[3.12, 0.95, 0.93],
		[3.53, 0.86, 0.91],
		[3.94, 0.75, 0.89],
		[4.35, 0.63, 0.87],
		[4.76, 0.49, 0.85],
		[5.14, 0.33, 0.80],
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
		# Irregular branch lengths with staggered, drooping tips give a natural
		# ragged star-shaped rim instead of a clean cone.
		var len_t := 0.80 + 0.20 * sin(float(s) * 2.15 + float(tier_index) * 1.7)
		len_t += 0.11 * sin(float(s) * 4.3 + float(tier_index) * 0.9)
		len_t += 0.06 * sin(float(s) * 6.7 + float(tier_index) * 2.3)
		var r_out := radius * maxf(len_t, 0.50)
		var y_out := base_y - 0.08 + 0.12 * sin(float(s) * 1.7 + float(tier_index) * 0.8)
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
	# Sides, back slope and underside use powder snow data so they read as snow.
	var bank_side := _snow_data(0.5, 0.0)

	# The kicker is a closed sculpted snow wedge: behind the lip a steep
	# (~55 degree) back face runs down into the hillside and the base sits below
	# the terrain, so there is no visible gap from the side, behind or
	# underneath. The back face is steeper than the controller's floor limit,
	# so riding off the lip still becomes a jump instead of sticking to it.
	var back_tan := 1.43
	var back_run := (height + 0.27 * length + 1.6) / (back_tan - 0.27)
	var back_z := length + back_run
	var back_y := -(0.27 * back_z + 1.6)
	var base_extra := 0.45

	# Curved profile: a gentle concave transition that steepens toward the lip
	# like a real terrain-park kicker, crowned across the width.
	var fracs := [0.0, 0.08, 0.18, 0.30, 0.43, 0.56, 0.69, 0.82, 0.92, 1.0]
	var cols := 5
	var deck: Array = []  # per station: Array of Vector3 across the deck
	for fi in range(fracs.size()):
		var f: float = fracs[fi]
		var zf := length * f
		var yf := height * pow(f, 1.26)
		var wf := hw * (0.93 + 0.07 * f)
		var row: Array = []
		for c in range(cols):
			var u := float(c) / float(cols - 1) * 2.0 - 1.0
			var x := u * wf
			var crown := 0.055 * (1.0 - u * u)
			row.append(Vector3(x, yf + crown, zf))
		deck.append(row)

	# Groomed top deck (piste snow data, lateral across the ramp width).
	for fi in range(fracs.size() - 1):
		var row_a: Array = deck[fi]
		var row_b: Array = deck[fi + 1]
		for c in range(cols - 1):
			var lat_a0 := float(c) / float(cols - 1)
			var lat_a1 := float(c + 1) / float(cols - 1)
			_add_tri(st, row_a[c], row_a[c + 1], row_b[c + 1],
				_snow_data(lat_a0), _snow_data(lat_a1), _snow_data(lat_a1))
			_add_tri(st, row_a[c], row_b[c + 1], row_b[c],
				_snow_data(lat_a0), _snow_data(lat_a1), _snow_data(lat_a0))

	# Side walls: battered snow shoulders from the deck edges down into the hill.
	for fi in range(fracs.size() - 1):
		var row_a: Array = deck[fi]
		var row_b: Array = deck[fi + 1]
		for side in [-1.0, 1.0]:
			var ta: Vector3 = row_a[0] if side < 0.0 else row_a[cols - 1]
			var tb: Vector3 = row_b[0] if side < 0.0 else row_b[cols - 1]
			var ba := Vector3(ta.x + side * base_extra, -1.2 - 0.27 * ta.z, ta.z)
			var bb := Vector3(tb.x + side * base_extra, -1.2 - 0.27 * tb.z, tb.z)
			if side < 0.0:
				_add_tri(st, ba, ta, tb, bank_side, bank_side, bank_side)
				_add_tri(st, ba, tb, bb, bank_side, bank_side, bank_side)
			else:
				_add_tri(st, ba, tb, ta, bank_side, bank_side, bank_side)
				_add_tri(st, ba, bb, tb, bank_side, bank_side, bank_side)

	# Back slope down from the lip into the hill.
	var lip_row: Array = deck[fracs.size() - 1]
	var back_btm: Array = []
	for c in range(cols):
		var p: Vector3 = lip_row[c]
		back_btm.append(Vector3(p.x * 1.08, back_y, back_z))
	for c in range(cols - 1):
		_add_tri(st, lip_row[c], lip_row[c + 1], back_btm[c + 1], bank_side, bank_side, bank_side)
		_add_tri(st, lip_row[c], back_btm[c + 1], back_btm[c], bank_side, bank_side, bank_side)

	# Underside between the front and back base lines.
	var fl_b := Vector3(-(hw + base_extra), -1.2, 0.0)
	var fr_b := Vector3(hw + base_extra, -1.2, 0.0)
	var bl_b: Vector3 = back_btm[0]
	var br_b: Vector3 = back_btm[cols - 1]
	_add_tri(st, fl_b, bl_b, br_b, bank_side, bank_side, bank_side)
	_add_tri(st, fl_b, br_b, fr_b, bank_side, bank_side, bank_side)

	st.generate_normals()
	return st.commit()

static func make_mountain_range() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 987654
	# Two layered rings: nearer, lower foothills in front of taller, hazier
	# high peaks so the range has real depth instead of one flat row.
	var layers := [
		[86, 780.0, 1160.0, 180.0, 350.0, 190.0, 360.0, -220.0],
		[64, 1240.0, 1720.0, 340.0, 560.0, 260.0, 460.0, -250.0],
	]
	for layer in layers:
		var peaks: int = layer[0]
		for i in range(peaks):
			var angle := TAU * float(i) / float(peaks) + rng.randf_range(-0.04, 0.04)
			var dist := rng.randf_range(layer[1], layer[2])
			var base_center := Vector3(cos(angle) * dist, layer[7], 80.0 + sin(angle) * dist)
			var peak_h := rng.randf_range(layer[3], layer[4])
			var base_r := rng.randf_range(layer[5], layer[6])
			_add_mountain(st, base_center, base_r, peak_h, angle)

	st.generate_normals()
	return st.commit()

static func _add_mountain(st: SurfaceTool, base_center: Vector3, base_radius: float, height: float, seed_angle: float) -> void:
	var segments := 20
	var levels := 8
	var rings: Array = []
	for l in range(levels):
		var t := float(l) / float(levels)
		var y := base_center.y + height * pow(t, 1.15)
		var r := base_radius * (1.0 - t * 0.82)
		var ring: Array = []
		for s in range(segments):
			var a := TAU * float(s) / float(segments) + seed_angle
			# Broad buttresses, sharp arêtes, spurs and finer gullies break up
			# the cone into a craggy alpine silhouette.
			var buttress := 0.22 * sin(a * 3.0 + seed_angle * 4.0) * (1.0 - t)
			var spur := 0.17 * sin(a * 5.0 + seed_angle * 6.0 + float(l) * 0.8) * (1.0 - 0.45 * t)
			var arete := 0.10 * (1.0 - absf(sin(a * 4.0 + seed_angle * 3.1 + float(l) * 0.35))) * t
			var gully := 0.10 * sin(a * 9.0 + seed_angle * 9.0 + float(l) * 1.4)
			var rr := r * (0.84 + buttress + spur + arete + gully * (0.40 + 0.60 * (1.0 - t)))
			# Ridge crests wander up and down instead of forming flat rings.
			var ridge := height * 0.10 * sin(a * 2.0 + seed_angle * 2.6 + float(l) * 0.9) * t * (1.0 - t) * 2.4
			ring.append(Vector3(base_center.x + cos(a) * rr, y + ridge, base_center.z + sin(a) * rr))
		rings.append(ring)
	var apex := Vector3(
		base_center.x + cos(seed_angle * 2.1) * base_radius * 0.06,
		base_center.y + height,
		base_center.z + sin(seed_angle * 2.1) * base_radius * 0.06)
	# Snow caps the upper half; rock faces stay exposed on the lower flanks.
	var snow_line := base_center.y + height * 0.44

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
