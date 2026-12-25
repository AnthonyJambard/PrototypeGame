class_name LostTickCounter
extends RefCounted
## Counts the ticks that this computer did not simulate, for example because it froze.
##
## The engine simulates only a limited number of late ticks and skips the remaining time.
## Ticks usually run in groups, one group for each frame, so one long interval is not a loss.
## The counter thus compares the real time with the ticks, and uses the lowest delay in each window.

const WINDOW_TICKS := 64
const USEC_PER_SECOND := 1_000_000.0

var _ticks_per_second: float
var _last_usec := -1
## The real time minus the simulated time, in ticks.
var _delay := 0.0
var _lowest_delay := INF
var _window_ticks := 0
## The delay that is not a new loss. It has no value before the end of the first window.
var _known_delay := INF


func _init(ticks_per_second: float = Engine.physics_ticks_per_second) -> void:
	_ticks_per_second = ticks_per_second


## Call it one time in each tick. Returns the number of lost ticks that it found, usually zero.
func update(now_usec: int) -> int:
	if _last_usec >= 0:
		_delay += (now_usec - _last_usec) / USEC_PER_SECOND * _ticks_per_second - 1.0
	_last_usec = now_usec
	_lowest_delay = minf(_lowest_delay, _delay)
	_window_ticks += 1
	if _window_ticks < WINDOW_TICKS:
		return 0
	if not is_finite(_known_delay):
		_known_delay = _lowest_delay
	var lost := maxi(floori(_lowest_delay - _known_delay), 0)
	_known_delay += lost
	_window_ticks = 0
	_lowest_delay = INF
	return lost
