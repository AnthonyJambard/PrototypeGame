class_name LaunchOptions
extends RefCounted
## Command line options, after `--`: `--server`, `--host`, `--join=ADDRESS` and `--port=NUMBER`.

enum Mode { MENU, SERVER, HOST, JOIN }

var mode := Mode.MENU
var address := ""
var port := NetworkSession.DEFAULT_PORT


static func parse(args: PackedStringArray) -> LaunchOptions:
	var options := LaunchOptions.new()
	for arg in args:
		var value := arg.get_slice("=", 1)
		match arg.get_slice("=", 0):
			"--server":
				options.mode = Mode.SERVER
			"--host":
				options.mode = Mode.HOST
			"--join":
				options.mode = Mode.JOIN
				options.address = value
			"--port":
				options.port = value.to_int()
	return options
