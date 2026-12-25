class_name RemotePilotDriver
extends PilotDriver
## On a client: shows the pilot of a different player.
##
## The pilot is shown a short time in the past, between two poses from the server.
## Thus late or lost packets do not cause a jump.

## 8 ticks are 62.5 ms.
const DELAY_TICKS := 8.0
## If the playback time is wrong by more ticks than this, it changes immediately.
const MAX_DRIFT_TICKS := 32.0
const DRIFT_CORRECTION := 0.02

var _ticks: Array[int] = []
var _poses: Array[PilotPose] = []
var _playback_tick := 0.0


## Adds the pose of one server tick. The ticks must increase.
func add_pose(tick: int, pose: PilotPose) -> void:
	_ticks.append(tick)
	_poses.append(pose)


func _physics_process(_delta: float) -> void:
	if _ticks.is_empty():
		return
	var is_reset := _advance_playback()
	while _ticks.size() > 1 and _ticks[1] <= _playback_tick:
		_ticks.pop_front()
		_poses.pop_front()
	pilot.apply_pose(_current_pose())
	if is_reset:
		pilot.reset_physics_interpolation()


## Returns true if the playback time jumped.
func _advance_playback() -> bool:
	_playback_tick += 1.0
	var drift: float = _ticks.back() - DELAY_TICKS - _playback_tick
	if absf(drift) > MAX_DRIFT_TICKS:
		_playback_tick += drift
		return true
	_playback_tick += drift * DRIFT_CORRECTION
	return false


func _current_pose() -> PilotPose:
	if _ticks.size() == 1 or _playback_tick <= _ticks[0]:
		return _poses[0]
	return _poses[0].interpolate(
			_poses[1], (_playback_tick - _ticks[0]) / (_ticks[1] - _ticks[0]))
