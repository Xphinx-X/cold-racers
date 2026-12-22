extends CharacterBody3D

class_name SkiController

## Downhill skiing controller for Cold Racers.
##
## - Gravity pulls the skier down the slope; drag and snow friction limit speed.
## - Skis point along the heading, while edge grip pulls travel toward the
##   heading. Hard turns skid and scrub speed; clean carved turns keep momentum.
## - Groomed piste grips and glides; deep powder drags, slips and slows.
## - Air time is ballistic; air steering only rotates the skis.
## - Jump button, energy-conserving ramp launches, obstacle collisions and
##   landing impacts that penalise landing with skis across the travel line.
## - Snow spray, ski trails and slope-aligned skier visual.

signal landed(impact_speed: float)
signal crashed(intensity: float)

@export var max_speed: float = GameConstants.MAX_SPEED
@export var steering_speed: float = GameConstants.STEERING_SPEED
@export var jump_velocity: float = GameConstants.JUMP_VELOCITY

var grounded: bool = false
var current_speed: float = 0.0
var race_active: bool = true
var steer_input: float = 0.0
var surface_piste: float = 1.0
var visual: SkierVisual

var _spray: CPUParticles3D
var _mist: CPUParticles3D
var _trail: SkiTrail
var _was_on_ramp := false
var _last_floor_normal := Vector3.UP
var _trail_last := Vector3.ZERO
var _has_trail_last := false
var _travel_yaw := 0.0
var _travel_ready := false
var _spray_burst_timer := 0.0
var _crash_cooldown := 0.0
var _wall_contact_rid := RID()
var _wall_free_time := 0.0
var _visual_lean := 0.0
var _landing_grip_loss := 0.0
var _coyote := 0.0
var _launch_push := Vector3.ZERO
var _yaw_rate := 0.0
var _ramp_launch_normal := Vector3.ZERO
var _ramp_rise := 0.0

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
	# A light dust cloud kicked up while gliding fast, plus a heavier plume
	# that only fires when carving hard, crossing powder or stomping a landing.
	# Fine snow dust: smaller, softer grains rather than big white blobs.
	_mist = _make_snow_emitter("SnowMist", 40, 0.50, Vector3(0.20, 0.02, 0.10), 0.105, 1.0, 2.6)
	_mist.position = Vector3(0.0, -0.80, -0.22)
	_spray = _make_snow_emitter("SnowSpray", 92, 0.80, Vector3(0.18, 0.02, 0.09), 0.135, 2.0, 5.2)
	_spray.position = Vector3(0.0, -0.79, -0.28)

	_trail = SkiTrail.new()
	_trail.name = "SkiTrail"
	add_child(_trail)

func _make_snow_emitter(emitter_name: String, amount: int, lifetime: float, box: Vector3, quad_size: float, vmin: float, vmax: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.name = emitter_name
	p.amount = amount
	p.lifetime = lifetime
	p.local_coords = false
	p.direction = Vector3(0.0, 0.7, -0.85)
	p.spread = 24.0
	p.initial_velocity_min = vmin
	p.initial_velocity_max = vmax
	p.gravity = Vector3(0.0, -10.5, 0.0)
	p.damping_min = 0.6
	p.damping_max = 1.6
	p.scale_amount_min = 0.35
	p.scale_amount_max = 1.15
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = box
	p.angle_min = -180.0
	p.angle_max = 180.0
	var quad := QuadMesh.new()
	quad.size = Vector2(quad_size, quad_size)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.albedo_color = Color(0.94, 0.97, 1.0, 0.78)
	mat.albedo_texture = _soft_dot_texture()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	quad.material = mat
	p.mesh = quad
	var grad := Gradient.new()
	grad.set_color(0, Color(1.0, 1.0, 1.0, 0.7))
	grad.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
	p.color_ramp = grad
	p.emitting = false
	add_child(p)
	return p

func _soft_dot_texture() -> GradientTexture2D:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.42, 1.0])
	g.colors = PackedColorArray([Color(1.0, 1.0, 1.0, 0.82), Color(1.0, 1.0, 1.0, 0.30), Color(1.0, 1.0, 1.0, 0.0)])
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
	# Find the nearest clear spot on the piste so recovery never drops the
	# skier straight into a rock or the side of a ramp.
	var space := get_world_3d().direct_space_state
	var z0 := global_position.z
	for dz in [0.0, 3.0, 6.0, 10.0, 14.0]:
		var z: float = z0 + dz
		var cx := TrackMath.center_x(z)
		var hw := TrackMath.half_width(z)
		for factor in [0.0, 0.22, -0.22, 0.38, -0.38, 0.52, -0.52]:
			var x: float = cx + factor * hw
			var y := TrackMath.terrain_height(x, z)
			if _is_recovery_clear(space, Vector3(x, y + 1.1, z)):
				_place_recovered(x, y, z)
				return
	var fallback_z := z0
	var fallback_x := TrackMath.center_x(fallback_z)
	_place_recovered(fallback_x, TrackMath.terrain_height(fallback_x, fallback_z), fallback_z)

func _is_recovery_clear(space: PhysicsDirectSpaceState3D, pos: Vector3) -> bool:
	if space == null:
		return true
	var sphere := SphereShape3D.new()
	sphere.radius = 0.65
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = sphere
	query.transform = Transform3D(Basis(), pos)
	query.exclude = [get_rid()]
	return space.intersect_shape(query, 4).is_empty()

func _place_recovered(x: float, y: float, z: float) -> void:
	global_position = Vector3(x, y + 0.4, z)
	var yaw := TrackMath.track_yaw(z)
	rotation.y = yaw
	_travel_yaw = yaw
	_travel_ready = true
	velocity = Vector3.ZERO
	current_speed = 6.0

func _physics_process(delta: float) -> void:
	var was_grounded := grounded
	grounded = is_on_floor()
	if not _travel_ready:
		_travel_yaw = rotation.y
		_travel_ready = true
	_crash_cooldown = maxf(_crash_cooldown - delta, 0.0)
	_landing_grip_loss = _landing_grip_loss * exp(-GameConstants.LANDING_GRIP_RECOVERY * delta)
	if _landing_grip_loss < 0.01:
		_landing_grip_loss = 0.0
	# A short coyote window lets a jump pressed just as the skis leave the
	# snow (e.g. rolling off a crest) still count.
	if grounded and race_active:
		_coyote = GameConstants.JUMP_COYOTE_TIME
	else:
		_coyote = maxf(_coyote - delta, 0.0)
	var prev_yaw := rotation.y
	var on_ramp := _check_ramp() if grounded else false
	steer_input = 0.0
	if race_active:
		_steer(delta)
	# Actual yaw rate drives the body lean further down (lateral acceleration).
	var yaw_delta := angle_difference(prev_yaw, rotation.y)
	_yaw_rate = lerpf(_yaw_rate, yaw_delta / maxf(delta, 0.0001), clampf(16.0 * delta, 0.0, 1.0))

	var jumped := false
	if race_active and (grounded or _coyote > 0.0) and Input.is_action_just_pressed("ui_accept"):
		# Pop along the surface normal: flat snow jumps straight up, while a
		# sloped piste pushes the skier slightly forward as the snow pushes back.
		var jn := get_floor_normal() if grounded else _last_floor_normal
		if jn == Vector3.ZERO or jn.y < 0.3:
			jn = Vector3.UP
		velocity.y = jn.y * jump_velocity
		_launch_push = Vector3(jn.x, 0.0, jn.z) * jump_velocity
		grounded = false
		jumped = true
		_coyote = 0.0

	var speed_ratio := clampf(current_speed / max_speed, 0.0, 1.0)
	if grounded:
		if race_active:
			var n := get_floor_normal()
			if on_ramp:
				# Near the lip the capsule can touch the crest edge and report a
				# flat, backward-tilted normal. Hold on to the steepest forward
				# ramp normal seen on this kicker so the launch still converts
				# speed along the ramp instead of popping only weakly.
				var heading := Vector3(sin(rotation.y), 0.0, cos(rotation.y))
				var rise_now := -(n.x * heading.x + n.z * heading.z) / maxf(n.y, 0.1)
				if _ramp_launch_normal == Vector3.ZERO or rise_now > _ramp_rise:
					_ramp_launch_normal = n
					_ramp_rise = rise_now
				n = _ramp_launch_normal
			else:
				_ramp_launch_normal = Vector3.ZERO
				_ramp_rise = 0.0
			_last_floor_normal = n
			surface_piste = TrackMath.piste_mask(global_position.x, global_position.z)
			var powder := 1.0 - surface_piste
			# Edge grip pulls the direction of travel toward the ski heading;
			# powder edges slot in less decisively than a groomed piste.
			var grip_base := lerpf(GameConstants.POWDER_GRIP, GameConstants.EDGE_GRIP, surface_piste)
			var grip := grip_base * (1.0 - 0.3 * absf(steer_input) * speed_ratio)
			# Edges take a moment to bite again after a heavy or crooked landing.
			grip *= 1.0 - GameConstants.LANDING_GRIP_LOSS_MAX * _landing_grip_loss
			_travel_yaw = lerp_angle(_travel_yaw, rotation.y, 1.0 - exp(-grip * delta))
			var travel := Vector3(sin(_travel_yaw), 0.0, cos(_travel_yaw))
			var gravity_vec := Vector3(0.0, -GameConstants.GRAVITY, 0.0)
			var downhill := gravity_vec - n * gravity_vec.dot(n)
			var along := downhill.dot(travel) * GameConstants.SLOPE_GRIP
			# Tucking on a straight line lowers aerodynamic drag.
			var tuck := 1.0 - 0.14 * clampf(1.0 - absf(steer_input), 0.0, 1.0) * speed_ratio
			var drag := GameConstants.DRAG_COEFFICIENT * current_speed * current_speed * tuck
			var snow_friction := lerpf(GameConstants.POWDER_FRICTION, GameConstants.SNOW_FRICTION, surface_piste) * clampf(n.y, 0.0, 1.0)
			# Sinking through untracked powder adds a steady drag, and pressing
			# the edges through a carved turn costs a little speed.
			var powder_drag := GameConstants.POWDER_DRAG * powder
			var carve_drag := GameConstants.CARVE_DRAG * absf(steer_input) * speed_ratio
			current_speed = clampf(current_speed + (along - drag - snow_friction - powder_drag - carve_drag) * delta, 0.0, max_speed)
			# Skidding: the gap between where skis point and where we travel
			# scrubs speed, so clean carved turns carry more momentum.
			var slip := angle_difference(_travel_yaw, rotation.y)
			if absf(slip) > 0.001:
				var scrub := lerpf(GameConstants.POWDER_SKID_SCRUB, GameConstants.SKID_SCRUB, surface_piste)
				current_speed = maxf(0.0, current_speed - absf(sin(slip)) * current_speed * scrub * delta)
		else:
			current_speed = move_toward(current_speed, 0.0, 16.0 * delta)
	else:
		current_speed = maxf(current_speed - GameConstants.DRAG_COEFFICIENT * GameConstants.AIR_DRAG_FACTOR * current_speed * current_speed * delta, 0.0)

	var travel_dir := Vector3(sin(_travel_yaw), 0.0, cos(_travel_yaw))
	velocity.x = travel_dir.x * current_speed
	velocity.z = travel_dir.z * current_speed
	if grounded:
		velocity.y = -2.0
		_launch_push = Vector3.ZERO
	elif not jumped:
		velocity.y -= GameConstants.GRAVITY * delta
		# Carry the forward part of a slope-normal jump pop through the air,
		# decaying gently with air drag.
		velocity.x += _launch_push.x
		velocity.z += _launch_push.z
		_launch_push *= exp(-0.25 * delta)

	var pre_velocity := velocity
	var move_velocity := velocity
	move_and_slide()

	var now_grounded := is_on_floor()
	if _was_on_ramp and not now_grounded and race_active and not jumped:
		var n := _last_floor_normal
		var rise := clampf(-(n.x * travel_dir.x + n.z * travel_dir.z) / maxf(n.y, 0.1), 0.0, 0.6)
		# Ballistic take-off: split the speed along the ramp direction into
		# horizontal and vertical parts instead of inventing extra energy.
		var ramp_angle := atan(rise)
		velocity.y = maxf(velocity.y, current_speed * sin(ramp_angle) + GameConstants.RAMP_POP)
		current_speed *= cos(ramp_angle)
	if now_grounded:
		_launch_push = Vector3.ZERO
		if not was_grounded and race_active:
			# Impact is measured along the landing surface normal: a steep
			# downslope that falls away beneath the skier cushions the touchdown,
			# while flat ground or an upslope hits much harder.
			var floor_n := get_floor_normal()
			if floor_n == Vector3.ZERO:
				floor_n = Vector3.UP
			var impact_speed := maxf(0.0, -move_velocity.dot(floor_n))
			if impact_speed > 1.0:
				_on_land(impact_speed)
		if race_active:
			_handle_wall_contacts(pre_velocity, delta)
		else:
			_wall_contact_rid = RID()
			_wall_free_time = 0.0
	_was_on_ramp = on_ramp and now_grounded
	grounded = now_grounded

	_update_effects(delta)
	_update_visual(delta)

func _handle_wall_contacts(pre_velocity: Vector3, delta: float) -> void:
	var wall_rid := RID()
	var cn_hit := Vector3.ZERO
	for i in range(get_slide_collision_count()):
		var col := get_slide_collision(i)
		var cn := col.get_normal()
		if absf(cn.y) < 0.55:
			wall_rid = col.get_collider_rid()
			cn_hit = cn
			break
	if not wall_rid.is_valid():
		_wall_free_time += delta
		if _wall_free_time > 0.2:
			_wall_contact_rid = RID()
		return
	var nrm_h := Vector3(cn_hit.x, 0.0, cn_hit.z).normalized()
	var hit_speed := maxf(0.0, -(pre_velocity.x * nrm_h.x + pre_velocity.z * nrm_h.z))
	# A fresh contact is a real impact. Staying pressed against or scraping
	# along the same obstacle is not another hit: no extra shake, just drag.
	var fresh_contact := wall_rid != _wall_contact_rid or _wall_free_time > 0.2
	if fresh_contact and hit_speed > 0.8 and _crash_cooldown <= 0.0:
		_crash_cooldown = 0.25
		var into := clampf(hit_speed / maxf(current_speed, 0.1), 0.0, 1.0)
		var loss := lerpf(GameConstants.WALL_SPEED_LOSS_MIN, GameConstants.WALL_SPEED_LOSS_MAX, into)
		current_speed *= 1.0 - loss
		crashed.emit(clampf(0.3 + 0.7 * into, 0.0, 1.0))
	else:
		current_speed = maxf(0.0, current_speed - GameConstants.WALL_SCRAPE_SLOWDOWN * delta)
	# Pushing squarely into an obstacle must not let the scalar speed keep
	# building while the body is actually held still: cap it to real progress.
	var travel := Vector3(sin(_travel_yaw), 0.0, cos(_travel_yaw))
	var progress := maxf(0.0, velocity.x * travel.x + velocity.z * travel.z)
	if progress < current_speed * 0.5:
		current_speed = progress
	_wall_contact_rid = wall_rid
	_wall_free_time = 0.0

func _on_land(impact_speed: float) -> void:
	var excess := maxf(0.0, impact_speed - 2.5)
	var loss := clampf(excess * GameConstants.LANDING_SPEED_LOSS, 0.0, 0.25)
	# Landing with the skis across the direction of travel scrubs extra speed and
	# washes the edges out for a moment, so a crooked landing skids before it
	# bites again instead of carving away cleanly.
	var slip := absf(angle_difference(_travel_yaw, rotation.y))
	var misalign := smoothstep(0.20, 1.15, slip)
	loss = clampf(loss + misalign * GameConstants.LANDING_ALIGN_LOSS, 0.0, 0.50)
	current_speed *= 1.0 - loss
	var impact_t := clampf(excess / 14.0, 0.0, 1.0)
	_landing_grip_loss = clampf(maxf(_landing_grip_loss, 0.2 + 0.5 * impact_t + 0.44 * misalign), 0.0, 1.0)
	_spray_burst_timer = clampf(0.12 + impact_speed * 0.02 + misalign * 0.22, 0.12, 0.55)
	if visual != null:
		visual.land(clampf(impact_speed / 14.0, 0.15, 1.0))
	landed.emit(impact_speed)

func _steer(delta: float) -> void:
	var input_right := Input.get_axis("ui_left", "ui_right")
	steer_input = input_right
	if input_right == 0.0:
		return
	if grounded:
		# Carved turns open up with speed; at walking pace skis can pivot.
		var speed_ratio := clampf(current_speed / max_speed, 0.0, 1.0)
		var rate := lerpf(1.22, 0.64, speed_ratio)
		var control := 1.0 - (1.0 - GameConstants.LANDING_STEER_MIN) * _landing_grip_loss
		rotate_y(-input_right * steering_speed * rate * control * delta)
	else:
		rotate_y(-input_right * steering_speed * GameConstants.AIR_CONTROL_FACTOR * 0.65 * delta)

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

func _update_effects(delta: float) -> void:
	_spray_burst_timer = maxf(_spray_burst_timer - delta, 0.0)
	var speed_ratio := clampf(current_speed / max_speed, 0.0, 1.0)
	var slip_now := absf(angle_difference(_travel_yaw, rotation.y))
	var carve := clampf(slip_now * 1.8 + absf(steer_input) * 0.5 * speed_ratio, 0.0, 1.0)
	var powder := 1.0 - surface_piste
	var burst := clampf(_spray_burst_timer / 0.35, 0.0, 1.0)
	var moving_fast := grounded and race_active and current_speed > 5.0
	var carve_strength := maxf(speed_ratio * (carve * 0.9 + powder * 0.8), burst)
	var want_spray := carve_strength > 0.18 and (moving_fast or burst > 0.0)
	if _mist.emitting != moving_fast:
		_mist.emitting = moving_fast
	if _spray.emitting != want_spray:
		_spray.emitting = want_spray
	if moving_fast:
		_mist.initial_velocity_min = lerpf(1.1, 2.0, speed_ratio)
		_mist.initial_velocity_max = lerpf(2.6, 4.4, speed_ratio)
	if want_spray:
		# Spray flies opposite the turn (outside of the carve); powder throws
		# a higher rooster tail straight behind.
		_spray.direction = Vector3(
			steer_input * 0.85,
			0.75 + 0.25 * powder + 0.35 * burst,
			-0.75 - 0.25 * powder).normalized()
		var boost := 1.0 + 0.4 * burst
		_spray.initial_velocity_min = lerpf(2.0, 4.0, speed_ratio) * boost
		_spray.initial_velocity_max = lerpf(4.6, 7.5, speed_ratio) * boost
	var pos := global_position
	if grounded and current_speed > 6.0 and race_active:
		if _has_trail_last and _trail_last.distance_to(pos) > 5.0:
			_trail.break_segment()
			_has_trail_last = false
		if not _has_trail_last or _trail_last.distance_to(pos) >= SkiTrail.SAMPLE_DISTANCE:
			_has_trail_last = true
			_trail_last = pos
			var right := global_basis.x.normalized()
			# Lay the track across the slope surface rather than flat in the air.
			right = (right - _last_floor_normal * right.dot(_last_floor_normal)).normalized()
			var ski_offset := 0.17
			var half_w := 0.048
			var foot_y := pos.y - 0.78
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
	var speed_ratio := clampf(current_speed / max_speed, 0.0, 1.0)
	# Body lean follows real lateral acceleration in the turn:
	# tan(lean) = v * yaw_rate / g, softened for the rig's proportions. Slow
	# pivots barely lean and mid-air the body stays almost upright.
	var lean_from_turn := atan(-current_speed * _yaw_rate / GameConstants.GRAVITY)
	var target_lean := 0.0
	if race_active:
		target_lean = clampf(lean_from_turn * (0.64 if grounded else 0.30), -0.62, 0.62)
	_visual_lean = lerpf(_visual_lean, target_lean, clampf(8.0 * delta, 0.0, 1.0))

	var target_pitch := 0.0
	var slope_roll := 0.0
	if grounded:
		var n_local := (global_transform.basis.inverse() * _last_floor_normal).normalized()
		target_pitch = atan2(n_local.z, n_local.y)
		slope_roll = -atan2(n_local.x, n_local.y) * 0.7
	else:
		target_pitch = clampf(-velocity.y * 0.02, -0.22, 0.32)
	# Feet and skis stay planted; only terrain bank gently rolls the base.
	# Turn lean is articulated by the skier rig through hips, torso and head.
	visual.body.rotation.z = lerpf(visual.body.rotation.z, slope_roll * 0.45, clampf(8.0 * delta, 0.0, 1.0))
	visual.body.rotation.x = lerpf(visual.body.rotation.x, target_pitch, clampf(8.0 * delta, 0.0, 1.0))

	# Keep the base at snow level so skis and boots never sink into the piste;
	# speed tuck and landing absorption are handled by the rig's knees/torso.
	visual.body.position.y = lerpf(visual.body.position.y, 0.0, clampf(8.0 * delta, 0.0, 1.0))
	visual.animate(delta, steer_input if race_active else 0.0, speed_ratio, grounded, _visual_lean)
