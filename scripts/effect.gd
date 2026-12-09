extends Node2D
class_name Effect
## Short visual effect. Pooled by Game.

var game: Game
var kind := "spark"
var color := Color.WHITE
var duration := 0.35
var life := 0.35
var radius := 20.0
var text := ""
var font_size := 20

var _seed := 0.0


func setup(effect_kind: String, pos: Vector2, col: Color, rad: float, dur: float) -> void:
	kind = effect_kind
	position = pos
	color = col
	radius = rad
	duration = maxf(0.02, dur)
	life = duration
	text = ""
	_seed = randf() * TAU
	visible = true
	queue_redraw()


func setup_text(pos: Vector2, msg: String, col: Color, size := 20, dur := 0.65) -> void:
	kind = "text"
	position = pos
	color = col
	text = msg
	font_size = size
	duration = dur
	life = dur
	radius = 0.0
	visible = true
	queue_redraw()


func _process(delta: float) -> void:
	if life <= 0.0:
		return
	life -= delta
	if life <= 0.0:
		release()
		return
	queue_redraw()


func release() -> void:
	life = 0.0
	visible = false
	if game != null:
		game.recycle_effect(self)


func _draw() -> void:
	var t: float = clampf(1.0 - life / duration, 0.0, 1.0)
	var alpha: float = 1.0 - t
	var col := Color(color.r, color.g, color.b, color.a * alpha)

	match kind:
		"spark":
			var r: float = radius * (0.35 + 0.85 * t)
			draw_arc(Vector2.ZERO, r, 0.0, TAU, 20, col, 3.0)
			draw_circle(Vector2.ZERO, r * 0.35, Color(col.r, col.g, col.b, col.a * 0.6))

		"death":
			var r2: float = radius * (0.4 + 1.0 * t)
			draw_arc(Vector2.ZERO, r2, 0.0, TAU, 24, col, 3.0)
			for i in 6:
				var ang := _seed + TAU * float(i) / 6.0
				var inner := Vector2(cos(ang), sin(ang)) * r2 * 0.4
				var outer := Vector2(cos(ang), sin(ang)) * r2
				draw_line(inner, outer, col, 2.0)

		"blast":
			draw_circle(Vector2.ZERO, radius * (0.55 + 0.55 * t), Color(col.r, col.g, col.b, col.a * 0.45))
			draw_arc(Vector2.ZERO, radius * (0.55 + 0.55 * t), 0.0, TAU, 36, col, 4.0)

		"telegraph":
			var progress := t
			draw_circle(Vector2.ZERO, radius, Color(0.9, 0.15, 0.12, 0.10 + 0.18 * progress))
			draw_arc(Vector2.ZERO, radius, 0.0, TAU, 48, Color(1.0, 0.25, 0.2, 0.55), 3.0)
			draw_circle(Vector2.ZERO, radius * progress, Color(1.0, 0.3, 0.2, 0.28))
			draw_arc(Vector2.ZERO, radius * progress, 0.0, TAU, 40, Color(1.0, 0.6, 0.4, 0.9), 2.0)

		"pickup":
			draw_arc(Vector2.ZERO, radius * (0.3 + 0.8 * t), 0.0, TAU, 16, col, 2.0)

		"levelup":
			var r3: float = radius * (0.2 + 1.6 * t)
			draw_arc(Vector2.ZERO, r3, 0.0, TAU, 40, col, 4.0)
			draw_arc(Vector2.ZERO, r3 * 0.6, 0.0, TAU, 32, Color(col.r, col.g, col.b, col.a * 0.6), 2.0)

		"text":
			var font := ThemeDB.fallback_font
			var rise := 34.0 * t
			var size := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
			var pos := Vector2(-size.x * 0.5, -rise - 8.0)
			draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, col)
			draw_string(font, pos + Vector2(0, 1), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(0, 0, 0, col.a * 0.5))
