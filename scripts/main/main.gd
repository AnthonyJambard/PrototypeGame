class_name Main
extends Node3D
## Connects the menus, the network session and the pilots.

## A dedicated server has no display that limits its frame rate. Two frames for each tick keep
## the ticks regular without the use of a full CPU core.
const DEDICATED_FRAMES_PER_TICK := 2

@export var session: NetworkSession
@export var spawner: PilotSpawner
@export var menu: ConnectMenu
@export var escape_menu: EscapeMenu

var _is_dedicated := false


func _ready() -> void:
	session.opened.connect(_on_session_opened)
	session.closed.connect(_on_session_closed)
	session.player_joined.connect(spawner.spawn_pilot)
	session.player_left.connect(spawner.remove_pilot)
	menu.host_requested.connect(host)
	menu.join_requested.connect(join)
	escape_menu.quit_to_main_menu_requested.connect(leave)
	_apply_options(LaunchOptions.parse(OS.get_cmdline_user_args()))


func host(port := NetworkSession.DEFAULT_PORT) -> void:
	var error := session.host(port)
	if error != OK:
		menu.show_message("Cannot host on port %d (%s)." % [port, error_string(error)])


func join(address: String, port := NetworkSession.DEFAULT_PORT) -> void:
	var error := session.join(address, port)
	if error != OK:
		menu.show_message("Cannot join %s (%s)." % [address, error_string(error)])
	else:
		menu.show_connecting(address)


## Goes back to the start menu. If this player is the host, the game ends for all players.
func leave() -> void:
	session.close()


## Starts a server without a player.
func serve(port := NetworkSession.DEFAULT_PORT) -> void:
	_is_dedicated = true
	Engine.max_fps = Engine.physics_ticks_per_second * DEDICATED_FRAMES_PER_TICK
	var error := session.host(port, true)
	if error != OK:
		push_error("Cannot start the server on port %d (%s)" % [port, error_string(error)])
		get_tree().quit(1)
		return
	print("Server started on port %d at %d ticks" % [port, Engine.physics_ticks_per_second])


func _apply_options(options: LaunchOptions) -> void:
	if not options.error.is_empty():
		_reject_options(options)
		return
	match options.mode:
		LaunchOptions.Mode.SERVER:
			serve(options.port)
		LaunchOptions.Mode.HOST:
			host(options.port)
		LaunchOptions.Mode.JOIN:
			join(options.address, options.port)


## A dedicated server has no menu, so it stops with an error.
func _reject_options(options: LaunchOptions) -> void:
	if options.mode == LaunchOptions.Mode.SERVER:
		push_error(options.error)
		get_tree().quit(1)
	else:
		menu.show_message(options.error)


func _on_session_opened() -> void:
	menu.hide()
	if multiplayer.is_server() and not _is_dedicated:
		spawner.spawn_pilot(multiplayer.get_unique_id())


func _on_session_closed(reason: String) -> void:
	escape_menu.close()
	spawner.remove_all()
	menu.show_message(reason)
