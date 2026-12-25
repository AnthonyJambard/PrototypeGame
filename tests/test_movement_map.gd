extends Node
## Checks the movement test map: the spawn contract and the sizes of each zone.

const MAP_PATH := "res://scenes/maps/movement_test.tscn"
const WORLD_LAYER := 1
const MAX_RAMP_DEGREES := 30.0
const TOLERANCE := 0.02

var _map: Node3D


func before_each() -> void:
	_map = (load(MAP_PATH) as PackedScene).instantiate()
	add_child(_map)
	await get_tree().physics_frame
	await get_tree().physics_frame


func test_there_is_one_spawn_on_the_floor() -> void:
	var spawns := get_tree().get_nodes_in_group(&"player_spawn")
	assert(spawns.size() == 1, "The map must have one player spawn")
	var spawn := spawns[0] as Marker3D
	assert(spawn != null and spawn.name == &"PlayerSpawn", "The spawn must be the PlayerSpawn marker")
	assert(absf(_surface_height(spawn.global_position)) < TOLERANCE, "The spawn must be on the floor")


func test_run_lane_is_clear_for_80_metres() -> void:
	var from := (_map.get_node(^"PlayerSpawn") as Marker3D).global_position + Vector3.UP
	assert(_ray(from, from + Vector3.FORWARD * 80.0).is_empty(), "The run lane must be clear")


func test_all_pieces_are_on_the_world_layer() -> void:
	var bodies := _map.find_children("*", "StaticBody3D", true, false)
	assert(bodies.size() > 0, "The map must have geometry")
	for body: StaticBody3D in bodies:
		assert(body.collision_layer == WORLD_LAYER, "%s must be on layer 1 only" % body.name)


func test_collision_agrees_with_the_visible_mesh() -> void:
	for piece: GreyboxPiece in _map.find_children("*", "GreyboxPiece", true, false):
		var mesh := piece.get_node(^"Mesh") as MeshInstance3D
		var collision := piece.get_node(^"Collision") as CollisionShape3D
		var visible := mesh.transform * mesh.get_aabb()
		var solid := collision.transform * collision.shape.get_debug_mesh().get_aabb()
		assert(visible.position.distance_to(solid.position) < TOLERANCE, "%s: wrong position" % piece.name)
		assert(visible.size.distance_to(piece.size) < TOLERANCE, "%s: wrong mesh size" % piece.name)
		assert(solid.size.distance_to(piece.size) < TOLERANCE, "%s: wrong collision size" % piece.name)


func test_ramps_go_up_to_their_platform() -> void:
	for ramp: GreyboxRamp in _map.find_children("*", "GreyboxRamp", true, false):
		var angle := rad_to_deg(atan2(ramp.size.y, ramp.size.z))
		assert(angle <= MAX_RAMP_DEGREES, "%s is too steep" % ramp.name)
		var middle := _surface_height(ramp.global_position)
		assert(absf(middle - ramp.size.y * 0.5) < TOLERANCE, "%s must slope" % ramp.name)
		var beyond := ramp.to_global(Vector3.FORWARD * (ramp.size.z * 0.5 + 0.1))
		assert(absf(_surface_height(beyond) - ramp.size.y) < TOLERANCE, "%s must meet a platform" % ramp.name)


func test_low_bars_need_a_slide() -> void:
	for index in range(1, 4):
		var bar := _map.get_node("SlideZone/LowBar%d" % index) as GreyboxBlock
		var hit := _ray(bar.global_position * Vector3(1, 0, 1) + Vector3.UP * 0.01, bar.global_position + Vector3.UP)
		assert(not hit.is_empty(), "LowBar%d must be above the lane" % index)
		assert(absf(hit.position.y - 1.2) < TOLERANCE, "LowBar%d must leave 1.2 m" % index)


func test_jump_blocks_have_the_height_on_their_label() -> void:
	for height in range(1, 6):
		var block := _map.get_node("JumpZone/Block%d" % height) as Node3D
		assert(absf(_surface_height(block.global_position) - height) < TOLERANCE, "Block%d has a wrong height" % height)


func test_gaps_have_the_width_on_their_label() -> void:
	var index := 1
	for width: int in [4, 6, 8, 10]:
		var near := _map.get_node("GapZone/Platform%d" % index) as GreyboxBlock
		var far := _map.get_node("GapZone/Platform%d" % (index + 1)) as GreyboxBlock
		var distance := near.position.z - far.position.z - (near.size.z + far.size.z) * 0.5
		assert(absf(distance - width) < TOLERANCE, "Gap %d m has a wrong width" % width)
		index += 1


func test_wall_run_gaps_have_a_wall_along_the_full_way() -> void:
	var zone := _map.get_node(^"WallRunZone") as Node3D
	# Local Z ranges of the two gaps between the platforms.
	for gap: Vector2 in [Vector2(-18.5, -29.5), Vector2(-36.5, -55.5)]:
		var z := gap.x
		while z >= gap.y:
			var center := zone.to_global(Vector3(0.0, 4.0, z))
			assert(_surface_height(center) < TOLERANCE, "There must be a gap at %.1f" % z)
			var left := _ray(center, center + Vector3.LEFT * 3.0)
			var right := _ray(center, center + Vector3.RIGHT * 3.0)
			assert(not (left.is_empty() and right.is_empty()), "There must be a wall at %.1f" % z)
			z -= 1.0


## Height of the first surface below a point, from above all the platforms.
func _surface_height(point: Vector3) -> float:
	var hit := _ray(Vector3(point.x, 11.0, point.z), Vector3(point.x, -5.0, point.z))
	return hit.position.y if hit else -INF


func _ray(from: Vector3, to: Vector3) -> Dictionary:
	var query := PhysicsRayQueryParameters3D.create(from, to, WORLD_LAYER)
	return _map.get_world_3d().direct_space_state.intersect_ray(query)
