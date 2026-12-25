class_name ConnectMenu
extends Control
## Main menu: host a game, join one, change the settings or quit. The address can include a port, for example 10.0.0.5:7777.

signal host_requested
signal join_requested(address: String, port: int)

@onready var _address: LineEdit = %Address
@onready var _host_button: Button = %HostButton
@onready var _join_button: Button = %JoinButton
@onready var _message: Label = %Message
@onready var _settings_button: Button = %SettingsButton
@onready var _settings_panel: Control = %SettingsPanel
@onready var _quit_button: Button = %QuitButton


func _ready() -> void:
	_host_button.pressed.connect(host_requested.emit)
	_join_button.pressed.connect(_request_join)
	_address.text_submitted.connect(_request_join.unbind(1))
	_settings_button.toggled.connect(_settings_panel.set_visible)
	_quit_button.pressed.connect(get_tree().quit)
	_host_button.grab_focus()


## Shows the menu again, with the result of the last attempt.
func show_message(text: String) -> void:
	_message.text = text
	_set_enabled(true)
	show()


func show_connecting(address: String) -> void:
	_message.text = "Connecting to %s..." % address
	_set_enabled(false)


func _request_join() -> void:
	var parts := _address.text.strip_edges().split(":")
	if parts[0].is_empty():
		show_message("Type the address of the host.")
		return
	var port := parts[1].to_int() if parts.size() == 2 else NetworkSession.DEFAULT_PORT
	join_requested.emit(parts[0], port)


func _set_enabled(is_enabled: bool) -> void:
	_host_button.disabled = not is_enabled
	_join_button.disabled = not is_enabled
	_address.editable = is_enabled
