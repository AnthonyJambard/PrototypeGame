extends Node
## Checks the way from the main menu into a match and back.

const PORT := 47773

var _game: GameInstance


func before_each() -> void:
	_game = GameInstance.create(self, "Game")
	_game.main.host(PORT)
	await get_tree().physics_frame


func after_each() -> void:
	_game.stop()
	await get_tree().physics_frame


func test_quit_to_main_menu_leaves_the_match() -> void:
	assert(not _game.main.menu.visible, "The main menu must be hidden in a match")
	_game.main.escape_menu.open()
	_game.main.escape_menu.quit_button.pressed.emit()
	await get_tree().process_frame
	assert(_game.main.menu.visible, "The main menu must be visible")
	assert(not _game.main.escape_menu.visible, "The escape menu must close")
	assert(_game.main.spawner.get_pilots().is_empty(), "The pilot must go away")


func test_a_closed_session_closes_the_escape_menu() -> void:
	_game.main.escape_menu.open()
	_game.main.session.close()
	await get_tree().process_frame
	assert(not _game.main.escape_menu.visible, "The escape menu must close")
	assert(_game.main.menu.visible, "The main menu must be visible")


func test_a_new_match_accepts_input_after_quit() -> void:
	_game.main.escape_menu.open()
	_game.main.escape_menu.quit_button.pressed.emit()
	await get_tree().process_frame
	_game.main.host(PORT)
	await get_tree().physics_frame
	var input := get_tree().get_first_node_in_group(LocalPilotInput.GROUP) as LocalPilotInput
	assert(input != null and input.is_enabled, "The new pilot must accept input")
