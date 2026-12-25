class_name WindowModeSetting
extends ChoiceSetting
## Changes the mode of the main window. It does not set the size of the window.

const MODES: Dictionary[StringName, DisplayServer.WindowMode] = {
	&"windowed": DisplayServer.WINDOW_MODE_WINDOWED,
	&"borderless": DisplayServer.WINDOW_MODE_FULLSCREEN,
	&"fullscreen": DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN,
}


func _init() -> void:
	super("window_mode", "Window Mode", &"windowed")
	choices = {
		&"windowed": "Windowed",
		&"borderless": "Borderless Fullscreen",
		&"fullscreen": "Fullscreen",
	}


func _apply() -> void:
	DisplayServer.window_set_mode(MODES[value])
