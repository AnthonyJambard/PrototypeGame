class_name PilotMovementSettings
extends Resource
## Tuning values for pilot movement. Units are metres, seconds and radians.

@export_group("Body")
@export var stand_height := 1.8
@export var crouch_height := 1.0
## Distance from the top of the body to the eyes.
@export var eye_offset := 0.15

@export_group("Ground")
@export var walk_speed := 5.0
@export var sprint_speed := 7.5
@export var crouch_speed := 2.5
@export var ground_acceleration := 60.0
@export var ground_deceleration := 45.0
## Deceleration when the pilot is faster than the target speed, for example after a landing.
@export var overspeed_deceleration := 15.0

@export_group("Air")
@export var gravity := 15.0
@export var max_fall_speed := 40.0
@export var jump_speed := 6.5
@export var air_jump_speed := 6.2
@export var air_jumps := 1
## Horizontal speed change toward the input direction when the pilot does an air jump.
@export var air_jump_redirect := 5.0
## Acceleration up to walk speed. It cannot increase a higher speed.
@export var air_acceleration := 14.0
## Air strafe: a high acceleration that adds speed only up to a small speed in the input direction.
@export var air_strafe_acceleration := 60.0
@export var air_strafe_speed := 0.8
## Time after the pilot leaves the ground or a wall in which a full jump is possible.
@export var coyote_time := 0.12
## Time for which an early jump press stays active.
@export var jump_buffer_time := 0.12

@export_group("Slide")
@export var slide_start_speed := 5.5
@export var slide_end_speed := 3.0
@export var slide_boost := 3.0
## The boost cannot increase the speed above this value.
@export var slide_boost_max_speed := 11.0
@export var slide_boost_cooldown := 2.0
@export var slide_deceleration := 3.0
@export var slide_steer_acceleration := 8.0

@export_group("Wall run")
@export var wall_run_speed := 10.5
@export var wall_run_acceleration := 12.0
@export var wall_run_overspeed_deceleration := 2.0
@export var wall_run_start_speed := 3.5
@export var wall_run_max_time := 1.75
## Time on the wall before the pilot starts to sink.
@export var wall_run_gravity_delay := 0.9
@export var wall_run_gravity := 4.0
## How fast the vertical speed at the start of a wall run goes to zero.
@export var wall_run_vertical_deceleration := 12.0
@export var wall_run_max_rise_speed := 4.0
@export var wall_run_max_sink_speed := 2.0
@export var wall_run_stick_speed := 1.0
## Smallest part of the input direction that must point along the wall.
@export_range(0.0, 1.0) var wall_run_min_intent := 0.1
@export var wall_run_ground_clearance := 0.5
## The pilot must be this much lower to use the same wall again before a landing.
@export var wall_run_reuse_drop := 1.0
@export var wall_jump_speed := 6.5
@export var wall_jump_push := 5.5
