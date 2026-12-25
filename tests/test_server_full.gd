extends Node
## Checks that a full server refuses a player with a clear message.

const PORT := 47775
const TICK_RATE := 128

var _server: GameInstance
var _first: GameInstance
var _second: GameInstance


func before_each() -> void:
	_server = GameInstance.create(self, "Server")
	_first = GameInstance.create(self, "First")
	_second = GameInstance.create(self, "Second")
	_server.main.session.max_players = 2
	_server.main.host(PORT)
	_first.main.join("127.0.0.1", PORT)
	await _wait_until(func() -> bool: return _count_pilots(_first) == 2)


func after_each() -> void:
	_first.stop()
	_second.stop()
	_server.stop()


func test_full_server_refuses_with_a_message() -> void:
	var start := Time.get_ticks_msec()
	_second.main.join("127.0.0.1", PORT)
	await _wait_until(func() -> bool: return _get_message(_second).contains("full"))
	assert(Time.get_ticks_msec() - start < 2000, "The answer must not need the connection timeout")
	assert(_second.main.menu.visible, "The menu must stay open")
	assert(_count_pilots(_second) == 0, "A refused player must not get the pilots")
	assert(_count_pilots(_server) == 2 and _count_pilots(_first) == 2, "The match must not change")


func test_a_free_place_can_be_used_again() -> void:
	_second.main.join("127.0.0.1", PORT)
	await _wait_until(func() -> bool: return _get_message(_second).contains("full"))
	# The engine reports an error if two clients leave in the same frame.
	await _wait_until(func() -> bool: return _server.main.multiplayer.get_peers().size() == 1)
	_first.main.leave()
	await _wait_until(func() -> bool: return _count_pilots(_server) == 1)
	_second.main.join("127.0.0.1", PORT)
	await _wait_until(func() -> bool: return _count_pilots(_second) == 2)


func test_server_closes_a_refused_connection() -> void:
	# This client does not close the connection itself, as a changed game can do.
	var peer := ENetMultiplayerPeer.new()
	assert(peer.create_client("127.0.0.1", PORT) == OK, "The client must start")
	await _wait_until(func() -> bool:
		peer.poll()
		return _server.main.multiplayer.get_peers().size() == 2)
	await _wait_until(func() -> bool:
		if peer.get_connection_status() == MultiplayerPeer.CONNECTION_DISCONNECTED:
			return true
		peer.poll()
		return false)
	assert(_server.main.multiplayer.get_peers().size() == 1, "The server must forget the client")
	assert(_count_pilots(_server) == 2, "The refused client must not be a player")


func _count_pilots(instance: GameInstance) -> int:
	return instance.main.spawner.get_pilots().size()


func _get_message(instance: GameInstance) -> String:
	return (instance.main.menu.get_node(^"%Message") as Label).text


func _wait_until(condition: Callable) -> void:
	for i in TICK_RATE * 5:
		if condition.call():
			return
		await get_tree().physics_frame
	assert(false, "The condition did not occur in 5 seconds")
