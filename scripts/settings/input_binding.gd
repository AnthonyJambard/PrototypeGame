class_name InputBinding
extends Object
## Functions for a key or a mouse button that is bound to an action.
##
## Keys use the physical position, so WASD stays in the same place on all keyboard layouts.

const KEY_PREFIX := "key:"
const MOUSE_PREFIX := "mouse:"
const ALL_DEVICES := -1

const MOUSE_NAMES: Dictionary[MouseButton, String] = {
	MOUSE_BUTTON_LEFT: "Left Mouse",
	MOUSE_BUTTON_RIGHT: "Right Mouse",
	MOUSE_BUTTON_MIDDLE: "Middle Mouse",
	MOUSE_BUTTON_WHEEL_UP: "Wheel Up",
	MOUSE_BUTTON_WHEEL_DOWN: "Wheel Down",
	MOUSE_BUTTON_WHEEL_LEFT: "Wheel Left",
	MOUSE_BUTTON_WHEEL_RIGHT: "Wheel Right",
	MOUSE_BUTTON_XBUTTON1: "Mouse 4",
	MOUSE_BUTTON_XBUTTON2: "Mouse 5",
}


static func is_supported(event: InputEvent) -> bool:
	return event is InputEventKey or event is InputEventMouseButton


## Text for the settings file. An empty string is an empty binding.
static func encode(event: InputEvent) -> String:
	if event is InputEventKey:
		return KEY_PREFIX + str(_get_physical_key(event))
	if event is InputEventMouseButton:
		return MOUSE_PREFIX + str((event as InputEventMouseButton).button_index)
	return ""


## Makes an event from [method encode] text. Returns null for text that is not correct.
static func decode(text: String) -> InputEvent:
	var code := text.get_slice(":", 1).to_int()
	if code <= 0:
		return null
	if text.begins_with(KEY_PREFIX):
		var key := InputEventKey.new()
		key.device = ALL_DEVICES
		key.physical_keycode = code as Key
		return key
	if text.begins_with(MOUSE_PREFIX) and MOUSE_NAMES.has(code as MouseButton):
		var button := InputEventMouseButton.new()
		button.device = ALL_DEVICES
		button.button_index = code as MouseButton
		return button
	return null


## The name that the player sees, for the keyboard layout that is in use.
static func describe(event: InputEvent) -> String:
	if event is InputEventKey:
		return OS.get_keycode_string(_get_printed_key(_get_physical_key(event)))
	if event is InputEventMouseButton:
		return MOUSE_NAMES.get((event as InputEventMouseButton).button_index, "Mouse")
	return ""


## The key that the keyboard layout has at a physical position.
static func _get_printed_key(physical: Key) -> Key:
	# A server without a window has no keyboard layout.
	if DisplayServer.get_name() == "headless":
		return physical
	var printed := DisplayServer.keyboard_get_label_from_physical(physical)
	return printed if printed != KEY_NONE else physical


static func _get_physical_key(event: InputEventKey) -> Key:
	return event.physical_keycode if event.physical_keycode != KEY_NONE else event.keycode
