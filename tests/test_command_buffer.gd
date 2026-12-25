extends RefCounted
## Checks how the server uses the commands of a client.

var _buffer := CommandBuffer.new()
var _next_sequence := 1


func test_repeated_commands_are_used_one_time() -> void:
	var commands := _make_commands(3)
	_buffer.add(1, commands)
	_buffer.add(1, commands)
	_buffer.add(2, commands)
	var used := 0
	for i in 10:
		used += _buffer.take().size()
	assert(used == 4 and _buffer.last_sequence == 4, "4 different commands, used %d" % used)


func test_pilot_waits_before_the_first_command() -> void:
	for i in 100:
		assert(_buffer.take().is_empty(), "There is no command yet")
	assert(not _buffer.has_started(), "The buffer must not start")


func test_late_commands_are_all_used() -> void:
	_send(1)
	var used := _take(20)
	_send(20)
	for i in 300:
		_send(1)
		used += _take(1)
	assert(used >= 319, "The delay must go away, used %d of 321" % used)


func test_long_silence_moves_the_pilot_without_input() -> void:
	_send(1)
	_take(CommandBuffer.MAX_WAIT_TICKS + 1)
	var idle := _buffer.take()
	assert(idle.size() == 1 and idle[0].move == Vector2.ZERO, "The server must continue")


func test_more_commands_do_not_make_a_pilot_faster() -> void:
	var used := 0
	for i in 1280:
		_send(2)
		used += _take(1)
	assert(used <= 1280 + 12, "Used %d commands in 1280 ticks" % used)


func test_delay_goes_away_after_the_server_lost_ticks() -> void:
	for i in 256:
		_send(1)
		_take(1)
	var lost := 48
	_send(lost)
	_buffer.add_lost_ticks(lost)
	var used := 0
	for i in 256:
		_send(1)
		used += _take(1)
	assert(used >= 256 + lost - 1, "The delay must go away, used %d of %d" % [used, 256 + lost])


func test_lost_commands_do_not_change_the_confirmed_number() -> void:
	_buffer.add(1, _make_commands(3))
	_buffer.add(20, _make_commands(8))
	var confirmed: Array[int] = []
	for i in 5:
		_buffer.take()
		confirmed.append(_buffer.last_sequence)
	assert(confirmed == [1, 2, 3, 20, 21], "Confirmed numbers: %s" % [confirmed])


func _send(count: int) -> void:
	_buffer.add(_next_sequence, _make_commands(count))
	_next_sequence += count


func _take(ticks: int) -> int:
	var used := 0
	for i in ticks:
		used += _buffer.take().size()
	return used


func _make_commands(count: int) -> Array[PilotCommand]:
	var commands: Array[PilotCommand] = []
	for i in count:
		var command := PilotCommand.new()
		command.move = Vector2(0.0, 1.0)
		commands.append(command)
	return commands
