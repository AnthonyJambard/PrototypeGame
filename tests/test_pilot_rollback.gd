extends Node
## Checks that a pilot can go back to a snapshot and repeat the same movement.

const TICK := 1.0 / 128.0

var _pilot: Pilot


func before_each() -> void:
	_pilot = (load("res://scenes/player/pilot.tscn") as PackedScene).instantiate()
	add_child(_pilot)
	_pilot.set_physics_process(false)
	_pilot.get_node(^"LocalInput").set_physics_process(false)
	_add_box(Vector3(200.0, 1.0, 200.0), Vector3(0.0, -0.5, 0.0))
	_add_box(Vector3(1.0, 12.0, 100.0), Vector3(1.2, 6.0, -40.0))
	await get_tree().physics_frame
	await get_tree().physics_frame
	_pilot.teleport(Transform3D.IDENTITY)


## The course has a sprint, a jump, a wall run, a wall jump, an air jump, a landing and a slide.
func test_replay_from_each_moment_gives_the_same_result() -> void:
	var commands := _create_course()
	var snapshots: Array[PilotSnapshot] = []
	var states: Dictionary[StringName, bool] = {}
	for command in commands:
		_simulate(command)
		snapshots.append(_through_network(_pilot.capture()))
		states[_pilot.get_state()] = true
	assert(states.size() == PilotState.ALL.size(), "The course must use all states: %s" % states)
	for start in range(0, commands.size() - 1, 7):
		_pilot.restore(snapshots[start])
		var end := mini(start + 24, commands.size() - 1)
		for i in range(start + 1, end + 1):
			_simulate(commands[i])
			if not _pilot.capture().matches(snapshots[i]):
				assert(false, "Replay from tick %d is different at tick %d" % [start, i])
				return


func test_command_codec_limits_bad_values() -> void:
	var buffer := StreamPeerBuffer.new()
	buffer.put_8(127)
	buffer.put_8(127)
	buffer.put_float(NAN)
	buffer.put_float(INF)
	buffer.put_u8(255)
	buffer.seek(0)
	var command := PilotCodec.read_command(buffer)
	assert(command.move.length() <= 1.001, "The input must not be faster than 1")
	assert(command.yaw == 0.0 and command.pitch == 0.0, "Angles must be finite")


func test_pose_codec_keeps_the_values() -> void:
	var pose := PilotPose.new()
	pose.position = Vector3(1.5, -2.0, 30.25)
	pose.yaw = -3.0
	pose.pitch = -1.2
	pose.is_crouched = true
	pose.state = PilotState.WALL_RUN
	var buffer := StreamPeerBuffer.new()
	PilotCodec.write_pose(buffer, pose)
	buffer.seek(0)
	var result := PilotCodec.read_pose(buffer)
	assert(result.position == pose.position, "Position")
	assert(absf(result.yaw - pose.yaw) < 0.001 and absf(result.pitch - pose.pitch) < 0.001, "View")
	assert(result.is_crouched and result.state == PilotState.WALL_RUN, "State")


func _create_course() -> Array[PilotCommand]:
	var course: Array[PilotCommand] = []
	_add_ticks(course, 64)
	_add_ticks(course, 1, true)
	_add_ticks(course, 90)
	_add_ticks(course, 1, true)
	_add_ticks(course, 30)
	_add_ticks(course, 1, true)
	_add_ticks(course, 160)
	_add_ticks(course, 100, false, true)
	return course


func _add_ticks(course: Array[PilotCommand], count: int, jump := false, crouch := false) -> void:
	for i in count:
		var command := PilotCommand.new()
		command.move = Vector2(0.0, 1.0)
		command.sprint = true
		command.jump_pressed = jump
		command.crouch = crouch
		course.append(command)


func _simulate(command: PilotCommand) -> void:
	_pilot.command = command
	_pilot.simulate(TICK)


func _through_network(snapshot: PilotSnapshot) -> PilotSnapshot:
	var buffer := StreamPeerBuffer.new()
	PilotCodec.write_snapshot(buffer, snapshot)
	buffer.seek(0)
	return PilotCodec.read_snapshot(buffer)


func _add_box(size: Vector3, center: Vector3) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	var collision := CollisionShape3D.new()
	collision.shape = shape
	var body := StaticBody3D.new()
	body.add_child(collision)
	body.position = center
	add_child(body)
