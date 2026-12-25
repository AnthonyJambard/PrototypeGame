class_name HostAddress
extends RefCounted
## The address of a host: an IPv4 address or a host name, with an optional port after a colon.

const MAX_PORT := 65535

var host := ""
var port := NetworkSession.DEFAULT_PORT
## Tells the player what is wrong with the text. Empty if the address is correct.
var error := ""


static func parse(text: String) -> HostAddress:
	var result := HostAddress.new()
	var parts := text.strip_edges().split(":")
	if parts.size() > 2:
		result.error = "IPv6 addresses are not supported. Use an IPv4 address or a host name."
	elif parts[0].is_empty():
		result.error = "Type the address of the host."
	elif parts.size() == 2 and not is_port(parts[1]):
		result.error = get_port_error(parts[1])
	else:
		result.host = parts[0]
		if parts.size() == 2:
			result.port = parts[1].to_int()
	return result


static func is_port(text: String) -> bool:
	return text.is_valid_int() and text.to_int() >= 1 and text.to_int() <= MAX_PORT


static func get_port_error(text: String) -> String:
	return "The port '%s' is not correct. Use a number from 1 to %d." % [text, MAX_PORT]
