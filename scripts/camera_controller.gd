extends Node3D
class_name CameraController

## Follow camera for the skiing prototype.
## Attach to a rig node with a Camera3D child; the rig tracks the player.

@export var follow_target: Node3D = null
@export var camdist: float = 14.0
@export var camheight: float = 5.0
@export var height_look_offset: float = 1.0
@export var smoothness: float = 8.0

func _ready() -> void:
	if follow_target == null:
		follow_target = get_parent().get_node_or_null("Player")

func _physics_process(delta: float) -> void:
	if follow_target == null or not is_instance_valid(follow_target):
		return
	var tpos := follow_target.global_position
	var behind := -follow_target.global_basis.z.normalized()
	var target_pos := tpos + behind * camdist + Vector3.UP * camheight
	var weight := 1.0 - exp(-smoothness * delta)
	global_position = global_position.lerp(target_pos, weight)
	look_at(tpos + Vector3.UP * height_look_offset, Vector3.UP)
