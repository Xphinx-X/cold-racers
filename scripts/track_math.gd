extends RefCounted
class_name TrackMath

## Shared math for the Cold Racers downhill track.
## The track runs along +Z (downhill) with an S-curved corridor cut into a
## valley between steep snowy banks.

const SPAWN_Z := -185.0
const FINISH_Z := 300.0
const TRACK_START_Z := -190.0
const TERRAIN_Z_MIN := -230.0
const TERRAIN_Z_MAX := 420.0
const TERRAIN_X_HALF := 140.0
const SLOPE_DROP := 0.27

static func center_x(z: float) -> float:
	var t := z - TRACK_START_Z
	return 16.0 * sin(t * 0.016) + 7.0 * sin(t * 0.034 + 1.2)

static func center_slope(z: float) -> float:
	var t := z - TRACK_START_Z
	return 16.0 * 0.016 * cos(t * 0.016) + 7.0 * 0.034 * cos(t * 0.034 + 1.2)

static func half_width(z: float) -> float:
	var t := z - TRACK_START_Z
	return 15.0 + 3.0 * sin(t * 0.022 + 0.5)

static func base_height(z: float) -> float:
	return -SLOPE_DROP * (z - SPAWN_Z)

static func noise(x: float, z: float) -> float:
	return sin(x * 0.11 + z * 0.07) * 0.5 \
		+ sin(x * 0.23 - z * 0.19 + 1.7) * 0.3 \
		+ sin(x * 0.51 + z * 0.43 + 4.1) * 0.2

static func terrain_height(x: float, z: float) -> float:
	var dx := x - center_x(z)
	var hw := half_width(z)
	var outside := absf(dx) - hw
	var h := base_height(z)
	if outside > 0.0:
		h += 14.0 * (1.0 - exp(-outside / 18.0)) + 0.35 * outside
		h += 3.0 * noise(x, z) * smoothstep(0.0, 20.0, outside)
		h += 0.15 * noise(x * 3.1, z * 3.1) * smoothstep(0.0, 8.0, outside)
		# Wind-blown powder drifts just off the groomed piste.
		h += 0.45 * noise(x * 0.9 + 3.1, z * 0.9) * smoothstep(0.0, 10.0, outside)
		# Sculpted pillow drifts and wind-carved ridges on the open banks. These
		# fade in past the piste edge so the race corridor stays unchanged.
		var bank := smoothstep(1.8, 15.0, outside)
		var dunes := sin(x * 0.47 + z * 0.21 + 1.3 * noise(x * 0.16, z * 0.16) + 2.1)
		dunes += 0.55 * sin(x * 0.83 - z * 0.29 + 1.8 * noise(x * 0.22 + 4.0, z * 0.22))
		dunes += 0.35 * sin(x * 0.29 + z * 0.61 + 1.1 * noise(x * 0.12 + 7.0, z * 0.12))
		h += 0.72 * dunes * bank
		h += 0.28 * noise(x * 1.35 + 5.3, z * 1.35) * smoothstep(0.8, 7.0, outside)
	else:
		h += 0.004 * (dx * dx - hw * hw)
	# The groomed corridor is machine-smoothed; keep most of the lumpy
	# wind-blown relief for the unmanaged snow off-piste.
	var corridor := 1.0 - smoothstep(hw * 0.94, hw * 1.12, absf(dx))
	h += 0.30 * noise(x * 1.6, z * 1.6) * lerpf(1.0, 0.42, corridor)
	return h

## Piste mask (1 = groomed corridor, 0 = powder) for the snow shader.
static func piste_mask(x: float, z: float) -> float:
	var dx := absf(x - center_x(z))
	var hw := half_width(z)
	return 1.0 - smoothstep(hw * 0.94, hw * 1.10, dx)

## Normalised lateral position across the piste (0 = left edge, 1 = right).
static func piste_lateral(x: float, z: float) -> float:
	var dx := x - center_x(z)
	var hw := half_width(z)
	return clampf(dx / hw * 0.5 + 0.5, 0.0, 1.0)

static func spawn_position() -> Vector3:
	var x := center_x(SPAWN_Z)
	return Vector3(x, terrain_height(x, SPAWN_Z), SPAWN_Z)

static func finish_position() -> Vector3:
	var x := center_x(FINISH_Z)
	return Vector3(x, terrain_height(x, FINISH_Z), FINISH_Z)

static func track_yaw(z: float) -> float:
	return atan2(center_slope(z), 1.0)
