class_name PilotWallContact
extends RefCounted
## A wall near the pilot that is good for a wall run.

var normal: Vector3
var collider_id: int


func _init(wall_normal: Vector3, wall_collider_id: int) -> void:
	normal = wall_normal
	collider_id = wall_collider_id


func is_same_wall(other: PilotWallContact) -> bool:
	return other != null and collider_id == other.collider_id and normal.dot(other.normal) > 0.9
