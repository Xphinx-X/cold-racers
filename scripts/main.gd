extends Node3D
class_name Main

## Cold Racers root scene controller:
## - Spawns the player at the start marker and wires the follow camera.
## - Runs the race timer and detects finish line / out-of-bounds.
## - Shows the HUD and results screen, and restarts the race.

@onready var mountain: MountainEnvironment = get_node_or_null("MountainEnvironment")
@onready var camera_rig: CameraController = get_node_or_null("CameraRig")

enum RaceState { RACING, FINISHED, DNF }

var player: SkiController
var hud: RaceHud
var state: RaceState = RaceState.RACING
var race_time: float = 0.0
var _restart_cooldown: float = 0.0
var _stuck_time: float = 0.0
var _stuck_anchor := Vector3.ZERO
var _snowfall: Node3D

func _ready() -> void:
	_setup_player()
	hud = RaceHud.new()
	hud.name = "HUD"
	add_child(hud)
	hud.restart_requested.connect(_restart)

func _setup_player() -> void:
	if mountain == null:
		return
	var start_marker := mountain.get_node_or_null("Slope/StartMarker") as Node3D
	if start_marker == null:
		return
	player = SkiController.new()
	player.name = "Player"
	add_child(player)
	player.global_position = start_marker.global_position + Vector3(0.0, 1.0, 0.0)
	player.rotation.y = TrackMath.track_yaw(start_marker.global_position.z)
	player.landed.connect(_on_player_landed)
	player.crashed.connect(_on_player_crashed)
	if camera_rig != null:
		camera_rig.follow_target = player
	_snowfall = mountain.get_node_or_null("Snowfall") as Node3D
	_stuck_anchor = player.global_position

func _on_player_landed(impact_speed: float) -> void:
	if camera_rig != null:
		camera_rig.add_shake(clampf(impact_speed / 22.0, 0.04, 0.5))

func _on_player_crashed(intensity: float) -> void:
	if camera_rig != null:
		camera_rig.add_shake(0.2 + 0.35 * intensity)

func _physics_process(delta: float) -> void:
	if player == null:
		return
	if _snowfall != null and is_instance_valid(_snowfall):
		_snowfall.global_position = player.global_position + Vector3(0.0, 6.0, 3.0)

	match state:
		RaceState.RACING:
			race_time += delta
			if hud != null:
				hud.set_stats(race_time, player.current_speed)
			# Nudge a skier back onto the centre line if they stop making
			# progress, e.g. wedged against a rock or ramp edge.
			var p := player.global_position
			if Vector2(p.x - _stuck_anchor.x, p.z - _stuck_anchor.z).length() > 2.5:
				_stuck_anchor = p
				_stuck_time = 0.0
			else:
				_stuck_time += delta
				if _stuck_time > 3.5:
					player.recover_to_track()
					_stuck_anchor = player.global_position
					_stuck_time = 0.0
			if p.z >= TrackMath.FINISH_Z:
				_finish_race(false)
			elif p.z > TrackMath.TERRAIN_Z_MAX + 5.0 or p.y < TrackMath.base_height(TrackMath.FINISH_Z) - 90.0:
				_finish_race(true)
		RaceState.FINISHED, RaceState.DNF:
			_restart_cooldown -= delta
			# Space / Enter or Esc restarts once the results card has settled.
			if _restart_cooldown <= 0.0 and (Input.is_action_just_pressed("ui_accept") or Input.is_action_just_pressed("ui_cancel")):
				_restart()

func _finish_race(dnf: bool) -> void:
	state = RaceState.DNF if dnf else RaceState.FINISHED
	_restart_cooldown = 0.6
	if player != null:
		player.end_race()
	if hud != null:
		hud.set_stats(race_time, 0.0)
		hud.show_results(race_time, dnf)

func _restart() -> void:
	Input.action_release("ui_left")
	Input.action_release("ui_right")
	Input.action_release("ui_accept")
	get_tree().reload_current_scene()
