extends Node3D
class_name PlayerSpawner

## Spawns the skier at the start marker and wires the camera.

@onready var start_marker: Marker3D = get_node_or_null("StartMarker")
@onready var camera_rig: Node3D = get_node_or_null("../CameraRig")
@onready var camera_ctrl: CameraController = get_node_or_null("../CameraRig/CameraController")

var player: SkiController

func _ready() -> void:
    if start_marker == null:
        return
    player = SkiController.new()
    player.name = "Player"
    player.global_position = start_marker.global_position + Vector3(0, 1.2, 0)
    player.collision_mask = 1
    add_child(player)
    if camera_ctrl != null and camera_ctrl.has_method("_ready"):
        camera_ctrl.follow_target = player
