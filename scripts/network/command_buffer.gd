class_name CommandBuffer
extends RefCounted
## The commands of one client that the server did not use yet.
##
## Usually the server uses one command for each tick. When packets are late, the pilot waits, and
## the server then uses two commands in some ticks to remove the delay. The number of these extra
## ticks has a limit, so a changed game that sends more commands cannot make a pilot faster.

const MAX_PENDING := 64
## After this number of ticks without a command, the server moves the pilot without input.
const MAX_WAIT_TICKS := 32
## Extra ticks that a client gets for each server tick, because no two clocks are fully equal.
const CLOCK_DRIFT_CREDIT := 1.0 / 128.0
const MEASURE_TICKS := 64
## Commands that stay in the buffer to cover small changes in the packet delay.
const SPARE_COMMANDS := 1


class PendingCommand:
	var sequence: int
	var command: PilotCommand

	func _init(command_sequence: int, pending_command: PilotCommand) -> void:
		sequence = command_sequence
		command = pending_command


## The number of the last command that the server used. Zero before the first command.
var last_sequence := 0

var _pending: Array[PendingCommand] = []
var _newest_sequence := 0
var _last_command: PilotCommand
var _wait_ticks := 0
var _credit := 0.0
var _surplus := 0
var _measured_ticks := 0
var _lowest_count := MAX_PENDING


## Adds commands with consecutive numbers. It ignores the commands that it already has.
## There can be a gap between two calls, because packets can be lost.
func add(first_sequence: int, commands: Array[PilotCommand]) -> void:
	for i in commands.size():
		var sequence := first_sequence + i
		if sequence > _newest_sequence:
			_newest_sequence = sequence
			_pending.append(PendingCommand.new(sequence, commands[i]))
	_keep_newest(MAX_PENDING)


## Returns the commands for this server tick: usually one, sometimes zero or two.
func take() -> Array[PilotCommand]:
	if _pending.is_empty():
		return _wait()
	if _wait_ticks > MAX_WAIT_TICKS:
		# The server already moved the pilot for this time, so do not use the old commands.
		_keep_newest(SPARE_COMMANDS + 1)
	_wait_ticks = 0
	_add_credit(CLOCK_DRIFT_CREDIT)
	var commands: Array[PilotCommand] = [_take_first()]
	if _surplus > 0 and _credit >= 1.0 and not _pending.is_empty():
		_surplus -= 1
		_credit -= 1.0
		commands.append(_take_first())
	_measure()
	return commands


## Lets the client catch up after the server lost ticks. The client sent commands for that time.
func add_lost_ticks(ticks: int) -> void:
	_add_credit(ticks, MAX_PENDING)


func has_started() -> bool:
	return _last_command != null


func _wait() -> Array[PilotCommand]:
	if not has_started():
		return []
	_wait_ticks += 1
	_measure()
	if _wait_ticks <= MAX_WAIT_TICKS:
		_add_credit(1.0)
		return []
	_credit = 0.0
	var idle := PilotCommand.new()
	idle.yaw = _last_command.yaw
	idle.pitch = _last_command.pitch
	return [idle]


func _take_first() -> PilotCommand:
	var next: PendingCommand = _pending.pop_front()
	last_sequence = next.sequence
	_last_command = next.command
	return _last_command


func _keep_newest(count: int) -> void:
	if _pending.size() > count:
		_pending = _pending.slice(-count)


## The limit stops the increase, but it does not remove credit that is already there.
func _add_credit(ticks: float, limit := float(MAX_WAIT_TICKS)) -> void:
	_credit = maxf(_credit, minf(_credit + ticks, limit))


## Finds how many commands were always in the buffer. They only add delay.
func _measure() -> void:
	_lowest_count = mini(_lowest_count, _pending.size())
	_measured_ticks += 1
	if _measured_ticks == MEASURE_TICKS:
		_surplus = maxi(_lowest_count - SPARE_COMMANDS, 0)
		_measured_ticks = 0
		_lowest_count = MAX_PENDING
