extends Node
## Checks that a pilot that falls out of the map comes back, on the server and on the client.

const PORT := 47776
const TICK_RATE := 128
const OUTSIDE := Vector3(100.0, -19.0, 0.0)

var _server: GameInstance
var _client: GameInstance


func before_each() -> void:
	_server = GameInstance.create(self, "Server")
	_client = GameInstance.create(self, "Client")
	_server.main.host(PORT)
	_client.main.join("127.0.0.1", PORT)
	await _wait_until(func() -> bool: return _client.main.spawner.get_pilots().size() == 2)


func after_each() -> void:
	_client.stop()
	_server.stop()


func test_client_pilot_comes_back_to_its_place() -> void:
	var pilot := _client.take_local_pilot()
	var server_pilot := _server.find_pilot(_client.get_peer_id())
	await _wait_ticks(32)
	var place := server_pilot.position
	server_pilot.position = OUTSIDE
	await _wait_until(func() -> bool: return pilot.position.y < -10.0)
	await _wait_until(func() -> bool: return server_pilot.position.distance_to(place) < 0.1)
	await _wait_until(func() -> bool: return pilot.position.distance_to(place) < 0.1)
	await _wait_ticks(32)
	assert(pilot.position.distance_to(server_pilot.position) < 0.02, "Both must agree")
	assert(pilot.get_state() == PilotState.GROUND, "The pilot must stand on the ground")


func test_host_pilot_comes_back_to_its_place() -> void:
	var pilot := _server.take_local_pilot()
	await _wait_ticks(32)
	var place := pilot.position
	pilot.position = OUTSIDE
	await _wait_ticks(4)
	assert(pilot.position.y < -10.0, "Above the limit, the pilot must fall")
	await _wait_until(func() -> bool: return pilot.position.distance_to(place) < 0.1)


func _wait_ticks(count: int) -> void:
	for i in count:
		await get_tree().physics_frame


func _wait_until(condition: Callable) -> void:
	for i in TICK_RATE * 5:
		if condition.call():
			return
		await get_tree().physics_frame
	assert(false, "The condition did not occur in 5 seconds")
