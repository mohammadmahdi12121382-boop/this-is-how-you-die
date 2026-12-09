extends Node2D
class_name Projectile
## Basic shot. Pooled by Game; setup() resets every field.

var game: Game
var alive := false
var direction := Vector2.RIGHT
var speed := 520.0
var damage := 18.0
var life := 1.0
var radius := 6.0
var color := Color("ffe9a8")

var _trail: Vector2 = Vector2.ZERO


func setup(pos: Vector2, dir: Vector2, spd: float, dmg: float, lifetime: float) -> void:
	position = pos
	direction = dir.normalized()
	speed = spd
	damage = dmg
	life = lifetime
	radius = Config.PROJECTILE_RADIUS
	alive = true
	visible = true
	_trail = position
	queue_redraw()


func _physics_process(delta: float) -> void:
	if not alive or game == null or not game.running:
		return
	life -= delta
	if life <= 0.0:
		release()
		return

	var steps := 2
	var step_delta := delta / float(steps)
	for i in steps:
		position += direction * speed * step_delta
		var target: Enemy = game.enemy_at(position, radius)
		if target != null:
			target.take_hit(damage)
			game.spawn_effect("spark", position, Color("ffe9a8"), 22.0, 0.22)
			Audio.play("hit")
			release()
			return
	queue_redraw()


func release() -> void:
	alive = false
	visible = false
	if game != null:
		game.recycle_projectile(self)


func _draw() -> void:
	draw_circle(Vector2.ZERO, radius + 6.0, Color(color.r, color.g, color.b, 0.18))
	draw_line(-direction * 16.0, Vector2.ZERO, Color(color.r, color.g, color.b, 0.45), 3.0)
	draw_circle(Vector2.ZERO, radius, color)
	draw_circle(Vector2.ZERO, radius * 0.45, Color.WHITE)
