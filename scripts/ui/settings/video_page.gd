extends SettingsPage


func _get_section() -> SettingsSection:
	return GameSettings.video


func _add_rows() -> void:
	for setting in GameSettings.video.settings:
		if setting.is_available():
			(_add_row() as OptionRow).show_setting(setting)
