extends Node

## Global game constants for Cold Racers

class_name GameConstants

const VERSION := "0.1.0"

## Physics tuning for the skiing prototype (meters / seconds)

const GRAVITY := 24.0
const SLOPE_ACCELERATION := 7.0
const MAX_SPEED := 32.0
const STEERING_SPEED := 2.4
const AIR_CONTROL_FACTOR := 0.45
const JUMP_VELOCITY := 10.5
const FRICTION_ON_GROUND := 0.92
const FRICTION_IN_AIR := 0.98

## Slope / snow physics

const SLOPE_GRIP := 0.92
const DRAG_COEFFICIENT := 0.0062
const STEER_SCRUB := 0.22

## World units scale

const METERS_PER_UNIT := 1.0
