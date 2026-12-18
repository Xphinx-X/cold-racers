## SkiController prototype

###############################################################################
# TODO: Implement the basic downhill skiing controller.
#
# Planned behavior:
# - Player moves downhill along the slope.
# - Left/right steering changes direction.
# - Jump over rocks and ramps.
# - Basic air control while jumping.
# - Collision detection with obstacles.
#
# This file is a placeholder for the first implementation pass.
###############################################################################

extends CharacterBody3D

class_name SkiController

@export var max_speed: float = GameConstants.MAX_SPEED
@export var steering_speed: float = GameConstants.STEERING_SPEED

func _physics_process(_delta: float) -> void:
    pass
