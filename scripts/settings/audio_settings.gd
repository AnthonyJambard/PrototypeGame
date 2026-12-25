class_name AudioSettings
extends SettingsSection
## The volume of each audio bus, from 0 (no sound) to 1 (full).

const DEFAULT_VOLUME := 1.0


func get_id() -> String:
	return "audio"


## All buses of default_bus_layout.tres. A new bus gets its setting automatically.
func get_buses() -> Array[StringName]:
	var buses: Array[StringName] = []
	for index in AudioServer.bus_count:
		buses.append(AudioServer.get_bus_name(index))
	return buses


func get_volume(bus: StringName) -> float:
	var index := AudioServer.get_bus_index(bus)
	return 0.0 if AudioServer.is_bus_mute(index) else AudioServer.get_bus_volume_linear(index)


func set_volume(bus: StringName, volume: float) -> void:
	var index := AudioServer.get_bus_index(bus)
	var new_volume := clampf(volume, 0.0, 1.0)
	# Zero has no value in decibels, so mute the bus.
	AudioServer.set_bus_mute(index, is_zero_approx(new_volume))
	if new_volume > 0.0:
		AudioServer.set_bus_volume_linear(index, new_volume)
	changed.emit()


func load_from(config: ConfigFile) -> void:
	for bus in get_buses():
		var saved: Variant = config.get_value(get_id(), bus, get_volume(bus))
		if (saved is float or saved is int) and is_finite(saved):
			set_volume(bus, saved)


func save_to(config: ConfigFile) -> void:
	for bus in get_buses():
		var volume := get_volume(bus)
		if not is_equal_approx(volume, DEFAULT_VOLUME):
			config.set_value(get_id(), bus, snappedf(volume, 0.001))


func reset_to_defaults() -> void:
	for bus in get_buses():
		set_volume(bus, DEFAULT_VOLUME)
