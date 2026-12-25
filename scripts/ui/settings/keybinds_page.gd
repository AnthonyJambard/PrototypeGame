extends SettingsPage


func _get_section() -> SettingsSection:
	return GameSettings.keybinds


func _add_rows() -> void:
	for action in GameSettings.keybinds.get_actions():
		(_add_row() as KeybindRow).show_action(GameSettings.keybinds, action)
