class_name PredictedPilotDriver
extends PilotDriver
## On a client: moves the pilot of this player immediately, before the server answers.
##
## Each server snapshot is compared with the prediction for the same command. If they are
## different, the pilot goes back to the snapshot and simulates the later commands again.

## One second. Without an answer for a longer time, the prediction has no value.
const MAX_HISTORY := 128


class PredictedTick:
	var command: PilotCommand
	var snapshot: PilotSnapshot

	func _init(tick_command: PilotCommand, tick_snapshot: PilotSnapshot) -> void:
		command = tick_command
		snapshot = tick_snapshot


## The number of corrections since the start. Tests and debug displays can read it.
var correction_count := 0

## The ticks that the server did not confirm, and the last confirmed tick. The newest is last.
var _history: Array[PredictedTick] = []
var _last_sequence := 0
var _received_sequence := 0
var _received: PilotSnapshot


func _ready() -> void:
	sync.snapshot_received.connect(_on_snapshot_received)


func _physics_process(delta: float) -> void:
	if _received != null:
		_reconcile(delta)
		_received = null
	_predict(delta)
	_send_commands()


func _predict(delta: float) -> void:
	pilot.command = PilotCodec.round_command(pilot.command)
	pilot.simulate(delta)
	_last_sequence += 1
	_history.append(PredictedTick.new(pilot.command, pilot.capture()))
	if _history.size() > MAX_HISTORY:
		_history.pop_front()


func _send_commands() -> void:
	var count := mini(_history.size(), PilotNetSync.MAX_COMMANDS_PER_PACKET)
	var commands: Array[PilotCommand] = []
	for tick: PredictedTick in _history.slice(-count):
		commands.append(tick.command)
	sync.send_commands(_last_sequence - count + 1, commands)


func _on_snapshot_received(sequence: int, snapshot: PilotSnapshot) -> void:
	_received_sequence = sequence
	_received = snapshot


func _reconcile(delta: float) -> void:
	# Keep the confirmed tick, because the server can send a second snapshot for it.
	var kept := mini(_last_sequence - _received_sequence + 1, _history.size())
	_history = _history.slice(_history.size() - kept)
	var has_confirmed_tick := _last_sequence - _history.size() + 1 == _received_sequence
	if has_confirmed_tick and _history[0].snapshot.matches(_received):
		return
	correction_count += 1
	var old_position := pilot.global_position
	var current_command := pilot.command
	# The player already saw the events of these ticks.
	pilot.set_block_signals(true)
	pilot.restore(_received)
	if has_confirmed_tick:
		_history[0].snapshot = _received
	for i in range(1 if has_confirmed_tick else 0, _history.size()):
		pilot.command = _history[i].command
		pilot.simulate(delta)
		_history[i].snapshot = pilot.capture()
	pilot.set_block_signals(false)
	pilot.command = current_command
	# The camera adds the offset to the new position. The engine must not also move the pilot there
	# from the old position, or the camera jumps in the wrong direction for one tick.
	pilot.reset_physics_interpolation()
	pilot.corrected.emit(old_position - pilot.global_position)
