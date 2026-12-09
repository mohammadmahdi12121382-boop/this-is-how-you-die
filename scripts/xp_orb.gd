extends Node2D
class_name XPOrb
## Experience pickup. Stays on the ground until the player walks close enough.

var game: Game
var alive := false
var value := 1
var color := Color("7fe3a0")

var _t := 0.0


func setup(pos: Vector2, xp_value: int) -> void:
	position = pos
	value = xp_value
	alive = true
	visible = true
	_t = randf() * TAU
	queue_redraw()


func _physics_process(delta: float) -> void:
	if not alive or game == null or not game.running:
		return
	_t += delta

	var player: Player = game.player
	if player == null or not player.alive:
		return

	var to_player: Vector2 = player.position - position
	var dist := to_player.length()
	if dist < 24.0:
		player.add_xp(value)
		Audio.play("xp")
		game.spawn_effect("pickup", position, color, 24.0, 0.28)
		release()
		return

	if dist < player.pickup_radius and dist > 0.001:
		var closeness := 1.0 - dist / maxf(1.0, player.pickup_radius)
		var pull := lerpf(220.0, 640.0, closeness)
		position += (to_player / dist) * pull * delta
	queue_redraw()


func release() -> void:
	alive = false
	visible = false
	if game != null:
		game.recycle_orb(self)


func _draw() -> void:
	var bob := sin(_t * 3.0) * 3.0
	var r := 7.0 if value < 4 else 10.0
	draw_circle(Vector2(0, bob), r * 2.0, Color(color.r, color.g, color.b, 0.12))
	draw_circle(Vector2(0, bob), r, color)
	draw_circle(Vector2(0, bob), r * 0.45, Color.WHITE)
	if value >= 4:
		draw_arc(Vector2(0, bob), r + 3.0, 0.0, TAU, 16, Color(color.r, color.g, color.b, 0.7), 1.5)
