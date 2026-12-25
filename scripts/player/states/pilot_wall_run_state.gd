class_name PilotWallRunState
extends PilotState
## Run along a wall. The pilot sinks after a delay and falls off after the time limit.

func enter() -> void:
	var settings := pilot.settings
	pilot.restore_air_jumps()
	pilot.velocity.y = clampf(
			pilot.velocity.y, -settings.wall_run_max_sink_speed, settings.wall_run_max_rise_speed)


func exit() -> void:
	pilot.wall_sensor.remember(pilot.wall_contact)
	pilot.wall_contact = null


func update_velocity(delta: float) -> void:
	time += delta
	var normal := pilot.wall_contact.normal
	if pilot.is_jump_requested():
		pilot.jump_from_wall(normal)
		return
	var settings := pilot.settings
	var along := pilot.get_horizontal_velocity().slide(normal)
	var speed := along.length()
	var rate := settings.wall_run_acceleration
	if speed > settings.wall_run_speed:
		rate = settings.wall_run_overspeed_deceleration
	speed = move_toward(speed, settings.wall_run_speed, rate * delta)
	pilot.set_horizontal_velocity(
			along.normalized() * speed - normal * settings.wall_run_stick_speed)
	if time < settings.wall_run_gravity_delay:
		pilot.velocity.y = move_toward(
				pilot.velocity.y, 0.0, settings.wall_run_vertical_deceleration * delta)
	else:
		pilot.velocity.y = maxf(
				pilot.velocity.y - settings.wall_run_gravity * delta, -settings.wall_run_max_sink_speed)


func next_state() -> StringName:
	if pilot.jumped_this_tick:
		return AIR
	if pilot.is_on_floor():
		return GROUND
	var contact := pilot.wall_sensor.find_wall(-pilot.wall_contact.normal)
	if contact == null or _must_let_go():
		pilot.start_coyote_time(pilot.wall_contact.normal)
		return AIR
	pilot.wall_contact = contact
	return WALL_RUN


func _must_let_go() -> bool:
	var settings := pilot.settings
	var along := pilot.get_horizontal_velocity().slide(pilot.wall_contact.normal)
	var intent := pilot.command.wish_direction().dot(along.normalized())
	return (
			time >= settings.wall_run_max_time
			or pilot.command.crouch
			or along.length() < settings.wall_run_start_speed
			or intent < settings.wall_run_min_intent
	)
