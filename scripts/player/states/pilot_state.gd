@abstract
class_name PilotState
extends Node
## One movement state of a [Pilot]. The node name is the state name.

const GROUND := &"Ground"
const AIR := &"Air"
const SLIDE := &"Slide"
const WALL_RUN := &"WallRun"

var pilot: Pilot


func enter() -> void:
	pass


func exit() -> void:
	pass


## Sets the pilot velocity for this tick, before the body moves.
@abstract func update_velocity(delta: float) -> void


## Returns the state for the next tick, after the body moved.
@abstract func next_state() -> StringName
