extends RefCounted
class_name MeshFactory

## Procedural meshes for the mountain environment. Everything is generated in
## code so the project ships without large external art assets.

static func make_rock_mesh(seed_value: float, radius: float = 1.6) -> ArrayMesh:
	var sphere := SphereMesh.new()
	sphere.radius = radius
	sphere.height = radius * 1.9
	sphere.radial_segments = 20
	sphere.rings = 10
	var arrays := sphere.get_mesh_arrays()
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]

	var positions: Array[Vector3] = []
	var colors: Array[Color] = []
	for v in verts:
		var d := v.normalized()
		var k := 1.0 \
			+ 0.30 * sin(d.x * 5.1 + seed_value) \
			+ 0.22 * sin(d.y * 4.3 + seed_value * 1.7) \
			+ 0.20 * sin(d.z * 6.7 + seed_value * 2.3) \
			+ 0.12 * sin((d.x + d.z) * 11.0 + seed_value * 0.7)
		k = clampf(k, 0.62, 1.38)
		positions.append(Vector3(v.x * k, v.y * k * 0.84, v.z * k))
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
	var rock_dark := Color(0.16, 0.18, 0.23)
	var rock_light := Color(0.33, 0.35, 0.40)
	var rock_t := 0.5 + 0.5 * sin(d.x * 7.0 + d.z * 5.0 + seed_value)
	var base := rock_dark.lerp(rock_light, rock_t)
	var snow_t := smoothstep(0.52, 0.84, d.y + 0.10 * sin(d.x * 6.0 + seed_value))
	return base.lerp(Color(0.83, 0.89, 0.97), snow_t)

static func make_pine_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)

	_add_cylinder(st, 0.0, 0.16, 1.7, 6, Color(0.20, 0.13, 0.08))

	var green := Color(0.06, 0.19, 0.10)
	var green_tip := Color(0.16, 0.34, 0.19)
	var snow_tip := Color(0.84, 0.90, 0.97)

	_add_cone(st, 1.10, 1.66, 2.10, 8, green, green_tip.lerp(snow_tip, 0.35))
	_add_cone(st, 1.90, 1.45, 1.90, 8, green, green_tip.lerp(snow_tip, 0.50))
	_add_cone(st, 2.75, 1.20, 1.80, 8, green, green_tip.lerp(snow_tip, 0.65))
	_add_cone(st, 3.55, 0.95, 1.70, 8, green, green_tip.lerp(snow_tip, 0.80))
	_add_cone(st, 4.30, 0.72, 1.60, 8, green, snow_tip)

	st.generate_normals()
	return st.commit()

static func _add_cylinder(st: SurfaceTool, base_y: float, radius: float, height: float, segments: int, color: Color) -> void:
	for i in range(segments):
		var a0 := TAU * float(i) / float(segments)
		var a1 := TAU * float(i + 1) / float(segments)
		var p0 := Vector3(cos(a0) * radius, base_y, sin(a0) * radius)
		var p1 := Vector3(cos(a1) * radius, base_y, sin(a1) * radius)
		var q0 := p0 + Vector3(0.0, height, 0.0)
		var q1 := p1 + Vector3(0.0, height, 0.0)
		_add_tri(st, p0, p1, q1, color, color, color)
		_add_tri(st, p0, q1, q0, color, color, color)

static func _add_cone(st: SurfaceTool, base_y: float, radius: float, height: float, segments: int, base_color: Color, tip_color: Color) -> void:
	var apex := Vector3(0.0, base_y + height, 0.0)
	for i in range(segments):
		var a0 := TAU * float(i) / float(segments)
		var a1 := TAU * float(i + 1) / float(segments)
		var p0 := Vector3(cos(a0) * radius, base_y, sin(a0) * radius)
		var p1 := Vector3(cos(a1) * radius, base_y, sin(a1) * radius)
		_add_tri(st, p0, p1, apex, base_color, base_color, tip_color)

static func _add_tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, ca: Color, cb: Color, cc: Color) -> void:
	st.set_color(ca)
	st.add_vertex(a)
	st.set_color(cb)
	st.add_vertex(b)
	st.set_color(cc)
	st.add_vertex(c)

static func make_ramp_mesh(width: float, length: float, height: float) -> ArrayMesh:
	var hw := width * 0.5
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	var c := Color(0.86, 0.91, 0.97)
	var snow_side := Color(0.72, 0.80, 0.91)

	# Top deck: low at z = 0, high at z = length.
	var fl := Vector3(-hw, 0.0, 0.0)
	var fr := Vector3(hw, 0.0, 0.0)
	var tl := Vector3(-hw, height, length)
	var tr := Vector3(hw, height, length)
	_add_tri(st, fl, fr, tr, c, c, c)
	_add_tri(st, fl, tr, tl, c, c, c)

	# Sides.
	var bl := Vector3(-hw, 0.0, length)
	var br := Vector3(hw, 0.0, length)
	_add_tri(st, fl, tl, bl, snow_side, snow_side, snow_side)
	_add_tri(st, fr, br, tr, snow_side, snow_side, snow_side)
	# Back face.
	_add_tri(st, bl, tl, tr, snow_side, snow_side, snow_side)
	_add_tri(st, bl, tr, br, snow_side, snow_side, snow_side)

	st.generate_normals()
	return st.commit()

static func make_mountain_range() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 987654
	var peaks := 84
	for i in range(peaks):
		var angle := TAU * float(i) / float(peaks) + rng.randf_range(-0.04, 0.04)
		var dist := rng.randf_range(840.0, 1280.0)
		var base_center := Vector3(cos(angle) * dist, -230.0, 80.0 + sin(angle) * dist)
		var peak_h := rng.randf_range(220.0, 420.0)
		var base_r := rng.randf_range(240.0, 430.0)
		_add_mountain(st, base_center, base_r, peak_h, angle)

	st.generate_normals()
	return st.commit()

static func _add_mountain(st: SurfaceTool, base_center: Vector3, base_radius: float, height: float, seed_angle: float) -> void:
	var segments := 12
	var levels := 5
	var rings: Array = []
	for l in range(levels):
		var t := float(l) / float(levels)
		var y := base_center.y + height * pow(t, 1.15)
		var r := base_radius * (1.0 - t * 0.80)
		var ring: Array = []
		for s in range(segments):
			var a := TAU * float(s) / float(segments) + seed_angle
			var rr := r * (0.80 + 0.30 * sin(a * 3.0 + seed_angle * 4.0) * (1.0 - t))
			ring.append(Vector3(base_center.x + cos(a) * rr, y, base_center.z + sin(a) * rr))
		rings.append(ring)
	var apex := Vector3(base_center.x, base_center.y + height, base_center.z)
	var snow_line := base_center.y + height * 0.30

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
	var rock := Color(0.30, 0.35, 0.46)
	var snow := Color(0.93, 0.96, 1.0)
	return rock.lerp(snow, smoothstep(snow_line - 45.0, snow_line + 55.0, y))

static func _add_mountain_tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, snow_line: float) -> void:
	var n := (b - a).cross(c - a).normalized()
	var sun_to := Vector3(-0.22, 0.77, -0.60).normalized()
	var shade := 0.62 + 0.38 * clampf(n.dot(sun_to) * 0.5 + 0.5, 0.0, 1.0)
	_add_tri(st, a, b, c, _mountain_color(a.y, snow_line) * shade, _mountain_color(b.y, snow_line) * shade, _mountain_color(c.y, snow_line) * shade)
