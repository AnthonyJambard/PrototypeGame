class_name VsyncSetting
extends ChoiceSetting
## Sets the vertical synchronization of the main window.

const MODES: Dictionary[StringName, DisplayServer.VSyncMode] = {
	&"off": DisplayServer.VSYNC_DISABLED,
	&"on": DisplayServer.VSYNC_ENABLED,
	&"fast": DisplayServer.VSYNC_MAILBOX,
}


func _init() -> void:
	super("vsync", "V-Sync", &"on")
	choices = {&"off": "Off", &"on": "On", &"fast": "Fast (Low Delay)"}


func _apply() -> void:
	DisplayServer.window_set_vsync_mode(MODES[value])
