extends Node3D
class_name MountainEnvironment

## Builds the Cold Racers mountain race track procedurally:
## snow terrain, distant mountains, pine forest, boulders, snow ramps, course
## flags, start/finish arches, lighting, sky, fog and falling snow.

const SNOW_SHADER := preload("res://shaders/snow.gdshader")
const SKY_SHADER := preload("res://shaders/sky.gdshader")
const FLAG_SHADER := preload("res://shaders/flag.gdshader")
const ROCK_SHADER := preload("res://shaders/rock.gdshader")
const PINE_SHADER := preload("res://shaders/pine.gdshader")
const MOUNTAIN_SHADER := preload("res://shaders/mountain.gdshader")
const CELL_X := 3.5
const CELL_Z := 4.0

var slope: Node3D
var sun: DirectionalLight3D
var _snow_mat: ShaderMaterial
var _pine_mat: ShaderMaterial
var _rock_mat: ShaderMaterial

func _ready() -> void:
	slope = Node3D.new()
	slope.name = "Slope"
	add_child(slope)
	_build_sky_and_sun()
	_build_terrain()
	_build_distant_mountains()
	_build_trees()
	_build_boulders()
	_build_rocks()
	_build_ramps()
	_build_gates()
	_build_arches()
	_build_markers()
	_build_snowfall()

# ---------------------------------------------------------------- sky and sun

func _build_sky_and_sun() -> void:
	var sky_mat := ShaderMaterial.new()
	sky_mat.shader = SKY_SHADER
	sky_mat.set_shader_parameter("zenith_color", Color(0.045, 0.17, 0.46))
	sky_mat.set_shader_parameter("horizon_color", Color(0.78, 0.88, 0.97))
	sky_mat.set_shader_parameter("ground_color", Color(0.56, 0.66, 0.82))
	sky_mat.set_shader_parameter("sun_color", Color(1.0, 0.90, 0.75))
	sky_mat.set_shader_parameter("cloud_amount", 0.66)

	var sky := Sky.new()
	sky.sky_material = sky_mat
	sky.radiance_size = Sky.RADIANCE_SIZE_128

	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.74
	env.ambient_light_sky_contribution = 1.0
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_white = 6.0
	env.fog_enabled = true
	env.fog_light_color = Color(0.70, 0.82, 0.97)
	env.fog_light_energy = 1.0
	env.fog_sun_scatter = 0.45
	env.fog_density = 0.00085
	env.fog_aerial_perspective = 0.70
	env.fog_sky_affect = 0.30
	env.glow_enabled = true
	env.glow_intensity = 0.42
	env.glow_bloom = 0.06
	env.glow_hdr_threshold = 1.10
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.12
	env.adjustment_saturation = 1.10
	env.adjustment_brightness = 1.02

	var we := WorldEnvironment.new()
	we.name = "WorldEnvironment"
	we.environment = env
	add_child(we)

	sun = DirectionalLight3D.new()
	sun.name = "Sun"
	# Lower late-afternoon sun rakes across the slope for long, warm shadows
	# and strong relief on the snow and distant peaks.
	sun.rotation_degrees = Vector3(-29.0, 151.0, 0.0)
	sun.light_color = Color(1.0, 0.92, 0.80)
	sun.light_energy = 1.75
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 120.0
	sun.directional_shadow_blend_splits = true
	sun.shadow_bias = 0.05
	sun.shadow_normal_bias = 1.4
	# A slightly larger sun disc softens shadow edges like real mountain light.
	sun.shadow_blur = 2.0
	sun.light_angular_distance = 0.85
	add_child(sun)

	var fill := DirectionalLight3D.new()
	fill.name = "SkyFill"
	fill.rotation_degrees = Vector3(46.0, -20.0, 0.0)
	fill.light_color = Color(0.58, 0.72, 1.0)
	fill.light_energy = 0.36
	fill.shadow_enabled = false
	add_child(fill)

	_snow_mat = ShaderMaterial.new()
	_snow_mat.shader = SNOW_SHADER
	_snow_mat.set_shader_parameter("sun_dir", sun.transform.basis.z.normalized())

# --------------------------------------------------------------------- terrain

func _build_terrain() -> void:
	var nx := int(round(TrackMath.TERRAIN_X_HALF * 2.0 / CELL_X))
	var nz := int(round((TrackMath.TERRAIN_Z_MAX - TrackMath.TERRAIN_Z_MIN) / CELL_Z))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for iz in range(nz + 1):
		for ix in range(nx + 1):
			var x := -TrackMath.TERRAIN_X_HALF + ix * CELL_X
			var z := TrackMath.TERRAIN_Z_MIN + iz * CELL_Z
			st.set_color(_snow_surface_data(x, z))
			st.add_vertex(Vector3(x, TrackMath.terrain_height(x, z), z))
	for iz in range(nz):
		for ix in range(nx):
			var a := iz * (nx + 1) + ix
			var b := a + 1
			var c := a + (nx + 1)
			var d := c + 1
			st.add_index(a)
			st.add_index(b)
			st.add_index(c)
			st.add_index(b)
			st.add_index(d)
			st.add_index(c)
	st.generate_normals()
	var mesh := st.commit()

	var mi := MeshInstance3D.new()
	mi.name = "Terrain"
	mi.mesh = mesh
	mi.material_override = _snow_mat
	slope.add_child(mi)

	var body := StaticBody3D.new()
	body.name = "GroundBody"
	slope.add_child(body)
	var cs := CollisionShape3D.new()
	cs.name = "CollisionShape3D"
	cs.shape = mesh.create_trimesh_shape()
	body.add_child(cs)

## Packs piste mask and a 16-bit lateral coordinate into vertex colour data
## for the snow shader (R = piste, G + B/255 = lateral).
func _snow_surface_data(x: float, z: float) -> Color:
	var lat := TrackMath.piste_lateral(x, z)
	var scaled := lat * 255.0
	return Color(TrackMath.piste_mask(x, z), floor(scaled) / 255.0, scaled - floor(scaled), 1.0)

func _build_distant_mountains() -> void:
	var mat := ShaderMaterial.new()
	mat.shader = MOUNTAIN_SHADER
	mat.set_shader_parameter("sun_dir", sun.transform.basis.z.normalized())
	var mi := MeshInstance3D.new()
	mi.name = "DistantMountains"
	mi.mesh = MeshFactory.make_mountain_range()
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

# ---------------------------------------------------------------------- props

func _pine_material() -> ShaderMaterial:
	if _pine_mat == null:
		_pine_mat = ShaderMaterial.new()
		_pine_mat.shader = PINE_SHADER
	return _pine_mat

func _rock_material() -> ShaderMaterial:
	if _rock_mat == null:
		_rock_mat = ShaderMaterial.new()
		_rock_mat.shader = ROCK_SHADER
	return _rock_mat

func _build_trees() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 424242
	var transforms: Array[Transform3D] = []
	var colliders: Array[Dictionary] = []

	# Forest on both banks, kept clear of the race corridor.
	var attempts := 0
	while transforms.size() < 480 and attempts < 3000:
		attempts += 1
		var z := rng.randf_range(TrackMath.TERRAIN_Z_MIN + 8.0, TrackMath.TERRAIN_Z_MAX - 8.0)
		var side := 1.0 if rng.randf() < 0.5 else -1.0
		var outside := rng.randf_range(3.0, 52.0)
		var x := TrackMath.center_x(z) + side * (TrackMath.half_width(z) + outside)
		if absf(x) > TrackMath.TERRAIN_X_HALF - 4.0:
			continue
		var y := TrackMath.terrain_height(x, z)
		var s := rng.randf_range(0.75, 1.5)
		var basis := Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3(s, s * rng.randf_range(0.9, 1.25), s))
		transforms.append(Transform3D(basis, Vector3(x, y - 0.15, z)))
		if outside < 10.0:
			colliders.append({"pos": Vector3(x, y + 1.8, z), "radius": 0.32 * s, "height": 4.0 * s})

	# A handful of obstacle trees inside the track edges.
	var edge_trees := [
		[-150.0, 0.78], [-72.0, -0.80], [8.0, 0.82], [86.0, -0.76],
		[172.0, 0.80], [244.0, -0.78],
	]
	for item in edge_trees:
		var z: float = item[0]
		var lat: float = item[1]
		var x := TrackMath.center_x(z) + lat * TrackMath.half_width(z)
		var y := TrackMath.terrain_height(x, z)
		var s := 1.15
		transforms.append(Transform3D(Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3(s, s, s)), Vector3(x, y - 0.15, z)))
		colliders.append({"pos": Vector3(x, y + 2.0, z), "radius": 0.32 * s + 0.15, "height": 4.6})

	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = MeshFactory.make_pine_mesh()
	mm.instance_count = transforms.size()
	for i in range(transforms.size()):
		mm.set_instance_transform(i, transforms[i])
		# Slight per-tree tint variation so the forest is not a single green.
		var tint := rng.randf_range(0.82, 1.06)
		mm.set_instance_color(i, Color(tint * rng.randf_range(0.94, 1.06), tint, tint * rng.randf_range(0.86, 1.02)))
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "PineForest"
	mmi.multimesh = mm
	mmi.material_override = _pine_material()
	slope.add_child(mmi)

	var tree_body := StaticBody3D.new()
	tree_body.name = "TreeColliders"
	slope.add_child(tree_body)
	for c in colliders:
		var cs := CollisionShape3D.new()
		var shape := CylinderShape3D.new()
		shape.radius = c["radius"]
		shape.height = c["height"]
		cs.shape = shape
		cs.position = c["pos"]
		tree_body.add_child(cs)

func _build_boulders() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261
	var mat := _rock_material()
	for variant in range(3):
		var mesh := MeshFactory.make_rock_mesh(rng.randf_range(0.0, 30.0), 1.2)
		var transforms: Array[Transform3D] = []
		for i in range(28):
			var z := rng.randf_range(TrackMath.TERRAIN_Z_MIN + 10.0, TrackMath.TERRAIN_Z_MAX - 10.0)
			var side := 1.0 if rng.randf() < 0.5 else -1.0
			var outside := rng.randf_range(4.0, 42.0)
			var x := TrackMath.center_x(z) + side * (TrackMath.half_width(z) + outside)
			if absf(x) > TrackMath.TERRAIN_X_HALF - 3.0:
				continue
			var y := TrackMath.terrain_height(x, z)
			var s := rng.randf_range(0.55, 2.2) * (0.55 if outside < 7.0 else 1.0)
			var basis := Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3(s, s * rng.randf_range(0.7, 1.05), s))
			transforms.append(Transform3D(basis, Vector3(x, y + 0.22 * s, z)))
		if transforms.is_empty():
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh
		mm.instance_count = transforms.size()
		for i in range(transforms.size()):
			mm.set_instance_transform(i, transforms[i])
		var mmi := MultiMeshInstance3D.new()
		mmi.name = "BankBoulders%d" % variant
		mmi.multimesh = mm
		mmi.material_override = mat
		slope.add_child(mmi)

func _build_rocks() -> void:
	var layout := [
		[-165.0, 0.30, 1.0], [-142.0, -0.45, 1.35], [-96.0, -0.35, 0.85],
		[-52.0, 0.50, 1.25], [-20.0, -0.55, 0.9], [14.0, 0.15, 1.5],
		[62.0, -0.50, 1.1], [98.0, 0.55, 1.3], [126.0, -0.20, 0.95],
		[176.0, 0.45, 1.25], [212.0, -0.50, 1.1], [262.0, 0.35, 1.4],
	]
	var rng := RandomNumberGenerator.new()
	rng.seed = 777
	var rock_mat := _rock_material()
	for i in range(layout.size()):
		var item: Array = layout[i]
		var z: float = item[0]
		var lat: float = item[1]
		var s: float = item[2]
		var x := TrackMath.center_x(z) + lat * TrackMath.half_width(z)
		var y := TrackMath.terrain_height(x, z)
		var body := StaticBody3D.new()
		body.name = "Rock%d" % i
		# Sink the boulder into the snow so its base never floats above the slope.
		body.position = Vector3(x, y + 0.36 * s, z)
		body.rotation.y = rng.randf_range(0.0, TAU)
		body.add_to_group("obstacle")
		slope.add_child(body)

		var rock_mesh := MeshFactory.make_rock_mesh(rng.randf_range(0.0, 50.0), 1.6)
		var mi := MeshInstance3D.new()
		mi.name = "Mesh"
		mi.mesh = rock_mesh
		mi.material_override = rock_mat
		mi.scale = Vector3(s, s, s)
		body.add_child(mi)

		# Fit the collider to the boulder's real silhouette and scale, so its
		# flanks and corners block the skier instead of letting them ghost
		# through the edges.
		var cs := CollisionShape3D.new()
		cs.name = "Shape"
		cs.shape = rock_mesh.create_convex_shape(true, false)
		cs.scale = Vector3(s, s, s)
		body.add_child(cs)

func _build_ramps() -> void:
	var layout := [
		[-112.0, 0.15, 6.0, 10.0, 3.8],
		[30.0, -0.25, 6.5, 10.5, 4.0],
		[142.0, 0.30, 6.0, 10.0, 3.8],
		[232.0, -0.10, 6.5, 10.0, 4.0],
	]
	for i in range(layout.size()):
		var item: Array = layout[i]
		var z: float = item[0]
		var lat: float = item[1]
		var w: float = item[2]
		var l: float = item[3]
		var h: float = item[4]
		var x := TrackMath.center_x(z) + lat * TrackMath.half_width(z)
		var y := TrackMath.terrain_height(x, z)
		var root := Node3D.new()
		root.name = "Ramp%d" % i
		root.position = Vector3(x, y - 0.12, z)
		root.rotation.y = TrackMath.track_yaw(z)
		slope.add_child(root)

		var mesh := MeshFactory.make_ramp_mesh(w, l, h)
		var mi := MeshInstance3D.new()
		mi.name = "Mesh"
		mi.mesh = mesh
		mi.material_override = _snow_mat
		root.add_child(mi)

		var body := StaticBody3D.new()
		body.name = "RampBody"
		body.add_to_group("jump_ramp")
		root.add_child(body)
		var cs := CollisionShape3D.new()
		cs.name = "Shape"
		cs.shape = mesh.create_trimesh_shape()
		body.add_child(cs)

func _build_gates() -> void:
	var pole_mesh := CylinderMesh.new()
	pole_mesh.top_radius = 0.045
	pole_mesh.bottom_radius = 0.055
	pole_mesh.height = 2.2
	pole_mesh.radial_segments = 6
	var flag_mesh := QuadMesh.new()
	flag_mesh.size = Vector2(0.85, 0.55)

	var pole_mat := StandardMaterial3D.new()
	pole_mat.albedo_color = Color(0.92, 0.93, 0.95)
	pole_mat.roughness = 0.5
	pole_mat.metallic = 0.4
	var red_mat := ShaderMaterial.new()
	red_mat.shader = FLAG_SHADER
	red_mat.set_shader_parameter("flag_color", Color(0.86, 0.12, 0.12))
	var blue_mat := ShaderMaterial.new()
	blue_mat.shader = FLAG_SHADER
	blue_mat.set_shader_parameter("flag_color", Color(0.10, 0.32, 0.82))

	var gates_root := Node3D.new()
	gates_root.name = "CourseFlags"
	slope.add_child(gates_root)

	var z := -150.0
	var idx := 0
	while z < 275.0:
		var cx := TrackMath.center_x(z)
		var hw := TrackMath.half_width(z)
		for side in [-1.0, 1.0]:
			var x: float = cx + side * (hw - 1.4)
			var y := TrackMath.terrain_height(x, z)
			var gate := Node3D.new()
			gate.position = Vector3(x, y, z)
			gates_root.add_child(gate)

			var pole := MeshInstance3D.new()
			pole.mesh = pole_mesh
			pole.material_override = pole_mat
			pole.position = Vector3(0.0, 1.1, 0.0)
			gate.add_child(pole)

			var flag := MeshInstance3D.new()
			flag.mesh = flag_mesh
			flag.material_override = red_mat if side < 0.0 else blue_mat
			flag.position = Vector3(0.45 * side, 1.85, 0.0)
			gate.add_child(flag)
		z += 42.0
		idx += 1

func _build_arches() -> void:
	_make_arch(TrackMath.SPAWN_Z + 9.0, "START", Color(0.10, 0.22, 0.48), Color(0.82, 0.16, 0.14))
	_make_arch(TrackMath.FINISH_Z, "FINISH", Color(0.62, 0.10, 0.10), Color(0.90, 0.90, 0.92))

func _make_arch(z: float, text: String, banner_color: Color, post_color: Color) -> void:
	var x := TrackMath.center_x(z)
	var y := TrackMath.terrain_height(x, z)
	var root := Node3D.new()
	root.name = ("StartArch" if text == "START" else "FinishArch")
	root.position = Vector3(x, y, z)
	root.rotation.y = TrackMath.track_yaw(z)
	slope.add_child(root)

	var post_mesh := CylinderMesh.new()
	post_mesh.top_radius = 0.30
	post_mesh.bottom_radius = 0.38
	post_mesh.height = 8.0
	post_mesh.radial_segments = 10
	var post_mat := StandardMaterial3D.new()
	post_mat.albedo_color = post_color
	post_mat.roughness = 0.55
	var banner_mat := StandardMaterial3D.new()
	banner_mat.albedo_color = banner_color
	banner_mat.roughness = 0.8

	for side in [-1.0, 1.0]:
		var post := MeshInstance3D.new()
		post.mesh = post_mesh
		post.material_override = post_mat
		post.position = Vector3(8.6 * side, 4.0, 0.0)
		root.add_child(post)

	var banner_mesh := BoxMesh.new()
	banner_mesh.size = Vector3(17.6, 2.1, 0.28)
	var banner := MeshInstance3D.new()
	banner.mesh = banner_mesh
	banner.material_override = banner_mat
	banner.position = Vector3(0.0, 6.1, 0.0)
	root.add_child(banner)

	for side in [-1.0, 1.0]:
		var label := Label3D.new()
		label.text = text
		label.font_size = 120
		label.pixel_size = 0.014
		label.modulate = Color(1.0, 1.0, 1.0)
		label.outline_size = 18
		label.outline_modulate = Color(0.05, 0.05, 0.08)
		label.shaded = false
		label.double_sided = false
		label.position = Vector3(0.0, 6.1, 0.17 * side)
		label.rotation.y = 0.0 if side > 0.0 else PI
		root.add_child(label)

func _build_markers() -> void:
	var start := Marker3D.new()
	start.name = "StartMarker"
	start.position = TrackMath.spawn_position()
	slope.add_child(start)

	var finish := Marker3D.new()
	finish.name = "FinishLine"
	finish.position = TrackMath.finish_position()
	slope.add_child(finish)

func _build_snowfall() -> void:
	var p := CPUParticles3D.new()
	p.name = "Snowfall"
	p.amount = 300
	p.lifetime = 3.6
	p.preprocess = 2.0
	p.local_coords = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(24.0, 7.0, 24.0)
	p.direction = Vector3(0.22, -1.0, 0.06)
	p.spread = 20.0
	p.initial_velocity_min = 1.2
	p.initial_velocity_max = 2.6
	p.gravity = Vector3(0.8, -0.5, 0.2)
	p.scale_amount_min = 0.45
	p.scale_amount_max = 1.05
	var quad := QuadMesh.new()
	quad.size = Vector2(0.058, 0.058)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.albedo_color = Color(1.0, 1.0, 1.0, 0.85)
	mat.albedo_texture = _soft_dot_texture()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	quad.material = mat
	p.mesh = quad
	var grad := Gradient.new()
	grad.set_color(0, Color(1.0, 1.0, 1.0, 0.0))
	grad.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
	grad.add_point(0.2, Color(1.0, 1.0, 1.0, 0.8))
	grad.add_point(0.8, Color(1.0, 1.0, 1.0, 0.8))
	p.color_ramp = grad
	add_child(p)

func _soft_dot_texture() -> GradientTexture2D:
	var g := Gradient.new()
	g.set_color(0, Color(1.0, 1.0, 1.0, 1.0))
	g.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.width = 32
	t.height = 32
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	return t
