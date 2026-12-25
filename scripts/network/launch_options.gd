class_name LaunchOptions
extends RefCounted
## Command line options, after `--`: `--server`, `--host`, `--join=ADDRESS` and `--port=NUMBER`.

enum Mode { MENU, SERVER, HOST, JOIN }

var mode := Mode.MENU
var address := ""
var port := NetworkSession.DEFAULT_PORT
## Tells what is wrong with the options. Empty if they are correct.
var error := ""


static func parse(args: PackedStringArray) -> LaunchOptions:
	var options := LaunchOptions.new()
	for arg in args:
		var value := arg.get_slice("=", 1) if arg.contains("=") else ""
		match arg.get_slice("=", 0):
			"--server":
				options.mode = Mode.SERVER
			"--host":
				options.mode = Mode.HOST
			"--join":
				options.mode = Mode.JOIN
				options._read_address(value)
			"--port":
				options._read_port(value)
	return options


func _read_address(text: String) -> void:
	var parsed := HostAddress.parse(text)
	if not parsed.error.is_empty():
		error = parsed.error
		return
	address = parsed.host
	if text.contains(":"):
		port = parsed.port


func _read_port(text: String) -> void:
	if HostAddress.is_port(text):
		port = text.to_int()
	else:
		error = HostAddress.get_port_error(text)
