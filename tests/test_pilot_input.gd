extends Node
## Checks that player actions reach the pilot and that the camera follows the view.

var _pilot: Pilot
var _input: LocalPilotInput


func before_each() -> void:
	_pilot = (load("res://scenes/player/pilot.tscn") as PackedScene).instantiate()
	add_child(_pilot)
	_input = _pilot.get_node(^"LocalInput")
	await get_tree().physics_frame


func after_each() -> void:
	for action: StringName in [&"move_forward", &"jump", &"sprint", &"crouch"]:
		Input.action_release(action)


func test_actions_make_a_command() -> void:
	for action: StringName in [&"move_forward", &"sprint", &"crouch"]:
		Input.action_press(action)
	await _wait_ticks(2)
	assert(_pilot.command.move.is_equal_approx(Vector2(0.0, 1.0)), "Forward must be +Y")
	assert(_pilot.command.sprint and _pilot.command.crouch, "Sprint and crouch must be active")


func test_disabled_input_gives_an_idle_command() -> void:
	Input.action_press(&"move_forward")
	_input.is_enabled = false
	await _wait_ticks(2)
	assert(_pilot.command.move == Vector2.ZERO, "An open menu must stop the pilot")


func test_jump_action_jumps_one_time() -> void:
	var jumps: Array[Pilot.JumpKind] = []
	_pilot.jumped.connect(func(kind: Pilot.JumpKind) -> void: jumps.append(kind))
	Input.action_press(&"jump")
	await _wait_ticks(10)
	assert(jumps.size() == 1, "One press must cause one jump, not %d" % jumps.size())


func test_view_turns_and_pitch_has_a_limit() -> void:
	_input.turn_view(Vector2(0.5, 10.0))
	await _wait_ticks(2)
	await get_tree().process_frame
	var camera := get_viewport().get_camera_3d()
	assert(_pilot.is_ancestor_of(camera), "The pilot camera must be active")
	var forward := -camera.global_basis.z
	assert(forward.x > 0.0, "Mouse right must turn the view right")
	assert(forward.y < -0.99, "Mouse down must turn the view down")
	assert(_input.pitch > -PI / 2.0, "The view must not turn over")


func _wait_ticks(count: int) -> void:
	for i in count:
		await get_tree().physics_frame
