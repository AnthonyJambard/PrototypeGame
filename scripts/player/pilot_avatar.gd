class_name PilotAvatar
extends Node3D
## Placeholder body that the other players see. It is hidden for the player who controls the pilot.

@export var pilot: Pilot
@export var body: MeshInstance3D
@export var visor: Node3D

## Higher values make the change between stand and crouch faster.
@export var height_response := 14.0

var _height := 0.0


func _ready() -> void:
	visible = not pilot.is_local
	set_process(visible)


func _process(delta: float) -> void:
	var weight := 1.0 - exp(-height_response * delta)
	_height = lerpf(_height, pilot.get_body_height(), weight)
	(body.mesh as CapsuleMesh).height = _height
	body.position.y = _height * 0.5
	visor.position.y = _height - pilot.settings.eye_offset
	visor.rotation.x = pilot.command.pitch
