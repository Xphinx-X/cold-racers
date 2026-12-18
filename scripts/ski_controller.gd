extends CharacterBody3D

class_name SkiController

## Basic downhill skiing controller for the Cold Racers prototype.
##
## Planned behavior:
## - Player moves downhill along the slope.
## - Left/right steering changes direction.
## - Jump over rocks and ramps.
## - Basic air control while jumping.
## - Collision detection with obstacles.

@export var max_speed: float = GameConstants.MAX_SPEED
@export var steering_speed: float = GameConstants.STEERING_SPEED

@onready var start_marker: Marker3D = get_node_or_null("../../StartMarker")

var grounded: bool = false
var jumping: bool = false
var current_speed: float = 0.0
var forward_direction: Vector3 = Vector3.Z
var right_direction: Vector3 = Vector3.X
var air_time: float = 0.0

const JUMP_VELOCITY := 400.0
const GROUND_CHECK_RADIUS := 0.5
const GROUND_CHECK_OFFSET := Vector3(0, -0.4, 0)

func _ready() -> void:
    if start_marker:
        global_position = start_marker.global_position + Vector3(0.0, 1.0, 0.0)
        forward_direction = Vector3.Z
        right_direction = Vector3.X
        current_speed = 0.0

func _physics_process(delta: float) -> void:
    _update_ground_state()
    _apply_steering(delta)
    _apply_downhill_force(delta)
    _apply_jump(delta)
    _apply_air_control(delta)
    _move_and_collide()
    _update_camera_hint()

func _update_ground_state() -> void:
    var space_state = get_world_3d().direct_space_state
    var query = PhysicsRayQueryParameters3D.create(
        global_position,
        global_position + GROUND_CHECK_OFFSET,
        collision_mask
    )
    var result = space_state.intersect_ray(query)
    grounded = result.empty() == false

func _apply_steering(delta: float) -> void:
    var input_right = Input.get_axis("ui_left", "ui_right")
    var turn_angle = input_right * steering_speed * delta
    if grounded:
        _rotate_forward_direction(turn_angle)
    else:
        _rotate_forward_direction(turn_angle * GameConstants.AIR_CONTROL_FACTOR)

func _rotate_forward_direction(turn_angle: float) -> void:
    var quat = Quaternion.from_euler(Vector3(0.0, turn_angle, 0.0))
    forward_direction = quat * forward_direction
    forward_direction = forward_direction.normalized()
    right_direction = Vector3.CROSS(forward_direction, Vector3.UP).normalized()

func _apply_downhill_force(delta: float) -> void:
    var downhill_direction = Vector3.Z.rotated(Vector3.UP, -0.12)
    var target_velocity = downhill_direction * current_speed
    var steering_velocity = right_direction * Input.get_axis("ui_left", "ui_right") * 40.0
    velocity = target_velocity + steering_velocity
    if grounded:
        velocity.y = 0.0

func _apply_jump(delta: float) -> void:
    if Input.is_action_just_pressed("ui_accept") and grounded:
        jumping = true
        velocity.y = JUMP_VELOCITY
        grounded = false

func _apply_air_control(delta: float) -> void:
    if not grounded:
        air_time += delta
        var air_steering = Input.get_axis("ui_left", "ui_right") * 60.0 * GameConstants.AIR_CONTROL_FACTOR
        velocity.x += air_steering * delta
        velocity.z += Input.get_axis("ui_up", "ui_down") * 120.0 * GameConstants.AIR_CONTROL_FACTOR * delta

func _move_and_collide() -> void:
    move_and_slide()
    if not grounded:
        current_speed = velocity.length()
        current_speed = min(current_speed, max_speed)
    else:
        current_speed = lerp(current_speed, max_speed, 0.1)

func _update_camera_hint() -> void:
    pass
