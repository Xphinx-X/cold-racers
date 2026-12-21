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
	var tpos := follow_target.global_position
	var behind := -follow_target.global_basis.z.normalized()
	var target_pos := tpos + behind * camdist + Vector3.UP * camheight
	var weight := 1.0 - exp(-smoothness * delta)
	global_position = global_position.lerp(target_pos, weight)
	look_at(tpos + Vector3.UP * height_look_offset, Vector3.UP)

	if _camera != null:
		var speed := 0.0
		var player := follow_target as SkiController
		if player != null:
			speed = clampf(player.current_speed / player.max_speed, 0.0, 1.0)
		var target_fov := lerpf(base_fov, max_fov, speed)
		_camera.fov = lerpf(_camera.fov, target_fov, clampf(3.0 * delta, 0.0, 1.0))

	if _shake > 0.001:
		var t := Time.get_ticks_msec() * 0.001
		rotate_object_local(Vector3.RIGHT, sin(t * 61.0) * 0.035 * _shake)
		rotate_object_local(Vector3.UP, sin(t * 47.0 + 1.3) * 0.025 * _shake)
		rotate_object_local(Vector3.FORWARD, sin(t * 53.0 + 2.1) * 0.03 * _shake)
		_shake = lerpf(_shake, 0.0, 1.0 - exp(-6.0 * delta))
