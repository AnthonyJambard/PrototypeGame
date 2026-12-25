extends RefCounted
## Checks the address that a player types.


func test_correct_addresses() -> void:
	_assert_address("10.0.0.5", "10.0.0.5", NetworkSession.DEFAULT_PORT)
	_assert_address(" 10.0.0.5:9000 ", "10.0.0.5", 9000)
	_assert_address("game.example.com:65535", "game.example.com", 65535)


func test_ipv6_gives_a_clear_message() -> void:
	for text: String in ["::1", "fe80::1", "[::1]:7777"]:
		assert(HostAddress.parse(text).error.contains("IPv6"), "%s must name IPv6" % text)


func test_wrong_port_gives_a_message() -> void:
	for text: String in ["host:", "host:abc", "host:0", "host:-1", "host:65536"]:
		assert(HostAddress.parse(text).error.contains("port"), "%s must name the port" % text)


func test_empty_address_gives_a_message() -> void:
	for text: String in ["", "  ", ":7777"]:
		assert(not HostAddress.parse(text).error.is_empty(), "'%s' must give an error" % text)


func _assert_address(text: String, host: String, port: int) -> void:
	var address := HostAddress.parse(text)
	assert(address.error.is_empty(), "%s: %s" % [text, address.error])
	assert(address.host == host and address.port == port, "%s has a wrong result" % text)
