@abstract
class_name PilotState
extends Node
## One movement state of a [Pilot]. The node name is the state name.

const GROUND := &"Ground"
const AIR := &"Air"
const SLIDE := &"Slide"
const WALL_RUN := &"WallRun"
## All states. The network sends the index, so the order must be the same on all computers.
const ALL: Array[StringName] = [GROUND, AIR, SLIDE, WALL_RUN]

var pilot: Pilot
## Seconds in this state. A state that needs it must increase it.
var time := 0.0


func enter() -> void:
	pass


func exit() -> void:
	pass


## Sets the pilot velocity for this tick, before the body moves.
@abstract func update_velocity(delta: float) -> void


## Returns the state for the next tick, after the body moved.
@abstract func next_state() -> StringName
