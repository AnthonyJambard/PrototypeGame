class_name LocalPilotInput
extends Node
## Changes keyboard and mouse input into a [PilotCommand] for the pilot of this computer.

const GROUP := &"local_pilot_input"
const MAX_PITCH := deg_to_rad(89.0)

@export var pilot: Pilot
## Radians for each pixel of mouse movement.
@export var mouse_sensitivity := 0.002

## Set it to false while a menu is open. The pilot then gets no input, but the game continues.
var is_enabled := true
## Current view angles in radians. The camera reads them each frame, so the view has no tick delay.
var yaw := 0.0
var pitch := 0.0


func _ready() -> void:
	set_physics_process(pilot.is_local)
	set_process_unhandled_input(pilot.is_local)
	_read_pilot_view()
	pilot.teleported.connect(_read_pilot_view)
	if pilot.is_local:
		add_to_group(GROUP)
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _exit_tree() -> void:
	if pilot.is_local:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _unhandled_input(event: InputEvent) -> void:
	if not is_enabled:
		return
	if event.is_action_pressed(&"ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventMouseButton and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		turn_view((event as InputEventMouseMotion).screen_relative * mouse_sensitivity)


## This node has a lower physics priority number than the pilot, so it runs first.
func _physics_process(_delta: float) -> void:
	pilot.command = _create_command()


## Turns the view. Positive x is right and positive y is down, in radians.
func turn_view(angles: Vector2) -> void:
	yaw = wrapf(yaw - angles.x, -PI, PI)
	pitch = clampf(pitch - angles.y, -MAX_PITCH, MAX_PITCH)


func _create_command() -> PilotCommand:
	var command := PilotCommand.new()
	command.yaw = yaw
	command.pitch = pitch
	if not is_enabled:
		return command
	command.move = Input.get_vector(&"move_left", &"move_right", &"move_back", &"move_forward")
	command.jump_pressed = Input.is_action_just_pressed(&"jump")
	command.sprint = Input.is_action_pressed(&"sprint")
	command.crouch = Input.is_action_pressed(&"crouch")
	return command


func _read_pilot_view() -> void:
	yaw = pilot.global_rotation.y
	pitch = 0.0
