class_name PilotCodec
extends RefCounted
## Changes pilot data to bytes for the network, and back.

const COMMAND_SIZE := 11
const MOVE_SCALE := 127.0
const ANGLE_STEPS := 65536.0

const JUMP_FLAG := 1
const SPRINT_FLAG := 2
const CROUCH_FLAG := 4

const ON_FLOOR_FLAG := 1
const CROUCHED_FLAG := 2
const WALL_FLAG := 4
const LAST_WALL_FLAG := 8


static func write_command(buffer: StreamPeerBuffer, command: PilotCommand) -> void:
	buffer.put_8(roundi(command.move.x * MOVE_SCALE))
	buffer.put_8(roundi(command.move.y * MOVE_SCALE))
	buffer.put_float(command.yaw)
	buffer.put_float(command.pitch)
	buffer.put_u8(
			(JUMP_FLAG if command.jump_pressed else 0)
			| (SPRINT_FLAG if command.sprint else 0)
			| (CROUCH_FLAG if command.crouch else 0)
	)


## The data can come from a changed game, so the result is always in the permitted range.
static func read_command(buffer: StreamPeerBuffer) -> PilotCommand:
	var command := PilotCommand.new()
	var move := Vector2(buffer.get_8(), buffer.get_8()) / MOVE_SCALE
	command.move = move.limit_length(1.0)
	command.yaw = _finite_or_zero(buffer.get_float())
	command.pitch = clampf(_finite_or_zero(buffer.get_float()), -PI / 2.0, PI / 2.0)
	var flags := buffer.get_u8()
	command.jump_pressed = flags & JUMP_FLAG
	command.sprint = flags & SPRINT_FLAG
	command.crouch = flags & CROUCH_FLAG
	return command


## Returns the command as the server will read it. The client must predict with this copy.
static func round_command(command: PilotCommand) -> PilotCommand:
	var buffer := StreamPeerBuffer.new()
	write_command(buffer, command)
	buffer.seek(0)
	return read_command(buffer)


static func write_snapshot(buffer: StreamPeerBuffer, snapshot: PilotSnapshot) -> void:
	buffer.put_u8(
			(ON_FLOOR_FLAG if snapshot.is_on_floor else 0)
			| (CROUCHED_FLAG if snapshot.is_crouched else 0)
			| (WALL_FLAG if snapshot.wall_contact != null else 0)
			| (LAST_WALL_FLAG if snapshot.last_wall != null else 0)
	)
	buffer.put_u8(PilotState.ALL.find(snapshot.state))
	buffer.put_u8(snapshot.air_jumps_left)
	_write_vector(buffer, snapshot.position)
	_write_vector(buffer, snapshot.velocity)
	buffer.put_float(snapshot.state_time)
	buffer.put_float(snapshot.slide_boost_cooldown_left)
	buffer.put_float(snapshot.jump_buffer_left)
	buffer.put_float(snapshot.coyote_left)
	_write_vector(buffer, snapshot.coyote_wall_normal)
	if snapshot.wall_contact != null:
		_write_wall(buffer, snapshot.wall_contact)
	if snapshot.last_wall != null:
		_write_wall(buffer, snapshot.last_wall)
		buffer.put_float(snapshot.last_wall_height)


static func read_snapshot(buffer: StreamPeerBuffer) -> PilotSnapshot:
	var snapshot := PilotSnapshot.new()
	var flags := buffer.get_u8()
	snapshot.is_on_floor = flags & ON_FLOOR_FLAG
	snapshot.is_crouched = flags & CROUCHED_FLAG
	snapshot.state = PilotState.ALL[buffer.get_u8()]
	snapshot.air_jumps_left = buffer.get_u8()
	snapshot.position = _read_vector(buffer)
	snapshot.velocity = _read_vector(buffer)
	snapshot.state_time = buffer.get_float()
	snapshot.slide_boost_cooldown_left = buffer.get_float()
	snapshot.jump_buffer_left = buffer.get_float()
	snapshot.coyote_left = buffer.get_float()
	snapshot.coyote_wall_normal = _read_vector(buffer)
	if flags & WALL_FLAG:
		snapshot.wall_contact = _read_wall(buffer)
	if flags & LAST_WALL_FLAG:
		snapshot.last_wall = _read_wall(buffer)
		snapshot.last_wall_height = buffer.get_float()
	return snapshot


static func write_pose(buffer: StreamPeerBuffer, pose: PilotPose) -> void:
	_write_vector(buffer, pose.position)
	_write_angle(buffer, pose.yaw)
	_write_angle(buffer, pose.pitch)
	buffer.put_u8(PilotState.ALL.find(pose.state) << 1 | int(pose.is_crouched))


static func read_pose(buffer: StreamPeerBuffer) -> PilotPose:
	var pose := PilotPose.new()
	pose.position = _read_vector(buffer)
	pose.yaw = _read_angle(buffer)
	pose.pitch = _read_angle(buffer)
	var packed := buffer.get_u8()
	pose.is_crouched = packed & 1
	pose.state = PilotState.ALL[packed >> 1]
	return pose


static func _write_vector(buffer: StreamPeerBuffer, value: Vector3) -> void:
	buffer.put_float(value.x)
	buffer.put_float(value.y)
	buffer.put_float(value.z)


static func _read_vector(buffer: StreamPeerBuffer) -> Vector3:
	return Vector3(buffer.get_float(), buffer.get_float(), buffer.get_float())


static func _write_angle(buffer: StreamPeerBuffer, value: float) -> void:
	buffer.put_u16(posmod(roundi(value / TAU * ANGLE_STEPS), int(ANGLE_STEPS)))


static func _read_angle(buffer: StreamPeerBuffer) -> float:
	return wrapf(buffer.get_u16() / ANGLE_STEPS * TAU, -PI, PI)


static func _write_wall(buffer: StreamPeerBuffer, wall: PilotWallContact) -> void:
	_write_vector(buffer, wall.normal)
	buffer.put_u32(wall.wall_id)


static func _read_wall(buffer: StreamPeerBuffer) -> PilotWallContact:
	var normal := _read_vector(buffer)
	return PilotWallContact.new(normal, buffer.get_u32())


static func _finite_or_zero(value: float) -> float:
	return value if is_finite(value) else 0.0
