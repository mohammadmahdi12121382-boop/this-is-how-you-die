extends Control
class_name VirtualJoystick
## Left side of the screen: drag anywhere to move. Shows only on touch devices.

const RADIUS := 90.0
const KNOB_RADIUS := 34.0

var _touch_index := -1
var _center := Vector2.ZERO
var _knob := Vector2.ZERO
var _hint_center := Vector2.ZERO


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = DisplayServer.is_touchscreen_available()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_hint_center = Vector2(150.0, size.y - 150.0)
		queue_redraw()


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventScreenTouch:
		if event.pressed and _touch_index == -1:
			if event.position.x > size.x * 0.55:
				return
			_touch_index = event.index
			_center = event.position
			_knob = _center
			TouchInput.dir = Vector2.ZERO
			queue_redraw()
		elif not event.pressed and event.index == _touch_index:
			_touch_index = -1
			TouchInput.dir = Vector2.ZERO
			queue_redraw()
	elif event is InputEventScreenDrag and event.index == _touch_index:
		var offset: Vector2 = event.position - _center
		if offset.length() > RADIUS:
			offset = offset.normalized() * RADIUS
		_knob = _center + offset
		TouchInput.dir = offset / RADIUS
		if TouchInput.dir.length() > 1.0:
			TouchInput.dir = TouchInput.dir.normalized()
		queue_redraw()


func _draw() -> void:
	if _touch_index == -1:
		# idle hint so the player knows where the stick lives
		draw_circle(_hint_center, RADIUS * 0.7, Color(1, 1, 1, 0.04))
		draw_arc(_hint_center, RADIUS * 0.7, 0.0, TAU, 40, Color(1, 1, 1, 0.10), 2.0)
		return
	draw_circle(_center, RADIUS, Color(0.7, 0.75, 1.0, 0.07))
	draw_arc(_center, RADIUS, 0.0, TAU, 40, Color(1, 1, 1, 0.22), 2.0)
	draw_circle(_knob, KNOB_RADIUS, Color(0.8, 0.86, 1.0, 0.30))
	draw_arc(_knob, KNOB_RADIUS, 0.0, TAU, 28, Color(1, 1, 1, 0.55), 2.0)
