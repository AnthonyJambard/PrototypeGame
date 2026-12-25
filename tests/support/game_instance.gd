class_name GameInstance
extends SubViewport
## One full game with its own physics world and network, so one test can have a server and clients.

var main: Main


static func create(parent: Node, instance_name: String) -> GameInstance:
	var instance := GameInstance.new()
	instance.name = instance_name
	instance.own_world_3d = true
	parent.add_child(instance)
	parent.get_tree().set_multiplayer(SceneMultiplayer.new(), instance.get_path())
	instance.main = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	instance.add_child(instance.main)
	return instance


func stop() -> void:
	main.leave()


func get_peer_id() -> int:
	return main.multiplayer.get_unique_id()


func find_pilot(peer_id: int) -> Pilot:
	return main.spawner.find_pilot(peer_id)


## Returns the pilot of this player and stops its keyboard input, so that the test can control it.
func take_local_pilot() -> Pilot:
	var pilot := find_pilot(get_peer_id())
	pilot.get_node(^"LocalInput").set_physics_process(false)
	return pilot
