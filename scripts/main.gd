extends Node3D
class_name Main

## Cold Racers root scene controller.
##
## Responsibilities:
## - Spawn and position the player at the start marker.
## - Track the race state.
## - Hook up input and game flow later.

@onready var mountain: MountainEnvironment = get_node_or_null("MountainEnvironment")
@onready var camera_rig: CameraController = get_node_or_null("CameraRig")

var player: SkiController
var race_started: bool = false

func _ready() -> void:
	_setup_player()

func _setup_player() -> void:
	if mountain == null:
		return
	var start_marker := mountain.get_node_or_null("Slope/StartMarker") as Node3D
	if start_marker == null:
		return
	player = SkiController.new()
	player.name = "Player"
	add_child(player)
	player.global_position = start_marker.global_position + Vector3(0.0, 1.2, 0.0)
	if camera_rig != null:
		camera_rig.follow_target = player
