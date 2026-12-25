extends RefCounted
## Checks that only real losses count, and not the usual groups of ticks.

const TICK_RATE := 128.0
const FRAME_RATES: Array[float] = [10.0, 60.0, 144.0]

var _counter := LostTickCounter.new(TICK_RATE)
var _time := 0.0
var _tick_time := 0.0


func test_groups_of_ticks_are_not_a_loss() -> void:
	for frame_rate in FRAME_RATES:
		_counter = LostTickCounter.new(TICK_RATE)
		var lost := _run(20.0, frame_rate)
		assert(lost == 0, "%d lost ticks at %.0f FPS" % [lost, frame_rate])


func test_a_freeze_is_counted_one_time() -> void:
	_run(5.0, 60.0)
	_skip(0.5)
	var lost := _run(5.0, 60.0)
	assert(absi(lost - 64) <= 1, "0.5 s are 64 ticks, counted %d" % lost)
	assert(_run(20.0, 60.0) == 0, "The same loss must not count again")


func test_a_change_of_the_frame_rate_is_not_a_loss() -> void:
	var lost := 0
	for i in 10:
		for frame_rate in FRAME_RATES:
			lost += _run(2.0, frame_rate)
	assert(lost <= 1, "Counted %d lost ticks" % lost)


## Runs the ticks in groups, as the engine does. Returns the number of lost ticks.
func _run(seconds: float, frame_rate: float) -> int:
	var lost := 0
	for frame in roundi(seconds * frame_rate):
		_time += 1.0 / frame_rate
		while _tick_time <= _time:
			_tick_time += 1.0 / TICK_RATE
			lost += _counter.update(roundi(_time * 1e6))
	return lost


## The time continues, but the engine does not simulate the ticks.
func _skip(seconds: float) -> void:
	_time += seconds
	_tick_time += seconds
