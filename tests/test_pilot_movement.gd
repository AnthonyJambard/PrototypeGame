extends Node
## Checks the pilot movement on simple geometry. The pilot looks along -Z.
##
## The tests call `simulate()` directly, so many ticks run in one physics frame.

const TICK := 1.0 / 128.0
const PILOT_SCENE := preload("res://scenes/player/pilot.tscn")

var _pilot: Pilot


func before_each() -> void:
	_pilot = PILOT_SCENE.instantiate()
	add_child(_pilot)
	_pilot.set_physics_process(false)
	_pilot.get_node(^"LocalInput").set_physics_process(false)
	_add_box(Vector3(200.0, 1.0, 200.0), Vector3(0.0, -0.5, 0.0))
	await _settle()


func test_walk_and_sprint_reach_their_speeds() -> void:
	_pilot.command.move = Vector2(0.0, 1.0)
	_run(1.0)
	_assert_near(_speed(), _pilot.settings.walk_speed, 0.05, "Walk speed")
	_pilot.command.sprint = true
	_run(1.0)
	_assert_near(_speed(), _pilot.settings.sprint_speed, 0.05, "Sprint speed")
	assert(_pilot.global_position.z < -5.0, "Forward must move the pilot along -Z")
	_pilot.command.move = Vector2.ZERO
	_run(1.0)
	_assert_near(_speed(), 0.0, 0.01, "Speed after stop")


func test_sprint_works_only_forward() -> void:
	_pilot.command.move = Vector2(0.0, -1.0)
	_pilot.command.sprint = true
	_run(1.0)
	_assert_near(_speed(), _pilot.settings.walk_speed, 0.05, "Backward speed")


func test_double_jump_is_higher_and_limited_to_two_jumps() -> void:
	var single := _jump_and_get_peak(1)
	var double := _jump_and_get_peak(2)
	var triple := _jump_and_get_peak(3)
	assert(single > 1.2 and single < 1.5, "Single jump height: %.2f" % single)
	assert(double > 2.4 and double < 2.9, "Double jump height: %.2f" % double)
	_assert_near(triple, double, 0.05, "A third jump must have no effect. Height")


func test_early_jump_press_works_at_the_landing() -> void:
	_press_jump()
	_pilot.air_jumps_left = 0
	_run_until(func() -> bool: return _pilot.velocity.y < 0.0 and _pilot.global_position.y < 0.3)
	_press_jump()
	_run(0.15)
	assert(_pilot.velocity.y > 3.0, "A jump press just before the landing must cause a jump")


func test_late_jump_after_an_edge_keeps_the_double_jump() -> void:
	_add_box(Vector3(4.0, 3.0, 4.0), Vector3(0.0, 1.5, 0.0))
	await _settle(Vector3(0.0, 3.0, 0.0))
	_pilot.command.move = Vector2(0.0, 1.0)
	_run_until(func() -> bool: return _pilot.get_state() == PilotState.AIR)
	_run(0.05)
	_press_jump()
	assert(_pilot.velocity.y > 6.0, "A late jump must work")
	assert(_pilot.air_jumps_left == 1, "A late jump must not use the double jump")


func test_slide_boosts_then_slows_down() -> void:
	_sprint()
	_pilot.command.crouch = true
	_run(0.1)
	assert(_pilot.get_state() == PilotState.SLIDE, "Crouch at sprint speed must start a slide")
	assert(_speed() > _pilot.settings.sprint_speed + 2.0, "A slide must start with a boost")
	_run(4.0)
	assert(_pilot.get_state() == PilotState.GROUND, "A slide must end")
	_assert_near(_speed(), _pilot.settings.crouch_speed, 0.05, "Speed after the slide")


func test_slide_boost_has_a_cooldown() -> void:
	_sprint()
	_pilot.command.crouch = true
	_run(0.1)
	_press_jump()
	var speed := _speed()
	_run_until(func() -> bool: return _pilot.get_state() == PilotState.SLIDE)
	assert(_speed() <= speed + 0.01, "A second slide in the cooldown must not add speed")
	assert(_speed() > speed - 0.5, "A slide hop must keep the speed")


func test_slide_goes_faster_downhill() -> void:
	var slope := _add_box(Vector3(10.0, 1.0, 120.0), Vector3(0.0, 20.0, -50.0))
	slope.rotation_degrees.x = -20.0
	await _settle(Vector3(0.0, 40.0, 0.0))
	_run(3.0)
	assert(_pilot.get_state() == PilotState.GROUND, "The pilot must stand on the slope")
	_pilot.command.move = Vector2(0.0, 1.0)
	_sprint(0.5)
	_pilot.command.crouch = true
	_run(0.1)
	var speed := _speed()
	_run(1.0)
	assert(_pilot.get_state() == PilotState.SLIDE, "The pilot must stay on the slope")
	assert(_speed() > speed + 0.5, "Speed must increase: %.2f to %.2f" % [speed, _speed()])


func test_pilot_stays_crouched_below_a_low_bar() -> void:
	_add_box(Vector3(6.0, 1.0, 6.0), Vector3(0.0, 1.7, -10.0))
	_pilot.command.crouch = true
	_pilot.command.move = Vector2(0.0, 1.0)
	_run(4.0)
	_pilot.command.crouch = false
	_run(0.2)
	assert(_pilot.is_crouched, "The pilot must not stand up into the bar")
	_run(4.0)
	assert(not _pilot.is_crouched, "The pilot must stand up after the bar")


func test_wall_run_is_fast_level_and_limited_in_time() -> void:
	await _add_wall_and_settle()
	_jump_onto_wall()
	var height := _pilot.global_position.y
	_run(0.9)
	assert(_pilot.get_state() == PilotState.WALL_RUN, "The wall run must continue")
	_assert_near(_speed(), _pilot.settings.wall_run_speed, 1.0, "Wall run speed")
	assert(_pilot.global_position.y >= height, "The pilot must not sink at the start")
	_run(1.0)
	assert(_pilot.get_state() != PilotState.WALL_RUN, "The wall run must end")


func test_wall_run_sinks_no_faster_than_the_limit() -> void:
	await _add_wall_and_settle()
	await _settle(Vector3(0.0, 6.0, 0.0))
	_pilot.velocity.z = -9.0
	_pilot.command.move = Vector2(0.0, 1.0)
	_run_until(func() -> bool: return _pilot.get_state() == PilotState.WALL_RUN)
	var fastest := 0.0
	while _pilot.get_state() == PilotState.WALL_RUN:
		fastest = maxf(fastest, -_pilot.velocity.y)
		_run(TICK)
	_assert_near(fastest, _pilot.settings.wall_run_max_sink_speed, 0.01, "Fastest sink speed")


func test_wall_jump_pushes_away_and_restores_the_double_jump() -> void:
	await _add_wall_and_settle()
	_sprint(0.5)
	_press_jump()
	_pilot.air_jumps_left = 0
	_run_until(func() -> bool: return _pilot.get_state() == PilotState.WALL_RUN)
	_run(0.3)
	_press_jump()
	assert(_pilot.velocity.x < -4.0, "The wall jump must push away from the wall")
	assert(_pilot.velocity.y > 5.0, "The wall jump must go up")
	assert(_pilot.air_jumps_left == 1, "The double jump must be available")
	_run(0.5)
	assert(_pilot.velocity.x < -4.0, "Forward input must not remove the push")


func test_same_wall_does_not_work_again_at_the_same_height() -> void:
	await _add_wall_and_settle()
	_jump_onto_wall()
	_run(0.3)
	var height := _pilot.global_position.y
	_press_jump()
	_pilot.command.yaw = -PI / 4.0
	_run(0.2)
	_press_jump()
	_run_until(func() -> bool: return _pilot.get_state() != PilotState.AIR)
	assert(_pilot.global_position.y < height, "The pilot must not climb one wall")


func test_wall_run_stops_without_forward_input() -> void:
	await _add_wall_and_settle()
	_jump_onto_wall()
	_pilot.command.move = Vector2.ZERO
	_run(0.05)
	assert(_pilot.get_state() == PilotState.AIR, "The pilot must let go of the wall")


func test_no_wall_run_when_the_pilot_runs_into_the_wall() -> void:
	_add_box(Vector3(20.0, 8.0, 1.0), Vector3(0.0, 4.0, -6.0))
	await _settle()
	_sprint(0.4)
	_press_jump()
	for i in 60:
		_run(TICK)
		assert(_pilot.get_state() != PilotState.WALL_RUN, "A frontal contact must not start a wall run")


func test_teleport_sets_place_and_view() -> void:
	_sprint()
	_pilot.teleport(Transform3D(Basis(Vector3.UP, 1.0), Vector3(5.0, 2.0, 5.0)))
	var input := _pilot.get_node(^"LocalInput") as LocalPilotInput
	assert(_pilot.global_position.is_equal_approx(Vector3(5.0, 2.0, 5.0)), "Wrong position")
	assert(_pilot.velocity.is_zero_approx(), "The pilot must be at rest")
	_assert_near(input.yaw, 1.0, 0.001, "View yaw")


func _add_box(size: Vector3, center: Vector3) -> StaticBody3D:
	var shape := BoxShape3D.new()
	shape.size = size
	var collision := CollisionShape3D.new()
	collision.shape = shape
	var body := StaticBody3D.new()
	body.add_child(collision)
	body.position = center
	add_child(body)
	return body


## A long wall on the right side of the pilot.
func _add_wall_and_settle() -> void:
	_add_box(Vector3(1.0, 12.0, 100.0), Vector3(1.2, 6.0, -40.0))
	await _settle()


## Waits until the physics server has the new bodies, then puts the pilot on the ground.
func _settle(place := Vector3.ZERO) -> void:
	await get_tree().physics_frame
	await get_tree().physics_frame
	_pilot.teleport(Transform3D(Basis.IDENTITY, place))
	_run(0.1)


func _run(seconds: float) -> void:
	for i in roundi(seconds / TICK):
		_pilot.simulate(TICK)
		_pilot.command.jump_pressed = false


func _run_until(condition: Callable) -> void:
	for i in 600:
		if condition.call():
			return
		_run(TICK)
	assert(false, "The condition did not occur in 10 seconds")


func _press_jump() -> void:
	_pilot.command.jump_pressed = true
	_run(TICK)


func _sprint(seconds := 1.0) -> void:
	_pilot.command.move = Vector2(0.0, 1.0)
	_pilot.command.sprint = true
	_run(seconds)


func _jump_onto_wall() -> void:
	_sprint(0.5)
	_press_jump()
	_run_until(func() -> bool: return _pilot.get_state() == PilotState.WALL_RUN)


## Jumps `count` times, each time at the highest point, and returns the maximum height.
func _jump_and_get_peak(count: int) -> float:
	for i in count:
		_press_jump()
		_run_until(func() -> bool: return _pilot.velocity.y <= 0.0)
	var peak := _pilot.global_position.y
	_run_until(func() -> bool: return _pilot.is_on_floor())
	return peak


func _speed() -> float:
	return _pilot.get_horizontal_velocity().length()


func _assert_near(value: float, expected: float, tolerance: float, label: String) -> void:
	assert(absf(value - expected) <= tolerance, "%s: %.3f, expected %.3f" % [label, value, expected])
