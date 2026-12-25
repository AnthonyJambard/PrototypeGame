class_name PilotSpawner
extends Node3D
## Adds a pilot at the first spawn point of the map. Put it after the map in the scene tree.

const SPAWN_GROUP := &"player_spawn"

@export var pilot_scene: PackedScene


func _ready() -> void:
	spawn()


func spawn() -> Pilot:
	var spawn_point := get_tree().get_first_node_in_group(SPAWN_GROUP) as Node3D
	if spawn_point == null:
		push_error("The map has no node in the group '%s'" % SPAWN_GROUP)
		return null
	var pilot := pilot_scene.instantiate() as Pilot
	add_child(pilot)
	pilot.teleport(spawn_point.global_transform)
	return pilot
