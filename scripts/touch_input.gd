extends Node
## Shared state for the on-screen joystick.
## The joystick writes `dir`; the player reads it.

var dir := Vector2.ZERO
