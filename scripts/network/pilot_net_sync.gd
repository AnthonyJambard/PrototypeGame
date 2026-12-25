class_name PilotNetSync
extends Node
## Connects one pilot to the network. It has the same path on all computers, so it owns the RPCs.
##
## The role of the pilot on this computer selects the driver:
## the host player has no driver, because the pilot simulates itself on the server.

signal commands_received(first_sequence: int, commands: Array[PilotCommand])
signal snapshot_received(sequence: int, snapshot: PilotSnapshot)

const COMMAND_CHANNEL := 1
const SNAPSHOT_CHANNEL := 2
const COMMANDS_HEADER_SIZE := 4
## Each packet repeats the last commands, so a lost packet usually has no effect.
const MAX_COMMANDS_PER_PACKET := 8

@export var pilot: Pilot

## The player who controls the pilot.
var peer_id := 1
var driver: PilotDriver


static func of(owner_pilot: Pilot) -> PilotNetSync:
	return owner_pilot.get_node(^"NetSync") as PilotNetSync


func _ready() -> void:
	driver = _create_driver()
	if driver == null:
		return
	pilot.simulates_itself = false
	driver.name = "Driver"
	driver.pilot = pilot
	driver.sync = self
	add_child(driver)


func send_commands(first_sequence: int, commands: Array[PilotCommand]) -> void:
	var buffer := StreamPeerBuffer.new()
	buffer.put_u32(first_sequence)
	for command in commands:
		PilotCodec.write_command(buffer, command)
	_receive_commands.rpc_id(MultiplayerPeer.TARGET_PEER_SERVER, buffer.data_array)


func send_snapshot(sequence: int, snapshot: PilotSnapshot) -> void:
	var buffer := StreamPeerBuffer.new()
	buffer.put_u32(sequence)
	PilotCodec.write_snapshot(buffer, snapshot)
	_receive_snapshot.rpc_id(peer_id, buffer.data_array)


@rpc("any_peer", "call_remote", "unreliable_ordered", COMMAND_CHANNEL)
func _receive_commands(data: PackedByteArray) -> void:
	if not multiplayer.is_server() or multiplayer.get_remote_sender_id() != peer_id:
		return
	var commands_size := data.size() - COMMANDS_HEADER_SIZE
	# The check below rejects a packet with a remainder.
	@warning_ignore("integer_division")
	var count := commands_size / PilotCodec.COMMAND_SIZE
	if commands_size % PilotCodec.COMMAND_SIZE != 0 or count < 1 or count > MAX_COMMANDS_PER_PACKET:
		return
	var buffer := StreamPeerBuffer.new()
	buffer.data_array = data
	var first_sequence := buffer.get_u32()
	var commands: Array[PilotCommand] = []
	for i in count:
		commands.append(PilotCodec.read_command(buffer))
	commands_received.emit(first_sequence, commands)


@rpc("authority", "call_remote", "unreliable_ordered", SNAPSHOT_CHANNEL)
func _receive_snapshot(data: PackedByteArray) -> void:
	var buffer := StreamPeerBuffer.new()
	buffer.data_array = data
	var sequence := buffer.get_u32()
	snapshot_received.emit(sequence, PilotCodec.read_snapshot(buffer))


func _create_driver() -> PilotDriver:
	if multiplayer.is_server():
		if pilot.is_local:
			return null
		return ServerPilotDriver.new()
	if pilot.is_local:
		return PredictedPilotDriver.new()
	return RemotePilotDriver.new()
