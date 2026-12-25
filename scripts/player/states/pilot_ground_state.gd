class_name PilotGroundState
extends PilotState
## Walk, sprint and crouch on the ground.


func enter() -> void:
	pilot.restore_air_jumps()
	pilot.wall_sensor.forget()


func update_velocity(delta: float) -> void:
	# Jump before the deceleration, so that a jump at the landing keeps the speed.
	if pilot.is_jump_requested():
		pilot.jump_from_ground()
		return
	pilot.velocity.y = 0.0
	var settings := pilot.settings
	var horizontal := pilot.get_horizontal_velocity()
	var target := pilot.command.wish_direction() * _target_speed()
	var rate := settings.ground_acceleration
	if target.is_zero_approx():
		rate = settings.ground_deceleration
	elif horizontal.length() > target.length() + 0.1:
		rate = settings.overspeed_deceleration
	pilot.set_horizontal_velocity(horizontal.move_toward(target, rate * delta))


func next_state() -> StringName:
	if pilot.jumped_this_tick:
		return AIR
	if not pilot.is_on_floor():
		pilot.start_coyote_time()
		return AIR
	var is_fast := pilot.get_horizontal_velocity().length() >= pilot.settings.slide_start_speed
	if is_fast and pilot.is_crouched and pilot.command.crouch:
		return SLIDE
	return GROUND


func _target_speed() -> float:
	var settings := pilot.settings
	if pilot.is_crouched:
		return settings.crouch_speed
	if pilot.command.sprint and pilot.command.move.y > 0.0:
		return settings.sprint_speed
	return settings.walk_speed
