extends Node
## Checks that the escape menu stops only the local input and that its buttons work.

const MENU_SCENE := "res://scenes/ui/escape_menu.tscn"
const PILOT_SCENE := "res://scenes/player/pilot.tscn"

var _menu: EscapeMenu
var _input: LocalPilotInput


func before_each() -> void:
	var pilot := (load(PILOT_SCENE) as PackedScene).instantiate()
	add_child(pilot)
	_input = pilot.get_node(^"LocalInput")
	_menu = (load(MENU_SCENE) as PackedScene).instantiate()
	add_child(_menu)
	await get_tree().process_frame


func after_each() -> void:
	GameSettings.keybinds.reset_to_defaults()


func test_escape_opens_and_closes_the_menu() -> void:
	await _press_key(KEY_ESCAPE)
	assert(_menu.visible, "Escape must open the menu")
	assert(not _input.is_enabled, "The open menu must stop the pilot input")
	assert(not get_tree().paused, "The match must continue")
	await _press_key(KEY_ESCAPE)
	assert(not _menu.visible, "Escape must close the menu")
	assert(_input.is_enabled, "The pilot input must continue")


func test_escape_does_nothing_without_a_pilot() -> void:
	_input.pilot.free()
	await _press_key(KEY_ESCAPE)
	assert(not _menu.visible, "The menu must open only in a match")


func test_buttons_show_their_page() -> void:
	_menu.open()
	for page in _menu.page_buttons.size():
		_menu.page_buttons[page].pressed.emit()
		assert(_menu.settings_panel.current_tab == page, "Button %d must show its page" % page)
		var page_name := String(_menu.settings_panel.get_current_tab_control().name)
		assert(_menu.page_buttons[page].text == page_name, "The button and the page must match")


func test_quit_button_sends_the_request() -> void:
	var requests: Array[bool] = []
	_menu.quit_to_main_menu_requested.connect(func() -> void: requests.append(true))
	_menu.open()
	_menu.quit_button.pressed.emit()
	assert(requests.size() == 1, "The button must send one request")
	assert(not _menu.visible, "The menu must close")


func test_keybind_button_takes_the_next_key() -> void:
	_menu.open()
	var button := _find_keybind_button("Jump")
	button.pressed.emit()
	await _press_key(KEY_ESCAPE)
	assert(_menu.visible, "Escape must only cancel the key selection")
	assert(button.text == "Space", "A cancelled selection must keep the key")
	button.pressed.emit()
	await _press_key(KEY_J)
	assert(button.text == "J", "The button must show the new key")
	assert(GameSettings.keybinds.get_binding(&"jump", 0).is_match(_key(KEY_J, true)),
			"The new key must be the jump key")
	button.pressed.emit()
	await _press_key(KEY_DELETE)
	assert(GameSettings.keybinds.get_binding(&"jump", 0) == null, "Delete must clear the slot")


func _find_keybind_button(action_name: String) -> KeybindButton:
	for row: KeybindRow in _menu.find_children("*", "KeybindRow", true, false):
		if row.name_label.text == action_name:
			return row.buttons[0]
	return null


func _press_key(code: Key) -> void:
	for is_pressed: bool in [true, false]:
		Input.parse_input_event(_key(code, is_pressed))
		await get_tree().process_frame


func _key(code: Key, is_pressed: bool) -> InputEventKey:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = is_pressed
	return event
