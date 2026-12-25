class_name PilotSpawner
extends MultiplayerSpawner
## Adds one pilot for each player. The server decides, and the engine makes the copies on the clients.
##
## The pilots go below the node of `spawn_path`, which must be at the world origin.

const SPAWN_GROUP := &"player_spawn"
const PILOTS_PER_ROW := 5
const PILOT_SPACING := 1.2

@export var pilot_scene: PackedScene

## The spawn place number of each player.
var _slots: Dictionary[int, int] = {}


func _ready() -> void:
	spawn_function = _create_pilot


## Call it only on the server.
func spawn_pilot(peer_id: int) -> Pilot:
	var spawn_point := _find_spawn_point()
	if spawn_point == null:
		push_error("The map has no node in the group '%s'" % SPAWN_GROUP)
		return null
	var slot := 0
	while _slots.values().has(slot):
		slot += 1
	_slots[peer_id] = slot
	return spawn({"peer_id": peer_id, "place": _get_place(spawn_point, slot)}) as Pilot


## Call it only on the server. The clients get the new position as a correction.
func return_to_spawn(pilot: Pilot) -> void:
	var slot := _slots[PilotNetSync.of(pilot).peer_id]
	pilot.teleport(_get_place(_find_spawn_point(), slot))


## Call it only on the server.
func remove_pilot(peer_id: int) -> void:
	_slots.erase(peer_id)
	var pilot := find_pilot(peer_id)
	if pilot != null:
		_remove(pilot)


func remove_all() -> void:
	_slots.clear()
	for pilot in get_pilots():
		_remove(pilot)


func find_pilot(peer_id: int) -> Pilot:
	return _parent().get_node_or_null(str(peer_id)) as Pilot


func get_pilots() -> Array[Pilot]:
	var pilots: Array[Pilot] = []
	pilots.assign(_parent().get_children())
	return pilots


## Runs on each computer.
func _create_pilot(data: Dictionary) -> Node:
	var peer_id: int = data.peer_id
	var pilot := pilot_scene.instantiate() as Pilot
	pilot.name = str(peer_id)
	pilot.transform = data.place
	pilot.is_local = peer_id == multiplayer.get_unique_id()
	PilotNetSync.of(pilot).peer_id = peer_id
	return pilot


## Takes the pilot out of the tree immediately, so that it cannot use a closed connection.
func _remove(pilot: Pilot) -> void:
	_parent().remove_child(pilot)
	pilot.queue_free()


func _parent() -> Node:
	return get_node(spawn_path)


func _find_spawn_point() -> Node3D:
	return get_tree().get_first_node_in_group(SPAWN_GROUP) as Node3D


func _get_place(spawn_point: Node3D, slot: int) -> Transform3D:
	return spawn_point.global_transform.translated_local(_slot_offset(slot))


## Puts the pilots in rows: center, right, left, and so on. The next rows are behind.
func _slot_offset(slot: int) -> Vector3:
	var column := slot % PILOTS_PER_ROW
	@warning_ignore("integer_division")
	var row := slot / PILOTS_PER_ROW
	var side := ceilf(column * 0.5) * (1.0 if column % 2 == 1 else -1.0)
	return Vector3(side, 0.0, row) * PILOT_SPACING
