class_name PilotWallSensor
extends Node3D
## Finds walls near the pilot and remembers the last wall used. Its position is the ray origin.

const MAX_WALL_TILT := 0.1

@export var pilot: Pilot
@export_flags_3d_physics var wall_mask := 1
## Maximum distance from the sensor to the wall surface.
@export var reach := 0.75

## The last wall that the pilot used, or null.
var last_wall: PilotWallContact
## The height at which the pilot left the last wall.
var last_height := 0.0


## Looks to the two sides of `direction`, and diagonally forward.
func find_wall_beside(direction: Vector3) -> PilotWallContact:
	var right := direction.cross(Vector3.UP)
	for side: Vector3 in [right, -right]:
		for probe: Vector3 in [side, (side + direction).normalized()]:
			var contact := find_wall(probe)
			if contact != null:
				return contact
	return null


func find_wall(direction: Vector3) -> PilotWallContact:
	# A diagonal ray needs more length to get to a wall at the maximum distance.
	var hit := _cast(global_position, direction * reach * 1.5)
	if hit.is_empty():
		return null
	var normal: Vector3 = hit.normal
	var hit_position: Vector3 = hit.position
	if absf(normal.y) > MAX_WALL_TILT or (global_position - hit_position).dot(normal) > reach:
		return null
	normal.y = 0.0
	return PilotWallContact.new(normal.normalized(), _wall_id(hit.collider))


func has_ground_clearance(clearance: float) -> bool:
	return _cast(pilot.global_position + Vector3.UP * 0.1, Vector3.DOWN * (clearance + 0.1)).is_empty()


func remember(contact: PilotWallContact) -> void:
	last_wall = contact
	last_height = pilot.global_position.y


func forget() -> void:
	last_wall = null


## True if the pilot used this wall last and is not yet low enough to use it again.
func is_used(contact: PilotWallContact) -> bool:
	return (
			contact.is_same_wall(last_wall)
			and pilot.global_position.y > last_height - pilot.settings.wall_run_reuse_drop
	)


## The path from the pilot is the same on all computers. An instance id is not.
func _wall_id(collider: Node) -> int:
	return String(pilot.get_path_to(collider)).hash()


func _cast(from: Vector3, motion: Vector3) -> Dictionary:
	var query := PhysicsRayQueryParameters3D.create(from, from + motion, wall_mask, [pilot.get_rid()])
	return get_world_3d().direct_space_state.intersect_ray(query)
