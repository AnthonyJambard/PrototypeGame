class_name LossyUdpProxy
extends Node
## Sits between a client and a server and adds delay, delay variation and packet loss.

var delay_ms := 0
var jitter_ms := 0
var loss := 0.0

var _client_side := PacketPeerUDP.new()
var _server_side := PacketPeerUDP.new()
var _random := RandomNumberGenerator.new()
var _queue: Array[Dictionary] = []


func start(listen_port: int, server_port: int) -> void:
	_random.seed = 1
	assert(_client_side.bind(listen_port, "127.0.0.1") == OK, "The proxy port must be free")
	assert(_server_side.connect_to_host("127.0.0.1", server_port) == OK, "The proxy must connect")


func _process(_delta: float) -> void:
	_read(_client_side, _server_side)
	_read(_server_side, _client_side)
	var now := Time.get_ticks_msec()
	var waiting: Array[Dictionary] = []
	for packet in _queue:
		if packet.time > now:
			waiting.append(packet)
		else:
			(packet.target as PacketPeerUDP).put_packet(packet.data)
	_queue = waiting


func _read(source: PacketPeerUDP, target: PacketPeerUDP) -> void:
	while source.get_available_packet_count() > 0:
		var data := source.get_packet()
		if source == _client_side:
			_client_side.set_dest_address(source.get_packet_ip(), source.get_packet_port())
		if _random.randf() >= loss:
			var time := Time.get_ticks_msec() + delay_ms + _random.randi_range(0, jitter_ms)
			_queue.append({"time": time, "target": target, "data": data})
