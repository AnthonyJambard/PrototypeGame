extends Node
## Runs a server and clients in one process and checks that they agree.

const PORT := 47771
const PROXY_PORT := 47772
const TICK_RATE := 128

var _server: GameInstance
var _client: GameInstance


func before_each() -> void:
	_server = GameInstance.create(self, "Server")
	_client = GameInstance.create(self, "Client")


func after_each() -> void:
	_client.stop()
	_server.stop()
	# Let the operating system and the spawners finish before the next test uses the port.
	await _wait_ticks(4)


func test_server_runs_128_ticks_per_second() -> void:
	assert(Engine.physics_ticks_per_second == TICK_RATE, "The tick rate must be 128")
	# The engine first catches up with the time of the scene start.
	await get_tree().create_timer(0.3).timeout
	var start_frame := Engine.get_physics_frames()
	var start_time := Time.get_ticks_usec()
	var seconds := 0.0
	while seconds < 1.0:
		await get_tree().process_frame
		seconds = (Time.get_ticks_usec() - start_time) / 1e6
	var rate := (Engine.get_physics_frames() - start_frame) / seconds
	assert(absf(rate - TICK_RATE) < 4.0, "Measured tick rate: %.1f" % rate)


func test_each_player_has_a_pilot_on_each_computer() -> void:
	await _connect()
	var client_id := _client.get_peer_id()
	for instance: GameInstance in [_server, _client]:
		assert(instance.main.spawner.get_pilots().size() == 2, "%s must have 2 pilots" % instance.name)
		assert(instance.find_pilot(instance.get_peer_id()).is_local, "The own pilot must be local")
		assert(not instance.main.menu.visible, "The menu must be hidden")
	assert(not _server.find_pilot(client_id).is_local, "The client controls its pilot")
	var camera := _client.get_camera_3d()
	assert(_client.find_pilot(client_id).is_ancestor_of(camera), "The client must see from its pilot")
	var distance := _server.find_pilot(1).position.distance_to(_server.find_pilot(client_id).position)
	assert(distance > 1.0, "The pilots must not start in the same place")


func test_dedicated_server_has_no_pilot_of_its_own() -> void:
	_server.main.serve(PORT)
	Engine.max_fps = 0
	_client.main.join("127.0.0.1", PORT)
	await _wait_until(func() -> bool: return _client.find_pilot(_client.get_peer_id()) != null)
	assert(_server.main.spawner.get_pilots().size() == 1, "Only the client has a pilot")


func test_prediction_agrees_with_the_server() -> void:
	await _connect()
	var pilot := _client.take_local_pilot()
	await _run_course(pilot)
	await _stop_and_wait(pilot)
	assert(_driver(pilot).correction_count == 0, "%d corrections" % _driver(pilot).correction_count)
	assert(pilot.position.z < 35.0, "The pilot must move")
	_assert_same_place(pilot)


func test_client_sees_the_host_move() -> void:
	await _connect()
	var host_pilot := _server.take_local_pilot()
	await _run_course(host_pilot)
	await _stop_and_wait(host_pilot)
	var shown := _client.find_pilot(1)
	assert(host_pilot.position.z < 35.0, "The host must move")
	assert(shown.position.distance_to(host_pilot.position) < 0.02, "The client must see the host")


func test_server_does_not_accept_a_false_position() -> void:
	await _connect()
	var pilot := _client.take_local_pilot()
	await _stop_and_wait(pilot)
	var place := pilot.position
	pilot.position += Vector3(0.0, 0.0, -20.0)
	await _wait_ticks(40)
	assert(pilot.position.distance_to(place) < 0.05, "The server must put the pilot back")
	assert(_driver(pilot).correction_count > 0, "The client must correct the pilot")


func test_wall_run_continues_after_a_correction() -> void:
	await _connect()
	var pilot := _client.take_local_pilot()
	await _hold(pilot, _command(Vector2(0.0, 1.0), true), 8)
	# Only the server puts the pilot beside the wall, so the client must follow it.
	var server_pilot := _server.find_pilot(_client.get_peer_id())
	var beside_wall := server_pilot.capture()
	beside_wall.position = Vector3(22.9, 4.0, 18.0)
	beside_wall.velocity = Vector3(0.0, 0.0, -9.0)
	beside_wall.state = PilotState.AIR
	beside_wall.is_on_floor = false
	server_pilot.restore(beside_wall)
	await _wait_ticks(40)
	assert(server_pilot.get_state() == PilotState.WALL_RUN, "The server pilot must run on the wall")
	assert(pilot.get_state() == PilotState.WALL_RUN, "The client pilot must run on the wall")
	assert(pilot.wall_contact.is_same_wall(server_pilot.wall_contact), "The wall must be the same")
	var corrections := _driver(pilot).correction_count
	await _stop_and_wait(pilot)
	assert(_driver(pilot).correction_count == corrections, "One correction must be sufficient")
	_assert_same_place(pilot)


func test_bad_connection_keeps_the_game_correct() -> void:
	var proxy := LossyUdpProxy.new()
	proxy.delay_ms = 40
	proxy.jitter_ms = 10
	proxy.loss = 0.05
	add_child(proxy)
	proxy.start(PROXY_PORT, PORT)
	await _connect(PROXY_PORT)
	var pilot := _client.take_local_pilot()
	var start := pilot.position
	await _wait_ticks(8)
	pilot.command = _command(Vector2(0.0, 1.0))
	await _wait_ticks(4)
	assert(pilot.position.distance_to(start) > 0.01, "The own pilot must react without delay")
	await _run_course(pilot)
	await _stop_and_wait(pilot)
	_assert_same_place(pilot)
	assert(_driver(pilot).correction_count < 10, "%d corrections" % _driver(pilot).correction_count)


func test_client_leaves_and_can_join_again() -> void:
	await _connect()
	_client.main.leave()
	assert(_client.main.menu.visible, "The menu must come back")
	await _wait_until(func() -> bool: return _server.main.spawner.get_pilots().size() == 1)
	assert(_client.main.spawner.get_pilots().is_empty(), "The client must have no pilots")
	_client.main.join("127.0.0.1", PORT)
	await _wait_until(func() -> bool: return _client.main.spawner.get_pilots().size() == 2)


func test_client_goes_to_the_menu_when_the_host_leaves() -> void:
	await _connect()
	_server.main.leave()
	await _wait_until(func() -> bool: return _client.main.menu.visible)
	await _wait_ticks(2)
	assert(_client.main.spawner.get_pilots().is_empty(), "The client must have no pilots")


func _connect(join_port := PORT) -> void:
	_server.main.host(PORT)
	_client.main.join("127.0.0.1", join_port)
	await _wait_until(func() -> bool: return _client.main.spawner.get_pilots().size() == 2)
	await _wait_ticks(16)


## Sprint, jump, double jump, turn and slide.
func _run_course(pilot: Pilot) -> void:
	var forward := Vector2(0.0, 1.0)
	await _hold(pilot, _command(forward, true), 60)
	await _hold(pilot, _command(forward, true, false, true), 1)
	await _hold(pilot, _command(forward, true), 40)
	await _hold(pilot, _command(forward, true, false, true), 1)
	await _hold(pilot, _command(forward, true, false, false, 0.3), 100)
	await _hold(pilot, _command(forward, true, true, false, 0.3), 60)


func _hold(pilot: Pilot, command: PilotCommand, ticks: int) -> void:
	pilot.command = command
	await _wait_ticks(ticks)


func _stop_and_wait(pilot: Pilot) -> void:
	pilot.command = _command(Vector2.ZERO, false, false, false, pilot.command.yaw)
	await _wait_ticks(150)


func _command(move: Vector2, sprint := false, crouch := false, jump := false, yaw := 0.0) -> PilotCommand:
	var command := PilotCommand.new()
	command.move = move
	command.sprint = sprint
	command.crouch = crouch
	command.jump_pressed = jump
	command.yaw = yaw
	return command


func _driver(pilot: Pilot) -> PredictedPilotDriver:
	return PilotNetSync.of(pilot).driver as PredictedPilotDriver


func _assert_same_place(pilot: Pilot) -> void:
	var server_pilot := _server.find_pilot(_client.get_peer_id())
	var distance := pilot.position.distance_to(server_pilot.position)
	assert(distance < 0.02, "Client and server differ by %.3f m" % distance)


func _wait_ticks(count: int) -> void:
	for i in count:
		await get_tree().physics_frame


func _wait_until(condition: Callable) -> void:
	for i in TICK_RATE * 5:
		if condition.call():
			return
		await get_tree().physics_frame
	assert(false, "The condition did not occur in 5 seconds")
