class_name WindowModeSetting
extends ChoiceSetting
## Changes the mode of the main window. It does not set the size of the window.
##
## The operating system can also change the mode, for example with the green button on macOS.
## The setting then follows the window.

const MODES: Dictionary[StringName, DisplayServer.WindowMode] = {
	&"windowed": DisplayServer.WINDOW_MODE_WINDOWED,
	&"borderless": DisplayServer.WINDOW_MODE_FULLSCREEN,
	&"fullscreen": DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN,
}


func _init(window: Window) -> void:
	super("window_mode", "Window Mode", &"windowed")
	choices = {
		&"windowed": "Windowed",
		&"borderless": "Borderless Fullscreen",
		&"fullscreen": "Fullscreen",
	}
	window.size_changed.connect(func() -> void: follow(DisplayServer.window_get_mode()))


## The window can have a different mode than the setting, so look at the window first.
func select(new_value: StringName) -> void:
	follow(DisplayServer.window_get_mode())
	super(new_value)


## Takes the mode that the window has now. It does not change the window.
func follow(mode: DisplayServer.WindowMode) -> void:
	# A minimized window goes back to its mode later.
	if mode == DisplayServer.WINDOW_MODE_MINIMIZED:
		return
	# A maximized window is also a window.
	var found: Variant = MODES.find_key(mode)
	var actual: StringName = &"windowed" if found == null else found
	if actual != value:
		value = actual
		changed.emit()


func _apply() -> void:
	DisplayServer.window_set_mode(MODES[value])
