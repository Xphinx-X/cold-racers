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

# ------------------------------------------------------------------- conifers

## Detailed spruce for the near forest. `variant` 0 is a tall slim tree, 1 is a
## fuller one. Tops face up and outward so sun and settled snow read correctly.
static func make_pine_mesh(variant: int = 0) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	st.set_smooth_group(1)
	_add_cylinder(st, 0.0, 0.185, 0.070, 2.1, 7, Color(0.145, 0.095, 0.062))

	var dark := Color(0.018, 0.048, 0.028)
	var mid := Color(0.032, 0.084, 0.048)
	var tip := Color(0.058, 0.128, 0.070)

	var tiers: Array = []
	var count := 13 if variant == 0 else 12
	for i in range(count):
		var f := float(i) / float(count - 1)
		var y := lerpf(0.55, 5.90, f)
		var radius := lerpf(1.18, 0.25, pow(f, 0.80))
		if variant == 1:
			radius *= 1.14
		radius *= 0.93 + 0.13 * sin(float(i) * 1.73 + float(variant) * 2.1)
		var height := lerpf(0.98, 0.64, f)
		tiers.append([y, radius, height])
	tiers.append([6.18, 0.15, 0.64])

	for ti in range(tiers.size()):
		var base_y: float = tiers[ti][0]
		var radius: float = tiers[ti][1]
		var height: float = tiers[ti][2]
		st.set_smooth_group(ti + 2)
		_add_pine_tier(st, base_y, radius, height, 10, ti, dark, mid, tip, variant)

	st.generate_normals()
	return st.commit()

static func _add_pine_tier(st: SurfaceTool, base_y: float, radius: float, height: float, segments: int, tier_index: float, dark: Color, mid: Color, tip: Color, variant: int) -> void:
	var inner_r := radius * 0.10
	var inner_y := base_y + height
	var under_r := radius * 0.12
	var under_y := base_y + height * 0.70
	var inner: Array[Vector3] = []
	var inner_under: Array[Vector3] = []
	var outer: Array[Vector3] = []
	for s in range(segments):
		var a := TAU * float(s) / float(segments) + float(tier_index) * 0.43 + float(variant) * 0.7
		inner.append(Vector3(cos(a) * inner_r, inner_y, sin(a) * inner_r))
		inner_under.append(Vector3(cos(a) * under_r, under_y, sin(a) * under_r))
		# Irregular, drooping branch tips build a ragged natural rim instead
		# of a clean cone.
		var len_t := 0.80 + 0.21 * sin(float(s) * 2.15 + float(tier_index) * 1.7)
		len_t += 0.12 * sin(float(s) * 4.3 + float(tier_index) * 0.9)
		len_t += 0.06 * sin(float(s) * 6.7 + float(tier_index) * 2.3)
		var r_out := radius * maxf(len_t, 0.52)
		var y_out := base_y - 0.12 + 0.11 * sin(float(s) * 1.7 + float(tier_index) * 0.8)
		outer.append(Vector3(cos(a) * r_out, y_out, sin(a) * r_out))

	# Lower boughs sit in the tree's own shade; the crown catches more light.
	var shade := clampf(0.68 + 0.32 * clampf(base_y / 5.9, 0.0, 1.0), 0.66, 1.0)
	for s in range(segments):
		var n := (s + 1) % segments
		var rim_col := mid.lerp(tip, 0.55 + 0.35 * sin(float(s) * 1.3 + float(tier_index))) * shade
		var under_col := dark * (0.60 * shade)
		# Top shell (winding gives upward, outward normals).
		_add_tri(st, inner[s], inner[n], outer[s], dark * shade, dark * shade, rim_col)
		_add_tri(st, inner[n], outer[n], outer[s], dark * shade, rim_col, rim_col)
		# Underside, slightly below the top shell.
		_add_tri(st, inner_under[s], outer[s], inner_under[n], under_col, under_col, under_col)
		_add_tri(st, inner_under[n], outer[s], outer[n], under_col, under_col, under_col)

## Cheap four-tier spruce for the distant forest: 60 triangles per tree.
static func make_pine_far_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(1)
	_add_cylinder(st, 0.0, 0.16, 0.05, 1.5, 5, Color(0.125, 0.082, 0.055))
	var dark := Color(0.016, 0.044, 0.026)
	var mid := Color(0.030, 0.078, 0.044)
	var tip := Color(0.052, 0.115, 0.062)
	var tiers := [
		[0.65, 1.55, 1.85],
		[2.05, 1.22, 1.80],
		[3.45, 0.86, 1.75],
		[4.75, 0.48, 1.70],
	]
	for ti in range(tiers.size()):
		var base_y: float = tiers[ti][0]
		var radius: float = tiers[ti][1]
		var height: float = tiers[ti][2]
		var segs := 6
		st.set_smooth_group(ti + 2)
		var inner: Array[Vector3] = []
		var outer: Array[Vector3] = []
		for s in range(segs):
			var a := TAU * float(s) / float(segs) + float(ti) * 0.55
			inner.append(Vector3(cos(a) * radius * 0.08, base_y + height, sin(a) * radius * 0.08))
			var len_t := 0.84 + 0.20 * sin(float(s) * 2.2 + float(ti) * 1.9)
			outer.append(Vector3(cos(a) * radius * len_t, base_y - 0.08, sin(a) * radius * len_t))
		for s in range(segs):
			var n := (s + 1) % segs
			var shade := 0.72 + 0.28 * float(ti) / float(segs)
			_add_tri(st, inner[s], outer[s], inner[n], dark * shade, mid * shade, dark * shade)
			_add_tri(st, inner[n], outer[s], outer[n], dark * shade, mid * shade, tip * shade)
	# Crown tip.
	st.set_smooth_group(tiers.size() + 2)
	var top_y := 6.35
	for s in range(6):
		var a0 := TAU * float(s) / 6.0
		var a1 := TAU * float(s + 1) / 6.0
		var p0 := Vector3(cos(a0) * 0.30, 5.75, sin(a0) * 0.30)
		var p1 := Vector3(cos(a1) * 0.30, 5.75, sin(a1) * 0.30)
		var apex := Vector3(0.0, top_y, 0.0)
		_add_tri(st, p0, p1, apex, mid, mid, tip)
	st.generate_normals()
	return st.commit()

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

# ------------------------------------------------------------------- far peaks

static func _mhash(ix: int, iz: int) -> float:
	var n := (ix * 73856093) ^ (iz * 19349663)
	n = (n ^ (n >> 13)) * 1274126177
	n = n ^ (n >> 16)
	return float(n & 0xFFFFFF) / 16777215.0

static func _vnoise(x: float, z: float) -> float:
	var ix := int(floor(x))
	var iz := int(floor(z))
	var fx := x - float(ix)
	var fz := z - float(iz)
	var ux := fx * fx * (3.0 - 2.0 * fx)
	var uz := fz * fz * (3.0 - 2.0 * fz)
	var a := _mhash(ix, iz)
	var b := _mhash(ix + 1, iz)
	var c := _mhash(ix, iz + 1)
	var d := _mhash(ix + 1, iz + 1)
	return lerpf(lerpf(a, b, ux), lerpf(c, d, ux), uz)

static func _mountain_fbm(x: float, z: float, octaves: int) -> float:
	var v := 0.0
	var amp := 0.55
	var norm := 0.0
	for i in range(octaves):
		v += amp * _vnoise(x, z)
		norm += amp
		x = x * 2.03 + 13.1
		z = z * 2.03 + 7.7
		amp *= 0.5
	return v / norm

static func _mountain_ridged(x: float, z: float, octaves: int) -> float:
	var v := 0.0
	var amp := 0.55
	var norm := 0.0
	for i in range(octaves):
		var n := _vnoise(x, z)
		n = 1.0 - absf(n * 2.0 - 1.0)
		n *= n
		v += amp * n
		norm += amp
		x = x * 2.03 + 7.3
		z = z * 2.03 + 3.9
		amp *= 0.5
	return v / norm

## A continuous ring of high alpine peaks built from a ridged heightfield, with
## real spurs, gullies and a jagged skyline instead of separate low-poly cones.
static func make_mountain_range() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var center := Vector2(0.0, 80.0)
	var segs := 200
	var rings := 40
	var r0 := 430.0
	var r1 := 2100.0
	var grid: Array = []
	for ri in range(rings):
		var t := float(ri) / float(rings - 1)
		var r := r0 + (r1 - r0) * pow(t, 1.24)
		var row: Array = []
		for si in range(segs):
			var a := TAU * float(si) / float(segs)
			var wx := center.x + cos(a) * r
			var wz := center.y + sin(a) * r
			# Ridge systems are sampled in world XZ so crests continue
			# naturally across the polar grid instead of forming rings.
			var chain := _mountain_ridged(wx * 0.00185 + 11.3, wz * 0.00185 + 4.7, 5)
			var spurs := _mountain_ridged(wx * 0.0058 + 3.1, wz * 0.0058 + 9.4, 4)
			var crags := _mountain_ridged(wx * 0.0105 + 8.4, wz * 0.0105 + 1.9, 3)
			var swell := _mountain_fbm(wx * 0.00105 + 5.1, wz * 0.00105 + 2.3, 3)
			# Summits rise out of a chain; saddles between them drop toward
			# the foothills so open sky and layered valleys stay visible.
			var summit := pow(smoothstep(0.32, 0.78, chain), 1.30)
			var env := smoothstep(r0, r0 + 420.0, r) * (0.50 + 0.50 * smoothstep(700.0, 1350.0, r))
			var amp := 40.0 + 500.0 * summit + 190.0 * spurs * summit + 70.0 * crags * summit + 75.0 * swell
			var y := -210.0 + env * amp
			var snow_t := clampf((y - 10.0) / 330.0 + (swell - 0.5) * 0.34, 0.0, 1.0)
			row.append({"p": Vector3(wx, y, wz), "sn": snow_t})
		grid.append(row)

	for ri in range(rings - 1):
		for si in range(segs):
			var sn := (si + 1) % segs
			var a0: Dictionary = grid[ri][si]
			var a1: Dictionary = grid[ri][sn]
			var b0: Dictionary = grid[ri + 1][si]
			var b1: Dictionary = grid[ri + 1][sn]
			_add_peak_tri(st, a0, b1, a1)
			_add_peak_tri(st, a0, b0, b1)

	st.generate_normals()
	return st.commit()

static func _peak_color(entry: Dictionary) -> Color:
	var t: float = entry["sn"]
	return Color(t, t, t, 1.0)

static func _add_peak_tri(st: SurfaceTool, a: Dictionary, b: Dictionary, c: Dictionary) -> void:
	st.set_color(_peak_color(a))
	st.add_vertex(a["p"])
	st.set_color(_peak_color(b))
	st.add_vertex(b["p"])
	st.set_color(_peak_color(c))
	st.add_vertex(c["p"])

# ------------------------------------------------------------- race arch truss

static func _add_beam(st: SurfaceTool, a: Vector3, b: Vector3, thick: float, col: Color) -> void:
	var d := b - a
	if d.length() < 0.001:
		return
	var dir := d.normalized()
	var ref := Vector3.UP if absf(dir.y) < 0.92 else Vector3.RIGHT
	var side := dir.cross(ref).normalized() * thick * 0.5
	var fwd := side.cross(dir).normalized() * thick * 0.5
	var corners := [
		[-1.0, -1.0], [1.0, -1.0], [1.0, 1.0], [-1.0, 1.0],
	]
	var a_pts: Array[Vector3] = []
	var b_pts: Array[Vector3] = []
	for c in corners:
		var off: Vector3 = side * c[0] + fwd * c[1]
		a_pts.append(a + off)
		b_pts.append(b + off)
	# Four side faces plus two end caps.
	for i in range(4):
		var j := (i + 1) % 4
		_add_quad(st, a_pts[i], a_pts[j], b_pts[j], b_pts[i], col)
	_add_quad(st, a_pts[0], a_pts[3], a_pts[2], a_pts[1], col)
	_add_quad(st, b_pts[0], b_pts[1], b_pts[2], b_pts[3], col)

static func _add_quad(st: SurfaceTool, p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, col: Color) -> void:
	st.set_color(col)
	st.add_vertex(p0)
	st.add_vertex(p1)
	st.add_vertex(p2)
	st.set_color(col)
	st.add_vertex(p0)
	st.add_vertex(p2)
	st.add_vertex(p3)

static func make_truss_column(height: float, width: float = 0.36) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var col := Color(0.68, 0.72, 0.78).srgb_to_linear()
	var hw := width * 0.5
	var corners := [Vector3(-hw, 0.0, -hw), Vector3(hw, 0.0, -hw), Vector3(hw, 0.0, hw), Vector3(-hw, 0.0, hw)]
	for c in corners:
		_add_beam(st, Vector3(c.x, -0.6, c.z), Vector3(c.x, height, c.z), 0.072, col)
	var step := 1.12
	var levels := int(ceil(height / step))
	for i in range(levels + 1):
		var y := minf(float(i) * step, height - 0.06)
		for f in range(4):
			var p0: Vector3 = corners[f]
			var p1: Vector3 = corners[(f + 1) % 4]
			_add_beam(st, Vector3(p0.x, y, p0.z), Vector3(p1.x, y, p1.z), 0.042, col)
		if i < levels:
			var y2 := minf(float(i + 1) * step, height - 0.06)
			for f in [0, 2]:
				var p0: Vector3 = corners[f]
				var p1: Vector3 = corners[(f + 1) % 4]
				if (i + f) % 2 == 0:
					_add_beam(st, Vector3(p0.x, y, p0.z), Vector3(p1.x, y2, p1.z), 0.038, col)
				else:
					_add_beam(st, Vector3(p1.x, y, p1.z), Vector3(p0.x, y2, p0.z), 0.038, col)
	st.generate_normals()
	return st.commit()

static func make_truss_beam(length: float, size: float = 0.30) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var col := Color(0.68, 0.72, 0.78).srgb_to_linear()
	var hl := length * 0.5
	var hs := size * 0.5
	var corners := [Vector3(0.0, -hs, -hs), Vector3(0.0, -hs, hs), Vector3(0.0, hs, hs), Vector3(0.0, hs, -hs)]
	for c in corners:
		_add_beam(st, Vector3(-hl, c.y, c.z), Vector3(hl, c.y, c.z), 0.060, col)
	var step := 1.15
	var count := int(ceil(length / step))
	for i in range(count + 1):
		var x := -hl + float(i) * length / float(count)
		for f in range(4):
			var p0: Vector3 = corners[f]
			var p1: Vector3 = corners[(f + 1) % 4]
			_add_beam(st, Vector3(x, p0.y, p0.z), Vector3(x, p1.y, p1.z), 0.036, col)
		if i < count:
			var x2 := -hl + float(i + 1) * length / float(count)
			for f in [0, 2]:
				var p0: Vector3 = corners[f]
				var p1: Vector3 = corners[(f + 1) % 4]
				if (i + f) % 2 == 0:
					_add_beam(st, Vector3(x, p0.y, p0.z), Vector3(x2, p1.y, p1.z), 0.032, col)
				else:
					_add_beam(st, Vector3(x, p1.y, p1.z), Vector3(x2, p0.y, p0.z), 0.032, col)
	st.generate_normals()
	return st.commit()

static func make_banner_mesh(width: float, height: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cols := 30
	var rows := 5
	for r in range(rows):
		var v := float(r) / float(rows - 1)
		for c in range(cols):
			var u := float(c) / float(cols - 1)
			var x := (u - 0.5) * width
			var y := height * (0.5 - v)
			# Soft hanging ripples and a gentle sag across the span.
			var wave := 0.050 * sin(u * PI * 6.0 + 0.5) * sin(v * PI)
			wave += 0.040 * sin(u * 13.0 + 1.3)
			var sag := 0.045 * sin(u * PI) * sin(v * PI)
			st.set_uv(Vector2(u, v))
			st.add_vertex(Vector3(x, y - sag, wave))
	for r in range(rows - 1):
		for c in range(cols - 1):
			var a := r * cols + c
			var b := a + 1
			var d := a + cols
			var e := d + 1
			st.add_index(a)
			st.add_index(b)
			st.add_index(e)
			st.add_index(a)
			st.add_index(e)
			st.add_index(d)
	st.generate_normals()
	return st.commit()
