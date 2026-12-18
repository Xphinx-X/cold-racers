extends Node

## Cold Racers input configuration.

## Input actions used by the skiing prototype:
## - move_left, move_right
## - jump
##
## These are mapped to Godot ui actions by default so the prototype
## works with standard keyboard controls until a custom mapping is added.

const ACTIONS := {
    "move_left": "ui_left",
    "move_right": "ui_right",
    "jump": "ui_accept",
}
