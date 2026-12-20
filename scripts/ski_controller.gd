extends CharacterBody3D

class_name SkiController

## Downhill skiing controller for Cold Racers.
##
## - Gravity pulls the skier down the slope; drag sets the terminal speed.
## - Steering carves left/right and scrubs a little speed.
## - Jump button, air control, ramp launches, obstacle collisions.
## - Snow spray, ski trails and slope-aligned skier visual.

@export var max_speed: float = GameConstants.MAX_SPEED
@export var steering_speed: float = GameConstants.STEERING_SPEED
@export var jump_velocity: float = GameConstants.JUMP_VELOCITY

var grounded: bool = false
var current_speed: float = 0.0
var race_active: bool = true
var steer_input: float = 0.0
var visual: SkierVisual

var _spray: CPUParticles3D
var _trail: SkiTrail
var _was_on_ramp := false
var _last_floor_normal := Vector3.UP
var _trail_last := Vector3.ZERO
var _has_trail_last := false

func _ready() -> void:
	floor_max_angle = deg_to_rad(50.0)
	floor_snap_length = 0.7
	up_direction = Vector3.UP
	_ensure_collision()
	_ensure_visual()
	_ensure_effects()

func _ensure_collision() -> void:
	if get_node_or_null("CollisionShape3D") != null:
		return
	var shape := CapsuleShape3D.new()
	shape.radius = 0.35
	shape.height = 1.7
	var cs := CollisionShape3D.new()
	cs.name = "CollisionShape3D"
	cs.shape = shape
	add_child(cs)

func _ensure_visual() -> void:
	if get_node_or_null("Visual") != null:
		return
	visual = SkierVisual.new()
	visual.name = "Visual"
	add_child(visual)

func _ensure_effects() -> void:
	_spray = CPUParticles3D.new()
	_spray.name = "SnowSpray"
	_spray.amount = 28
	_spray.lifetime = 0.6
	_spray.local_coords = false
	_spray.position = Vector3(0.0, -0.82, -0.35)
	_spray.direction = Vector3(0.0, 0.65, -1.0)
	_spray.spread = 26.0
	_spray.initial_velocity_min = 2.0
	_spray.initial_velocity_max = 5.0
	_spray.gravity = Vector3(0.0, -9.0, 0.0)
	_spray.scale_amount_min = 0.5
	_spray.scale_amount_max = 1.25
	_spray.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_spray.emission_sphere_radius = 0.2
	var quad := QuadMesh.new()
	quad.size = Vector2(0.20, 0.20)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.albedo_color = Color(0.95, 0.97, 1.0, 0.85)
	mat.albedo_texture = _soft_dot_texture()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	quad.material = mat
	_spray.mesh = quad
	var grad := Gradient.new()
	grad.set_color(0, Color(1.0, 1.0, 1.0, 0.9))
	grad.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
	_spray.color_ramp = grad
	_spray.emitting = false
	add_child(_spray)

	_trail = SkiTrail.new()
	_trail.name = "SkiTrail"
	add_child(_trail)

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

func end_race() -> void:
	race_active = false

func recover_to_track() -> void:
	var z := global_position.z
	var x := TrackMath.center_x(z)
	global_position = Vector3(x, TrackMath.terrain_height(x, z) + 0.4, z)
	rotation.y = TrackMath.track_yaw(z)
	velocity = Vector3.ZERO
	current_speed = 6.0

func _physics_process(delta: float) -> void:
	grounded = is_on_floor()
	var on_ramp := _check_ramp() if grounded else false
	steer_input = 0.0
	if race_active:
		_steer(delta)

	var jumped := false
	if grounded and race_active and Input.is_action_just_pressed("ui_accept"):
		velocity.y = jump_velocity
		grounded = false
		jumped = true

	var forward := global_transform.basis.z.normalized()
	if grounded:
		if race_active:
			var n := get_floor_normal()
			_last_floor_normal = n
			var gravity_vec := Vector3(0.0, -GameConstants.GRAVITY, 0.0)
			var downhill := gravity_vec - n * gravity_vec.dot(n)
			var along := downhill.dot(forward) * GameConstants.SLOPE_GRIP
			var drag := GameConstants.DRAG_COEFFICIENT * current_speed * current_speed
			current_speed = clampf(current_speed + (along - drag) * delta, 0.0, max_speed)
			if absf(steer_input) > 0.0:
				current_speed = maxf(0.0, current_speed - absf(steer_input) * current_speed * GameConstants.STEER_SCRUB * delta)
		else:
			current_speed = move_toward(current_speed, 0.0, 16.0 * delta)
	else:
		current_speed = maxf(current_speed, 0.0)

	var target := forward * current_speed
	if grounded:
		velocity.x = target.x
		velocity.z = target.z
		velocity.y = -2.0
	else:
		velocity.x = lerpf(velocity.x, target.x, 2.0 * delta)
		velocity.z = lerpf(velocity.z, target.z, 2.0 * delta)
		if not jumped:
			velocity.y -= GameConstants.GRAVITY * delta

	move_and_slide()

	var now_grounded := is_on_floor()
	if _was_on_ramp and not now_grounded and race_active and not jumped:
		var n := _last_floor_normal
		var f := global_basis.z
		var rise := clampf(-(n.x * f.x + n.z * f.z) / maxf(n.y, 0.1), 0.0, 0.6)
		velocity.y = maxf(velocity.y, current_speed * rise + 2.2)
	if now_grounded:
		for i in range(get_slide_collision_count()):
			var col := get_slide_collision(i)
			if absf(col.get_normal().y) < 0.55:
				current_speed *= 0.9
				break
	_was_on_ramp = on_ramp and now_grounded
	grounded = now_grounded

	_update_effects()
	_update_visual(delta)

func _steer(delta: float) -> void:
	var input_right := Input.get_axis("ui_left", "ui_right")
	steer_input = input_right
	if input_right == 0.0:
		return
	var factor := 1.0 if grounded else GameConstants.AIR_CONTROL_FACTOR
	var speed_ratio := clampf(current_speed / max_speed, 0.0, 1.0)
	var rate := lerpf(1.15, 0.85, speed_ratio)
	rotate_y(-input_right * steering_speed * rate * factor * delta)

func _check_ramp() -> bool:
	var space := get_world_3d().direct_space_state
	if space == null:
		return false
	var query := PhysicsRayQueryParameters3D.create(global_position, global_position + Vector3.DOWN * 1.8)
	query.exclude = [get_rid()]
	var hit := space.intersect_ray(query)
	if hit.is_empty():
		return false
	var collider: Object = hit.get("collider")
	return collider != null and collider.is_in_group("jump_ramp")

func _update_effects() -> void:
	var fast_enough := grounded and current_speed > 6.0 and race_active
	_spray.emitting = fast_enough
	if fast_enough:
		var pos := global_position
		if not _has_trail_last or _trail_last.distance_to(pos) >= SkiTrail.SAMPLE_DISTANCE:
			_has_trail_last = true
			_trail_last = pos
			var right := global_basis.x.normalized()
			var ski_offset := 0.17
			var half_w := 0.055
			var foot_y := pos.y - 0.80
			var left_center := Vector3(pos.x - right.x * ski_offset, foot_y, pos.z - right.z * ski_offset)
			var right_center := Vector3(pos.x + right.x * ski_offset, foot_y, pos.z + right.z * ski_offset)
			_trail.add_sample(
				left_center - right * half_w, left_center + right * half_w,
				right_center - right * half_w, right_center + right * half_w)
	else:
		if _has_trail_last and (not grounded or not race_active):
			_trail.break_segment()
			_has_trail_last = false

func _update_visual(delta: float) -> void:
	if visual == null:
		return
	var target_lean := 0.42 * steer_input if race_active else 0.0
	if not grounded:
		target_lean *= 0.55
	visual.body.rotation.z = lerpf(visual.body.rotation.z, target_lean, clampf(10.0 * delta, 0.0, 1.0))

	var target_pitch := 0.0
	if grounded:
		var n_local := (global_transform.basis.inverse() * _last_floor_normal).normalized()
		target_pitch = atan2(n_local.z, n_local.y)
	else:
		target_pitch = clampf(-velocity.y * 0.02, -0.22, 0.32)
	visual.body.rotation.x = lerpf(visual.body.rotation.x, target_pitch, clampf(8.0 * delta, 0.0, 1.0))

	var speed_ratio := clampf(current_speed / max_speed, 0.0, 1.0)
	var crouch := 0.02
	if grounded:
		crouch = 0.02 + 0.05 * speed_ratio + 0.02 * absf(steer_input)
	visual.body.position.y = lerpf(visual.body.position.y, -crouch, clampf(6.0 * delta, 0.0, 1.0))
	visual.animate(delta, steer_input if race_active else 0.0, speed_ratio, grounded)
