extends Node
## Checks that the view moves smoothly to the correct position after a server correction.

const PORT := 47774
## Some frames for each tick, so that the frames show the tick of the correction.
const FRAME_RATE := 500
const OFFSET := 0.2
const TRIES := 6

var _server: GameInstance
var _client: GameInstance


func before_each() -> void:
	Engine.max_fps = FRAME_RATE
	_server = GameInstance.create(self, "Server")
	_client = GameInstance.create(self, "Client")
	_server.main.host(PORT)
	_client.main.join("127.0.0.1", PORT)
	while _client.main.spawner.get_pilots().size() < 2:
		await get_tree().physics_frame


func after_each() -> void:
	Engine.max_fps = 0
	_client.stop()
	_server.stop()


func test_view_does_not_jump_at_a_correction() -> void:
	var pilot := _client.take_local_pilot()
	var server_pilot := _server.find_pilot(_client.get_peer_id())
	var camera := _client.get_camera_3d()
	var middle_frames := 0
	await _wait_ticks(64)
	for i in TRIES:
		var start := camera.global_position.x
		server_pilot.global_position.x += OFFSET
		var previous := 0.0
		# The view needs less than one second to get to the new position.
		var end_frame := Engine.get_physics_frames() + 100
		while Engine.get_physics_frames() < end_frame:
			await get_tree().process_frame
			var moved := camera.global_position.x - start
			assert(moved > previous - 0.005, "The view moved back from %.3f to %.3f" % [previous, moved])
			assert(moved < OFFSET + 0.005, "The view moved too far, to %.3f" % moved)
			if moved > OFFSET * 0.25 and moved < OFFSET * 0.75:
				middle_frames += 1
			previous = moved
		assert(absf(previous - OFFSET) < 0.01, "The view must get to the new position")
	assert(middle_frames > 0, "The view must not go to the new position immediately")
	var driver := PilotNetSync.of(pilot).driver as PredictedPilotDriver
	assert(driver.correction_count >= TRIES, "Each try must cause a correction")


func _wait_ticks(count: int) -> void:
	for i in count:
		await get_tree().physics_frame
