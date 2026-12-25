class_name Pilot
extends CharacterBody3D
## A pilot that moves from a [PilotCommand]. The origin is at the feet.
##
## Each tick the active [PilotState] sets the velocity, the body moves, and the state
## selects the next state. Input and camera are separate nodes.

signal state_changed(previous: StringName, current: StringName)
signal jumped(kind: JumpKind)
signal teleported

enum JumpKind { GROUND, AIR, WALL }

const HEADROOM_MARGIN := 0.02

@export var settings: PilotMovementSettings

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


func _physics_process(delta: float) -> void:
	simulate(delta)


## Moves the pilot by one tick. Call it only in a physics frame.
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
	is_crouched = command.crouch
	_set_body_height(settings.crouch_height if is_crouched else settings.stand_height)


func _set_body_height(height: float) -> void:
	_capsule.height = height
	_collision.position.y = height * 0.5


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
