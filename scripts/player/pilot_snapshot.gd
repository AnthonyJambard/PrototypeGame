class_name PilotSnapshot
extends RefCounted
## The full movement state of a pilot after one tick. See [method Pilot.capture].

const POSITION_TOLERANCE := 0.01
const VELOCITY_TOLERANCE := 0.05

var position := Vector3.ZERO
var velocity := Vector3.ZERO
var state := PilotState.AIR
var state_time := 0.0
var is_on_floor := false
var is_crouched := false
var air_jumps_left := 0
var slide_boost_cooldown_left := 0.0
var jump_buffer_left := 0.0
var coyote_left := 0.0
var coyote_wall_normal := Vector3.ZERO
## The wall of the current wall run, or null.
var wall_contact: PilotWallContact
## The last wall that the pilot used, or null.
var last_wall: PilotWallContact
var last_wall_height := 0.0


## True if the difference is too small for the player to see.
func matches(other: PilotSnapshot) -> bool:
	return (
			state == other.state
			and is_crouched == other.is_crouched
			and air_jumps_left == other.air_jumps_left
			and position.distance_to(other.position) <= POSITION_TOLERANCE
			and velocity.distance_to(other.velocity) <= VELOCITY_TOLERANCE
	)
