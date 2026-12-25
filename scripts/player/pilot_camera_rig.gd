class_name PilotCameraRig
extends Node3D
## First-person view: follows the pilot smoothly, tilts in a wall run and widens at speed.

@export var pilot: Pilot
@export var input: LocalPilotInput
@export var camera: Camera3D

@export var base_fov := 75.0
@export var max_extra_fov := 10.0
## Speed at which the field of view is at its maximum.
@export var max_fov_speed := 14.0
@export var wall_run_tilt := deg_to_rad(9.0)
## Higher values make the view changes faster.
@export var eye_height_response := 14.0
@export var effect_response := 9.0
## How fast the view goes to the correct position after a server correction.
@export var correction_response := 12.0
## A larger correction moves the view immediately.
@export var max_smooth_correction := 2.0

var _eye_height := 0.0
var _correction := Vector3.ZERO


func _ready() -> void:
	# The rig sets its own global transform each frame, so the engine must not interpolate it.
	top_level = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	set_process(pilot.is_local)
	camera.current = pilot.is_local
	pilot.corrected.connect(_on_pilot_corrected)
	pilot.teleported.connect(_on_pilot_teleported)
	camera.fov = base_fov
	if not pilot.is_node_ready():
		await pilot.ready
	_eye_height = pilot.get_eye_height()


func _process(delta: float) -> void:
	_eye_height = lerpf(_eye_height, pilot.get_eye_height(), _weight(eye_height_response, delta))
	var feet := pilot.get_global_transform_interpolated().origin
	_correction = _correction.lerp(Vector3.ZERO, _weight(correction_response, delta))
	global_position = feet + Vector3.UP * _eye_height + _correction

	var effect_weight := _weight(effect_response, delta)
	var roll := lerpf(global_rotation.z, _target_roll(), effect_weight)
	global_rotation = Vector3(input.pitch, input.yaw, roll)
	camera.fov = lerpf(camera.fov, _target_fov(), effect_weight)


func _on_pilot_corrected(offset: Vector3) -> void:
	_correction += offset
	if _correction.length() > max_smooth_correction:
		_correction = Vector3.ZERO


func _on_pilot_teleported() -> void:
	_correction = Vector3.ZERO


## The view leans away from the wall.
func _target_roll() -> float:
	if pilot.wall_contact == null:
		return 0.0
	var view_right := Basis(Vector3.UP, input.yaw).x
	return -pilot.wall_contact.normal.dot(view_right) * wall_run_tilt


func _target_fov() -> float:
	var speed := pilot.get_horizontal_velocity().length()
	var sprint_speed := pilot.settings.sprint_speed
	return base_fov + max_extra_fov * smoothstep(sprint_speed, max_fov_speed, speed)


## Smoothing weight that gives the same result at all frame rates.
func _weight(response: float, delta: float) -> float:
	return 1.0 - exp(-response * delta)
