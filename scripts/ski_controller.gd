extends CharacterBody3D

class_name SkiController

## Downhill skiing controller for the Cold Racers prototype.
##
## - Moves downhill along the slope.
## - Left/right steering changes direction.
## - Jumps over rocks and ramps.
## - Air control while jumping.
## - Collides with obstacles and ground via move_and_slide().

@export var max_speed: float = GameConstants.MAX_SPEED
@export var steering_speed: float = GameConstants.STEERING_SPEED
@export var acceleration: float = GameConstants.SLOPE_ACCELERATION
@export var jump_velocity: float = GameConstants.JUMP_VELOCITY

var grounded: bool = false
var current_speed: float = 0.0

func _ready() -> void:
	floor_max_angle = deg_to_rad(50.0)
	floor_snap_length = 0.6
	up_direction = Vector3.UP
	_ensure_collision()
	_ensure_visual()

func _ensure_collision() -> void:
	if get_node_or_null("CollisionShape3D") != null:
		return
	var shape := CapsuleShape3D.new()
	shape.radius = 0.35
	shape.height = 1.4
	var cs := CollisionShape3D.new()
	cs.name = "CollisionShape3D"
	cs.shape = shape
	add_child(cs)

func _ensure_visual() -> void:
	if get_node_or_null("Mesh") != null:
		return
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.85, 0.15, 0.12)
	var mesh := CapsuleMesh.new()
	mesh.radius = 0.35
	mesh.height = 1.4
	mesh.material = mat
	var mi := MeshInstance3D.new()
	mi.name = "Mesh"
	mi.mesh = mesh
	add_child(mi)

func _physics_process(delta: float) -> void:
	grounded = is_on_floor()
	_steer(delta)

	var jumped := false
	if grounded and Input.is_action_just_pressed("ui_accept"):
		velocity.y = jump_velocity
		grounded = false
		jumped = true

	if grounded:
		current_speed = move_toward(current_speed, max_speed, acceleration * delta)
	else:
		current_speed = maxf(current_speed, 0.0)

	var forward := global_transform.basis.z.normalized()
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

func _steer(delta: float) -> void:
	var input_right := Input.get_axis("ui_left", "ui_right")
	if input_right == 0.0:
		return
	var factor := 1.0 if grounded else GameConstants.AIR_CONTROL_FACTOR
	rotate_y(input_right * steering_speed * factor * delta)
