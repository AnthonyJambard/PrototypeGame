class_name PilotSlideState
extends PilotState
## Slide on the ground. A slide starts with a speed boost, and slopes change the speed.


func enter() -> void:
	var settings := pilot.settings
	if pilot.slide_boost_cooldown_left > 0.0:
		return
	pilot.slide_boost_cooldown_left = settings.slide_boost_cooldown
	var velocity := pilot.get_horizontal_velocity()
	var speed := velocity.length()
	var boosted := minf(speed + settings.slide_boost, settings.slide_boost_max_speed)
	pilot.set_horizontal_velocity(velocity.normalized() * maxf(speed, boosted))


func update_velocity(delta: float) -> void:
	if pilot.is_jump_requested():
		pilot.jump_from_ground()
		return
	var settings := pilot.settings
	var velocity := pilot.get_horizontal_velocity()
	var floor_normal := pilot.get_floor_normal()
	velocity += Vector3(floor_normal.x, 0.0, floor_normal.z) * floor_normal.y * settings.gravity * delta
	var speed := move_toward(velocity.length(), 0.0, settings.slide_deceleration * delta)
	# Steering changes the direction only.
	var direction := velocity.normalized()
	var steering := pilot.command.wish_direction().slide(direction) if speed > 0.0 else Vector3.ZERO
	velocity = direction * speed + steering * settings.slide_steer_acceleration * delta
	pilot.set_horizontal_velocity(velocity.normalized() * speed)
	pilot.velocity.y = 0.0


func next_state() -> StringName:
	if pilot.jumped_this_tick:
		return AIR
	if not pilot.is_on_floor():
		pilot.start_coyote_time()
		return AIR
	var is_slow := pilot.get_horizontal_velocity().length() < pilot.settings.slide_end_speed
	return GROUND if is_slow or not pilot.is_crouched else SLIDE
