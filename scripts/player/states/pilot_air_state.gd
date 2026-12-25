class_name PilotAirState
extends PilotState
## Jump and fall, with air control. It looks for walls to run on.


func update_velocity(delta: float) -> void:
	if pilot.is_jump_requested():
		pilot.try_jump_in_air()
	_apply_air_control(delta)
	pilot.velocity.y = maxf(
			pilot.velocity.y - pilot.settings.gravity * delta, -pilot.settings.max_fall_speed)


func next_state() -> StringName:
	if pilot.is_on_floor():
		return GROUND
	pilot.wall_contact = _find_wall_to_run()
	return AIR if pilot.wall_contact == null else WALL_RUN


func _apply_air_control(delta: float) -> void:
	var wish := pilot.command.wish_direction()
	if wish.is_zero_approx():
		return
	var settings := pilot.settings
	var velocity := pilot.get_horizontal_velocity()
	# Steer only when the speed in the input direction is low. Thus forward input does not
	# remove the sideways speed of a wall jump. Do not go faster than now or than walk speed.
	if velocity.dot(wish) < settings.walk_speed:
		var speed_limit := maxf(velocity.length(), settings.walk_speed)
		velocity = (velocity + wish * settings.air_acceleration * delta).limit_length(speed_limit)
	# Air strafe: this part can increase the speed when the player turns and strafes.
	var missing_speed := settings.air_strafe_speed - velocity.dot(wish)
	if missing_speed > 0.0:
		velocity += wish * minf(settings.air_strafe_acceleration * delta, missing_speed)
	pilot.set_horizontal_velocity(velocity)


func _find_wall_to_run() -> PilotWallContact:
	var settings := pilot.settings
	var velocity := pilot.get_horizontal_velocity()
	if pilot.command.crouch or velocity.length() < settings.wall_run_start_speed:
		return null
	var contact := pilot.wall_sensor.find_wall_beside(velocity.normalized())
	if contact == null or pilot.wall_sensor.is_used(contact):
		return null
	var along := velocity.slide(contact.normal)
	var moves_away := velocity.dot(contact.normal) > 0.5
	if moves_away or along.length() < settings.wall_run_start_speed:
		return null
	if pilot.command.wish_direction().dot(along.normalized()) < settings.wall_run_min_intent:
		return null
	if not pilot.wall_sensor.has_ground_clearance(settings.wall_run_ground_clearance):
		return null
	return contact
