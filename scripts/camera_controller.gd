extends Node3D
class_name CameraController

## Follow camera for Cold Racers. Attach to a rig node with a Camera3D child;
## the rig tracks the player from behind, widening the view with speed.

@export var follow_target: Node3D = null
@export var camdist: float = 12.0
@export var camheight: float = 4.6
@export var height_look_offset: float = 1.0
@export var smoothness: float = 7.0
@export var base_fov: float = 72.0
@export var max_fov: float = 88.0

var _initialized := false
var _camera: Camera3D
var _shake := 0.0

func add_shake(amount: float) -> void:
	_shake = clampf(maxf(_shake, amount), 0.0, 1.0)

func _ready() -> void:
	_camera = get_node_or_null("Camera") as Camera3D
	if follow_target == null:
		follow_target = get_parent().get_node_or_null("Player")
	_snap()

func _snap() -> void:
	if follow_target == null or not is_instance_valid(follow_target):
		return
	var tpos := follow_target.global_position
	var behind := -follow_target.global_basis.z.normalized()
	global_position = tpos + behind * camdist + Vector3.UP * camheight
	look_at(tpos + Vector3.UP * height_look_offset, Vector3.UP)
	_initialized = true

func _physics_process(delta: float) -> void:
	if follow_target == null or not is_instance_valid(follow_target):
		return
	if not _initialized:
		_snap()
		return
	var speed := 0.0
	var player := follow_target as SkiController
	var steer := 0.0
	if player != null:
		speed = clampf(player.current_speed / player.max_speed, 0.0, 1.0)
		steer = player.steer_input if player.race_active else 0.0

	var tpos := follow_target.global_position
	var behind := -follow_target.global_basis.z.normalized()
	# Pull back a little at speed so the mountain opens up ahead.
	var dist := camdist + 1.4 * speed
	var target_pos := tpos + behind * dist + Vector3.UP * (camheight + 0.35 * speed)
	var weight := 1.0 - exp(-smoothness * delta)
	global_position = global_position.lerp(target_pos, weight)
	look_at(tpos + Vector3.UP * height_look_offset, Vector3.UP)

	if _camera != null:
		var target_fov := lerpf(base_fov, max_fov, speed)
		_camera.fov = lerpf(_camera.fov, target_fov, clampf(3.0 * delta, 0.0, 1.0))
		# Subtle bank into carved turns, like a camera operator leaning with
		# the skier.
		var target_roll := -steer * 0.055 * (0.35 + 0.65 * speed)
		_camera.rotation.z = lerpf(_camera.rotation.z, target_roll, 1.0 - exp(-4.5 * delta))

	if _shake > 0.0005:
		var t := Time.get_ticks_msec() * 0.001
		rotate_object_local(Vector3.RIGHT, sin(t * 58.0) * 0.035 * _shake)
		rotate_object_local(Vector3.UP, sin(t * 45.0 + 1.3) * 0.022 * _shake)
		rotate_object_local(Vector3.FORWARD, sin(t * 51.0 + 2.1) * 0.026 * _shake)
		# One quick jolt that settles smoothly to zero.
		_shake *= exp(-9.5 * delta)
		if _shake < 0.004:
			_shake = 0.0
	else:
		_shake = 0.0
