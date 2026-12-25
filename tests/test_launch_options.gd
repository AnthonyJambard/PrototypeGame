extends RefCounted
## Checks the command line options.


func test_no_options_show_the_menu() -> void:
	var options := LaunchOptions.parse([])
	assert(options.mode == LaunchOptions.Mode.MENU, "The menu is the default")
	assert(options.port == NetworkSession.DEFAULT_PORT, "Default port")


func test_server_with_port() -> void:
	var options := LaunchOptions.parse(["--server", "--port=9000"])
	assert(options.mode == LaunchOptions.Mode.SERVER and options.port == 9000, "Server on port 9000")


func test_join_with_address() -> void:
	var options := LaunchOptions.parse(["--join=10.0.0.5"])
	assert(options.mode == LaunchOptions.Mode.JOIN and options.address == "10.0.0.5", "Join address")
