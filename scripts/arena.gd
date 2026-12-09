extends Node2D
class_name Arena
## Static background: dark ground, grid and scattered runes.
## Drawn once; cheap to keep on screen.

var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	z_index = -10
	_rng.seed = 20260412
	queue_redraw()


func _draw() -> void:
	var size: Vector2 = Config.ARENA_SIZE
	draw_rect(Rect2(Vector2.ZERO, size), Color("0a0a12"))

	# Grid
	var step := 200.0
	var line_color := Color(1.0, 1.0, 1.0, 0.04)
	var x := 0.0
	while x <= size.x:
		draw_line(Vector2(x, 0.0), Vector2(x, size.y), line_color, 2.0)
		x += step
	var y := 0.0
	while y <= size.y:
		draw_line(Vector2(0.0, y), Vector2(size.x, y), line_color, 2.0)
		y += step

	# Scattered runes and rubble
	for i in 160:
		var p := Vector2(_rng.randf_range(80.0, size.x - 80.0), _rng.randf_range(80.0, size.y - 80.0))
		var r := _rng.randf_range(10.0, 46.0)
		var a := _rng.randf_range(0.02, 0.06)
		draw_circle(p, r, Color(0.55, 0.42, 0.9, a))
		if _rng.randf() < 0.4:
			draw_arc(p, r * 0.7, 0.0, TAU, 20, Color(0.7, 0.55, 0.35, a * 1.6), 2.0)

	# Arena border
	draw_rect(Rect2(Vector2.ZERO, size), Color("241c33"), false, 16.0)
	draw_rect(Rect2(Vector2(16, 16), size - Vector2(32, 32)), Color(0.55, 0.2, 0.2, 0.25), false, 2.0)
