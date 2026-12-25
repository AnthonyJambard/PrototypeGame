extends Node
## Checks that the spawner puts the pilot at the spawn point of the map.


func test_pilot_starts_at_the_spawn_point() -> void:
	var spawn_point := Marker3D.new()
	spawn_point.add_to_group(PilotSpawner.SPAWN_GROUP)
	spawn_point.transform = Transform3D(Basis(Vector3.UP, 0.5), Vector3(3.0, 1.0, -2.0))
	add_child(spawn_point)
	var spawner := PilotSpawner.new()
	spawner.pilot_scene = load("res://scenes/player/pilot.tscn")
	add_child(spawner)

	var pilot := spawner.get_child(0) as Pilot
	assert(pilot.global_position.is_equal_approx(spawn_point.position), "Wrong position")
	assert(is_equal_approx(pilot.global_rotation.y, 0.5), "Wrong view direction")
