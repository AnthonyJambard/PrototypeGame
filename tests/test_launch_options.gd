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


func test_join_address_can_include_a_port() -> void:
	var options := LaunchOptions.parse(["--join=10.0.0.5:9000"])
	assert(options.address == "10.0.0.5" and options.port == 9000, "Address and port")


func test_wrong_values_give_an_error() -> void:
	for arg: String in ["--port=abc", "--port=0", "--port=65536", "--port", "--join", "--join=::1"]:
		assert(not LaunchOptions.parse([arg]).error.is_empty(), "%s must give an error" % arg)
	assert(LaunchOptions.parse(["--join=10.0.0.5", "--port=9000"]).error.is_empty(), "No error")
