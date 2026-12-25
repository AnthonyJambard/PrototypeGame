class_name NetworkSession
extends Node
## Starts and stops the network connection. It knows nothing about pilots or maps.

signal opened
## The reason is empty if this player stopped the session.
signal closed(reason: String)
## Emitted only on the server.
signal player_joined(peer_id: int)
## Emitted only on the server.
signal player_left(peer_id: int)

const DEFAULT_PORT := 7777
const CONNECT_TIMEOUT := 8.0
## All IPv4 addresses of this computer. The default of the engine also opens IPv6.
const BIND_ADDRESS := "0.0.0.0"

@export var max_players := 16

@onready var _connect_timer: Timer = $ConnectTimer


func _ready() -> void:
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected_to_server)
	multiplayer.connection_failed.connect(close.bind("The connection failed."))
	multiplayer.server_disconnected.connect(close.bind("The host closed the game."))
	_connect_timer.timeout.connect(close.bind("The host did not answer."))


## A dedicated server has no player of its own.
func host(port := DEFAULT_PORT, is_dedicated := false) -> Error:
	var peer := ENetMultiplayerPeer.new()
	peer.set_bind_ip(BIND_ADDRESS)
	var error := peer.create_server(port, max_players if is_dedicated else max_players - 1)
	if error != OK:
		return error
	multiplayer.multiplayer_peer = peer
	opened.emit()
	return OK


## The result is OK when the attempt starts. Then wait for `opened` or `closed`.
func join(address: String, port := DEFAULT_PORT) -> Error:
	# The engine can select an IPv6 address for a host name, so find the IPv4 address here.
	var ip := IP.resolve_hostname(address, IP.TYPE_IPV4)
	if ip.is_empty():
		return ERR_CANT_RESOLVE
	var peer := ENetMultiplayerPeer.new()
	var error := peer.create_client(ip, port)
	if error != OK:
		return error
	multiplayer.multiplayer_peer = peer
	_connect_timer.start(CONNECT_TIMEOUT)
	return OK


func close(reason := "") -> void:
	_connect_timer.stop()
	multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	closed.emit(reason)


func _on_connected_to_server() -> void:
	_connect_timer.stop()
	opened.emit()


func _on_peer_connected(peer_id: int) -> void:
	if multiplayer.is_server():
		player_joined.emit(peer_id)


func _on_peer_disconnected(peer_id: int) -> void:
	if multiplayer.is_server():
		player_left.emit(peer_id)
