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
## Connections above the player limit, so that the server can answer when it is full.
const SPARE_CONNECTIONS := 4
## A refused client closes the connection itself. After this time, the server closes it.
const REFUSED_CLIENT_TIME := 2.0
## All IPv4 addresses of this computer. The default of the engine also opens IPv6.
const BIND_ADDRESS := "0.0.0.0"

@export var max_players := 16

var _max_clients := 0
## The clients that the server accepted. A refused client is not a player.
var _accepted: Dictionary[int, bool] = {}

@onready var _connect_timer: Timer = $ConnectTimer


func _ready() -> void:
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connection_failed.connect(close.bind("The connection failed."))
	multiplayer.server_disconnected.connect(close.bind("The host closed the game."))
	_connect_timer.timeout.connect(close.bind("The host did not answer."))


## A dedicated server has no player of its own.
func host(port := DEFAULT_PORT, is_dedicated := false) -> Error:
	var peer := ENetMultiplayerPeer.new()
	peer.set_bind_ip(BIND_ADDRESS)
	_max_clients = max_players if is_dedicated else max_players - 1
	var error := peer.create_server(port, _max_clients + SPARE_CONNECTIONS)
	if error != OK:
		return error
	_accepted.clear()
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


@rpc("authority", "call_remote", "reliable")
func _receive_acceptance() -> void:
	_connect_timer.stop()
	opened.emit()


@rpc("authority", "call_remote", "reliable")
func _receive_refusal() -> void:
	close("The server is full.")


func _on_peer_connected(peer_id: int) -> void:
	if not multiplayer.is_server():
		return
	if _accepted.size() >= _max_clients:
		_receive_refusal.rpc_id(peer_id)
		get_tree().create_timer(REFUSED_CLIENT_TIME).timeout.connect(_disconnect_client.bind(peer_id))
		return
	_accepted[peer_id] = true
	_receive_acceptance.rpc_id(peer_id)
	player_joined.emit(peer_id)


func _on_peer_disconnected(peer_id: int) -> void:
	if multiplayer.is_server() and _accepted.erase(peer_id):
		player_left.emit(peer_id)


func _disconnect_client(peer_id: int) -> void:
	if multiplayer.get_peers().has(peer_id):
		(multiplayer as SceneMultiplayer).disconnect_peer(peer_id)
