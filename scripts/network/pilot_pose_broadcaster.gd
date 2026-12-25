class_name PilotPoseBroadcaster
extends Node
## Sends the poses of all pilots from the server to all clients, one packet for each tick.

const POSE_CHANNEL := 3

@export var spawner: PilotSpawner

var _tick := 0


func _ready() -> void:
	# Run after all pilots moved.
	process_physics_priority = 100


func _physics_process(_delta: float) -> void:
	if not multiplayer.is_server() or multiplayer.get_peers().is_empty():
		return
	_tick += 1
	_receive_poses.rpc(_write_poses())


func _write_poses() -> PackedByteArray:
	var pilots := spawner.get_pilots()
	var buffer := StreamPeerBuffer.new()
	buffer.put_u32(_tick)
	buffer.put_u8(pilots.size())
	for pilot in pilots:
		buffer.put_u32(PilotNetSync.of(pilot).peer_id)
		PilotCodec.write_pose(buffer, PilotPose.from_pilot(pilot))
	return buffer.data_array


@rpc("authority", "call_remote", "unreliable_ordered", POSE_CHANNEL)
func _receive_poses(data: PackedByteArray) -> void:
	var buffer := StreamPeerBuffer.new()
	buffer.data_array = data
	var tick := buffer.get_u32()
	for i in buffer.get_u8():
		var peer_id := buffer.get_u32()
		var pose := PilotCodec.read_pose(buffer)
		# The poses can arrive before the pilot, because they use different channels.
		var pilot := spawner.find_pilot(peer_id)
		if pilot != null and not pilot.is_local:
			(PilotNetSync.of(pilot).driver as RemotePilotDriver).add_pose(tick, pose)
