class_name PilotFallGuard
extends Node
## On the server: puts a pilot that fell out of the map back at its spawn place.
##
## The map sets the limit with a node in the group `fall_limit`. Without it, there is no limit.

const LIMIT_GROUP := &"fall_limit"

@export var spawner: PilotSpawner


func _ready() -> void:
	# Run after all pilots moved, but before the server sends their poses.
	process_physics_priority = 50


func _physics_process(_delta: float) -> void:
	if not multiplayer.is_server():
		return
	var limit := get_tree().get_first_node_in_group(LIMIT_GROUP) as Node3D
	if limit == null:
		return
	for pilot in spawner.get_pilots():
		if pilot.global_position.y < limit.global_position.y:
			spawner.return_to_spawn(pilot)
