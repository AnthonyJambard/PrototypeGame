class_name KeybindButton
extends Button
## Shows one binding. After a click, the next key or mouse button becomes the new binding.

signal binding_chosen(event: InputEvent)
signal clear_requested

const WAIT_TEXT := "Press a key..."
const EMPTY_TEXT := "-"

var _binding_text := EMPTY_TEXT


func _ready() -> void:
	set_process_input(false)
	pressed.connect(_start_wait)
	focus_exited.connect(_stop_wait)
	visibility_changed.connect(_stop_wait)


## Runs before the menu gets the event, so Escape and Space do not press a button here.
func _input(event: InputEvent) -> void:
	if not InputBinding.is_supported(event) or not event.is_pressed() or event.is_echo():
		return
	get_viewport().set_input_as_handled()
	_stop_wait()
	if event.is_action(&"ui_cancel"):
		return
	if event is InputEventKey and (event as InputEventKey).physical_keycode == KEY_DELETE:
		clear_requested.emit()
	else:
		binding_chosen.emit(event)


func show_binding(event: InputEvent) -> void:
	_binding_text = EMPTY_TEXT if event == null else InputBinding.describe(event)
	if not is_processing_input():
		text = _binding_text


func _start_wait() -> void:
	text = WAIT_TEXT
	set_process_input(true)


func _stop_wait() -> void:
	set_process_input(false)
	text = _binding_text
