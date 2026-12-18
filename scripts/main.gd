extends Node3D
class_name Main

## Cold Racers root scene controller.
##
## Responsibilities:
## - Spawn and position the player.
## - Track the race state.
## - Hook up input and game flow later.

@onready var mountain: MountainEnvironment = get_node_or_null("MountainEnvironment")

var player: SkiController
var race_started: bool = false

func _ready() -> void:
    _setup_player()
    _setup_input()

func _setup_player() -> void:
    if mountain == null:
        return
    var start_pos = mountain.get_node_or_null("Slope/StartMarker")
    if start_pos == null:
        return
    player = SkiController.new()
    player.name = "Player"
    add_child(player)
    player.global_position = start_pos.global_position + Vector3(0.0, 1.0, 0.0)
    player.collision_mask = 1

func _setup_input() -> void:
    pass

func _unhandled_input(event: InputEvent) -> void:
    pass
