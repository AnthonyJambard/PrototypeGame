extends SettingsPage


func _get_section() -> SettingsSection:
	return GameSettings.audio


func _add_rows() -> void:
	for bus in GameSettings.audio.get_buses():
		(_add_row() as VolumeRow).show_bus(GameSettings.audio, bus)
