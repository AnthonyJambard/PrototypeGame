class_name Pilot
extends CharacterBody3D
## A pilot that moves from a [PilotCommand]. The origin is at the feet.
##
## Each tick the active [PilotState] sets the velocity, the body moves, and the state
## selects the next state. Input and camera are separate nodes.

signal state_changed(previous: StringName, current: StringName)
signal jumped(kind: JumpKind)
signal teleported
## The server corrected the predicted position. The offset is old position minus new position.
@warning_ignore("unused_signal") # PredictedPilotDriver emits it.
signal corrected(offset: Vector3)

enum JumpKind { GROUND, AIR, WALL }

const HEADROOM_MARGIN := 0.02
## An upward speed that is too low to see, but that removes the floor contact.
const FLOOR_RESET_SPEED := 0.001

@export var settings: PilotMovementSettings

## True if the player of this computer controls the pilot. Set it before the pilot enters the tree.
var is_local := true
## False if another node calls [method simulate]. Set it before the pilot is ready.
var simulates_itself := true

var command := PilotCommand.new()
var is_crouched := false
var air_jumps_left := 0
var slide_boost_cooldown_left := 0.0
## The wall of the current wall run, or null.
var wall_contact: PilotWallContact
## True if the pilot jumped in the current tick.
var jumped_this_tick := false

var _jump_buffer_left := 0.0
var _coyote_left := 0.0
var _coyote_wall_normal := Vector3.ZERO
var _states: Dictionary[StringName, PilotState] = {}
var _state: PilotState

@onready var wall_sensor: PilotWallSensor = $WallSensor
@onready var _collision: CollisionShape3D = $CollisionShape
@onready var _capsule: CapsuleShape3D = _collision.shape


func _ready() -> void:
	command.yaw = global_rotation.y
	for child in $States.get_children():
		var state := child as PilotState
		state.pilot = self
		_states[state.name] = state
	_set_body_height(settings.stand_height)
	_restore_air_state()
	set_physics_process(simulates_itself)


func _physics_process(delta: float) -> void:
	simulate(delta)


## Moves the pilot by one tick. Call it only in a physics frame, with the delta of the engine tick.
func simulate(delta: float) -> void:
	jumped_this_tick = false
	_jump_buffer_left = maxf(_jump_buffer_left - delta, 0.0)
	_coyote_left = maxf(_coyote_left - delta, 0.0)
	slide_boost_cooldown_left = maxf(slide_boost_cooldown_left - delta, 0.0)
	if command.jump_pressed:
		_jump_buffer_left = settings.jump_buffer_time
	global_rotation = Vector3(0.0, command.yaw, 0.0)
	_update_crouch()

	_state.update_velocity(delta)
	move_and_slide()
	_change_state(_state.next_state())


func get_state() -> StringName:
	return _state.name


func get_horizontal_velocity() -> Vector3:
	return Vector3(velocity.x, 0.0, velocity.z)


func set_horizontal_velocity(value: Vector3) -> void:
	velocity.x = value.x
	velocity.z = value.z


func get_body_height() -> float:
	return _capsule.height


func get_eye_height() -> float:
	return _capsule.height - settings.eye_offset


func is_jump_requested() -> bool:
	return _jump_buffer_left > 0.0


func jump_from_ground() -> void:
	velocity.y = settings.jump_speed
	_finish_jump(JumpKind.GROUND)


func jump_from_wall(normal: Vector3) -> void:
	velocity = (
			get_horizontal_velocity().slide(normal)
			+ normal * settings.wall_jump_push
			+ Vector3.UP * settings.wall_jump_speed
	)
	_finish_jump(JumpKind.WALL)


## Jumps in the air: a late ground or wall jump if possible, or else an air jump.
func try_jump_in_air() -> void:
	if _coyote_left > 0.0:
		if _coyote_wall_normal.is_zero_approx():
			jump_from_ground()
		else:
			jump_from_wall(_coyote_wall_normal)
	elif air_jumps_left > 0:
		air_jumps_left -= 1
		velocity.y = settings.air_jump_speed
		_redirect_air_jump()
		_finish_jump(JumpKind.AIR)


## Permits a full jump for a short time. The normal is zero when the pilot leaves the ground.
func start_coyote_time(wall_normal := Vector3.ZERO) -> void:
	_coyote_left = settings.coyote_time
	_coyote_wall_normal = wall_normal


func restore_air_jumps() -> void:
	air_jumps_left = settings.air_jumps


## Puts the pilot at a new place at rest, for example at a spawn point.
func teleport(target: Transform3D) -> void:
	global_position = target.origin
	command = PilotCommand.new()
	command.yaw = target.basis.get_euler().y
	global_rotation = Vector3(0.0, command.yaw, 0.0)
	velocity = Vector3.ZERO
	_restore_air_state()
	reset_physics_interpolation()
	teleported.emit()


## Copies all values that have an effect on the next ticks.
func capture() -> PilotSnapshot:
	var snapshot := PilotSnapshot.new()
	snapshot.position = global_position
	snapshot.velocity = velocity
	snapshot.state = _state.name
	snapshot.state_time = _state.time
	snapshot.is_on_floor = is_on_floor()
	snapshot.is_crouched = is_crouched
	snapshot.air_jumps_left = air_jumps_left
	snapshot.slide_boost_cooldown_left = slide_boost_cooldown_left
	snapshot.jump_buffer_left = _jump_buffer_left
	snapshot.coyote_left = _coyote_left
	snapshot.coyote_wall_normal = _coyote_wall_normal
	snapshot.wall_contact = wall_contact
	snapshot.last_wall = wall_sensor.last_wall
	snapshot.last_wall_height = wall_sensor.last_height
	return snapshot


## Goes back to a captured moment. Call it only in a physics frame.
func restore(snapshot: PilotSnapshot) -> void:
	_set_crouched(snapshot.is_crouched)
	global_position = snapshot.position
	_restore_floor_contact(snapshot.is_on_floor)
	global_position = snapshot.position
	velocity = snapshot.velocity
	_state = _states[snapshot.state]
	_state.time = snapshot.state_time
	air_jumps_left = snapshot.air_jumps_left
	slide_boost_cooldown_left = snapshot.slide_boost_cooldown_left
	_jump_buffer_left = snapshot.jump_buffer_left
	_coyote_left = snapshot.coyote_left
	_coyote_wall_normal = snapshot.coyote_wall_normal
	wall_contact = snapshot.wall_contact
	wall_sensor.last_wall = snapshot.last_wall
	wall_sensor.last_height = snapshot.last_wall_height


## Shows a pose from the server without a simulation.
func apply_pose(pose: PilotPose) -> void:
	global_position = pose.position
	command.yaw = pose.yaw
	command.pitch = pose.pitch
	global_rotation = Vector3(0.0, pose.yaw, 0.0)
	_set_crouched(pose.is_crouched)
	if _state.name != pose.state:
		var previous := _state.name
		_state = _states[pose.state]
		state_changed.emit(previous, pose.state)


func _restore_air_state() -> void:
	_change_state(PilotState.AIR)
	_jump_buffer_left = 0.0
	_coyote_left = 0.0
	slide_boost_cooldown_left = 0.0
	restore_air_jumps()
	wall_sensor.forget()


func _change_state(next: StringName) -> void:
	if _state != null and _state.name == next:
		return
	var previous := &"" if _state == null else _state.name
	if _state != null:
		_state.exit()
	_state = _states[next]
	_state.time = 0.0
	_state.enter()
	state_changed.emit(previous, next)


func _finish_jump(kind: JumpKind) -> void:
	_jump_buffer_left = 0.0
	_coyote_left = 0.0
	jumped_this_tick = true
	jumped.emit(kind)


## Turns the velocity toward the input direction. It does not add speed above walk speed.
func _redirect_air_jump() -> void:
	var wish := command.wish_direction()
	if wish.is_zero_approx():
		return
	var horizontal := get_horizontal_velocity()
	var target := wish * maxf(horizontal.length(), settings.walk_speed)
	set_horizontal_velocity(horizontal.move_toward(target, settings.air_jump_redirect))


func _update_crouch() -> void:
	if command.crouch == is_crouched:
		return
	if is_crouched and not _has_headroom():
		return
	_set_crouched(command.crouch)


func _set_crouched(value: bool) -> void:
	is_crouched = value
	_set_body_height(settings.crouch_height if is_crouched else settings.stand_height)


func _set_body_height(height: float) -> void:
	_capsule.height = height
	_collision.position.y = height * 0.5


## The engine keeps the floor flag of the last move, and only a move or a snap can change it.
func _restore_floor_contact(on_floor: bool) -> void:
	velocity = Vector3.UP * FLOOR_RESET_SPEED
	move_and_slide()
	if on_floor:
		apply_floor_snap()


func _has_headroom() -> bool:
	var shape := CapsuleShape3D.new()
	shape.radius = _capsule.radius - HEADROOM_MARGIN
	shape.height = settings.stand_height - HEADROOM_MARGIN * 2.0
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	# Raise the shape a little, so that a floor or a slope does not count.
	var center := settings.stand_height * 0.5 + HEADROOM_MARGIN * 2.0
	query.transform = Transform3D(Basis.IDENTITY, global_position + Vector3.UP * center)
	query.collision_mask = collision_mask
	query.exclude = [get_rid()]
	return get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()
