class_name EscapeMenu
extends CanvasLayer
## The menu that Escape opens in a match. The match continues while the menu is open.

signal quit_to_main_menu_requested

@export var resume_button: Button
@export var quit_button: Button
@export var settings_panel: TabContainer
## One button for each page of [member settings_panel], in the same order.
@export var page_buttons: Array[Button] = []


func _ready() -> void:
	visible = false
	resume_button.pressed.connect(close)
	quit_button.pressed.connect(_quit_to_main_menu)
	for page in page_buttons.size():
		page_buttons[page].pressed.connect(settings_panel.set_current_tab.bind(page))


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed(&"ui_cancel"):
		return
	if visible:
		close()
	elif _is_in_match():
		open()
	else:
		return
	get_viewport().set_input_as_handled()


func open() -> void:
	visible = true
	_set_pilot_input(false)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	resume_button.grab_focus()


## Returns the control to the pilot.
func close() -> void:
	visible = false
	if _is_in_match():
		_set_pilot_input(true)
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _quit_to_main_menu() -> void:
	visible = false
	quit_to_main_menu_requested.emit()


func _is_in_match() -> bool:
	return get_tree().get_first_node_in_group(LocalPilotInput.GROUP) != null


func _set_pilot_input(is_enabled: bool) -> void:
	get_tree().set_group(LocalPilotInput.GROUP, &"is_enabled", is_enabled)
