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
const JUMP_VELOCITY := 9.5
const JUMP_COYOTE_TIME := 0.09
const FRICTION_ON_GROUND := 0.92
const FRICTION_IN_AIR := 0.98

## Slope / snow physics

const SLOPE_GRIP := 0.92
const DRAG_COEFFICIENT := 0.0054
const AIR_DRAG_FACTOR := 0.4
const SNOW_FRICTION := 0.85
const EDGE_GRIP := 8.5
const SKID_SCRUB := 1.35
const LANDING_SPEED_LOSS := 0.012
const LANDING_ALIGN_LOSS := 0.22
## Edges stay unsettled briefly after a heavy or crooked landing.
const LANDING_GRIP_LOSS_MAX := 0.45
const LANDING_GRIP_RECOVERY := 3.8
const LANDING_STEER_MIN := 0.55
const WALL_SPEED_LOSS_MIN := 0.12
const WALL_SPEED_LOSS_MAX := 0.42
const WALL_SCRAPE_SLOWDOWN := 1.2

## Groomed piste vs. deep powder

const POWDER_FRICTION := 2.6
const POWDER_DRAG := 1.0
const POWDER_GRIP := 4.4
const POWDER_SKID_SCRUB := 2.2
const CARVE_DRAG := 0.32
const RAMP_POP := 0.8

## World units scale

const METERS_PER_UNIT := 1.0
