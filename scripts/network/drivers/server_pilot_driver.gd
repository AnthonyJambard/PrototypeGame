class_name ServerPilotDriver
extends PilotDriver
## On the server: simulates the pilot of a client from the commands of that client.

var _buffer := CommandBuffer.new()


func _ready() -> void:
	sync.commands_received.connect(_buffer.add)


func _physics_process(delta: float) -> void:
	for command in _buffer.take():
		pilot.command = command
		pilot.simulate(delta)
	# A command shows that the client has the pilot. Before that, it cannot receive a snapshot.
	if _buffer.has_started():
		sync.send_snapshot(_buffer.last_sequence, pilot.capture())
