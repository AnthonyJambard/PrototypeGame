class_name PilotPose
extends RefCounted
## The visible part of a pilot: the data that the other players need.

var position := Vector3.ZERO
var yaw := 0.0
var pitch := 0.0
var is_crouched := false
var state := PilotState.AIR


static func from_pilot(pilot: Pilot) -> PilotPose:
	var pose := PilotPose.new()
	pose.position = pilot.global_position
	pose.yaw = pilot.command.yaw
	pose.pitch = pilot.command.pitch
	pose.is_crouched = pilot.is_crouched
	pose.state = pilot.get_state()
	return pose


## Returns the pose between this pose (weight 0) and the next pose (weight 1).
func interpolate(next: PilotPose, weight: float) -> PilotPose:
	var pose := PilotPose.new()
	pose.position = position.lerp(next.position, weight)
	pose.yaw = lerp_angle(yaw, next.yaw, weight)
	pose.pitch = lerpf(pitch, next.pitch, weight)
	pose.is_crouched = is_crouched
	pose.state = state
	return pose
