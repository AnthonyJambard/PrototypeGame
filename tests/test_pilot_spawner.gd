extends Node
## Checks where the spawner puts the pilots.

var _spawner: PilotSpawner
var _spawn_point: Marker3D


func before_each() -> void:
	_spawn_point = Marker3D.new()
	_spawn_point.add_to_group(PilotSpawner.SPAWN_GROUP)
	_spawn_point.transform = Transform3D(Basis(Vector3.UP, 0.5), Vector3(3.0, 1.0, -2.0))
	add_child(_spawn_point)
	var pilots := Node3D.new()
	add_child(pilots)
	_spawner = PilotSpawner.new()
	_spawner.pilot_scene = load("res://scenes/player/network_pilot.tscn")
	add_child(_spawner)
	_spawner.spawn_path = _spawner.get_path_to(pilots)


func test_first_pilot_starts_at_the_spawn_point() -> void:
	var pilot := _spawner.spawn_pilot(1)
	assert(pilot.global_position.is_equal_approx(_spawn_point.position), "Wrong position")
	assert(is_equal_approx(pilot.global_rotation.y, 0.5), "Wrong view direction")
	assert(is_equal_approx((pilot.get_node(^"LocalInput") as LocalPilotInput).yaw, 0.5), "Wrong view")


func test_pilots_have_different_places_and_use_free_places_again() -> void:
	for peer_id in range(1, 17):
		_spawner.spawn_pilot(peer_id)
	var pilots := _spawner.get_pilots()
	for a in pilots.size():
		for b in a:
			var distance := pilots[a].position.distance_to(pilots[b].position)
			assert(distance > 1.0, "Pilots %d and %d are too near" % [a, b])
	var place := _spawner.find_pilot(3).position
	_spawner.remove_pilot(3)
	assert(_spawner.spawn_pilot(20).position.is_equal_approx(place), "The free place must be used")
