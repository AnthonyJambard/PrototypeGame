class_name PilotCommand
extends RefCounted
## The input of one pilot for one physics tick.
##
## The pilot reads only this object, so the source can be a local player, a bot or the network.

## Strafe (x, right is positive) and forward (y, forward is positive). The length is 1 or less.
var move := Vector2.ZERO
## View angles in radians.
var yaw := 0.0
var pitch := 0.0
## True only in the tick in which the player pressed the button.
var jump_pressed := false
var sprint := false
var crouch := false


## The horizontal world direction that the player wants to move in.
func wish_direction() -> Vector3:
	return Basis(Vector3.UP, yaw) * Vector3(move.x, 0.0, -move.y)
