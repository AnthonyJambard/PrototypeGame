class_name PilotWallContact
extends RefCounted
## A wall near the pilot that is good for a wall run.

var normal: Vector3
## Identifies the wall. The value is the same on all computers.
var wall_id: int


func _init(wall_normal: Vector3, id: int) -> void:
	normal = wall_normal
	wall_id = id


func is_same_wall(other: PilotWallContact) -> bool:
	return other != null and wall_id == other.wall_id and normal.dot(other.normal) > 0.9
