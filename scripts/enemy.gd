extends Node2D
class_name Enemy
## A single enemy. Instances are pooled by Game, so setup() must reset all state.

var game: Game
var alive := false

var type_id := "grunt"
var is_boss := false
var boss_index := -1
var display_name := ""

var max_hp := 22.0
var hp := 22.0
var damage := 10.0
var speed := 70.0
var xp_value := 1
var radius := 16.0
var color := Color("b6483c")

var _flash := 0.0
var _wobble := 0.0
var _special_timer := 3.0
var _windup := -1.0
var _blast_target := Vector2.ZERO


func setup(id: String, pos: Vector2, boss: int = -1) -> void:
	type_id = id
	boss_index = boss
	is_boss = boss >= 0
	position = pos
	alive = true
	_flash = 0.0
	_windup = -1.0
	_wobble = randf() * TAU
	visible = true
	modulate = Color.WHITE

	if is_boss:
		var b: Dictionary = Config.BOSSES[boss]
		display_name = String(b["name"])
		max_hp = float(b["hp"])
		damage = float(b["damage"])
		speed = float(b["speed"])
		radius = float(b["radius"])
		xp_value = int(b["xp"])
		color = b["color"]
		_special_timer = 2.5
	else:
		var base: Dictionary = Config.ENEMIES[id]
		var minute := 0
		if game != null:
			minute = int(game.elapsed / 60.0)
		var mult: Dictionary = Config.difficulty_multipliers(minute)
		display_name = String(base["name"])
		max_hp = float(base["hp"]) * float(mult["hp"])
		damage = float(base["damage"]) * float(mult["damage"])
		speed = float(base["speed"]) * float(mult["speed"])
		xp_value = int(base["xp"])
		radius = float(base["radius"])
		color = base["color"]
	hp = max_hp
	queue_redraw()


func _physics_process(delta: float) -> void:
	if not alive or game == null or not game.running:
		return
	if game.player == null or not game.player.alive:
		return

	_flash = maxf(0.0, _flash - delta)
	_wobble += delta

	var to_player: Vector2 = game.player.position - position
	var dist := to_player.length()
	var dir := Vector2.ZERO
	if dist > 0.001:
		dir = to_player / dist

	var move := dir * speed
	if not is_boss:
		move += game.separation_for(self) * 190.0
	position += move * delta

	if dist < radius + game.player.radius:
		game.player.take_damage(damage)

	if is_boss:
		_update_boss_special(delta)

	queue_redraw()


func _update_boss_special(delta: float) -> void:
	if _windup >= 0.0:
		_windup -= delta
		if _windup <= 0.0:
			_windup = -1.0
			game.boss_blast(_blast_target, Config.BOSS_BLAST_RADIUS, damage)
			_special_timer = Config.BOSS_SPECIAL_COOLDOWN
	else:
		_special_timer -= delta
		if _special_timer <= 0.0:
			_windup = Config.BOSS_WINDUP
			_blast_target = game.player.position
			game.spawn_telegraph(_blast_target, Config.BOSS_BLAST_RADIUS, Config.BOSS_WINDUP)
			Audio.play("warn")


func take_hit(amount: float) -> void:
	if not alive or amount <= 0.0:
		return
	hp -= amount
	_flash = 0.12
	if game != null:
		game.spawn_text(position + Vector2(randf_range(-8.0, 8.0), -radius - 6.0), str(int(round(amount))), Color.WHITE)
	queue_redraw()
	if hp <= 0.0:
		hp = 0.0
		die()


func die() -> void:
	if not alive:
		return
	alive = false
	if game != null:
		game.on_enemy_killed(self)


func _draw() -> void:
	var body := color
	if _flash > 0.0:
		body = Color.WHITE

	# shadow
	draw_circle(Vector2(0, radius * 0.22), radius * 0.95, Color(0, 0, 0, 0.4))

	if is_boss:
		_draw_boss(body)
		return

	# aura
	draw_circle(Vector2.ZERO, radius + 5.0, Color(color.r, color.g, color.b, 0.13))
	# body
	draw_circle(Vector2.ZERO, radius, body)
	draw_circle(Vector2.ZERO, radius * 0.72, body.lightened(0.18))
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 24, Color(0, 0, 0, 0.5), 2.0)

	# eyes look at the player
	var look := Vector2.RIGHT
	if game != null and game.player != null:
		var d: Vector2 = game.player.position - position
		if d.length_squared() > 0.001:
			look = d.normalized()
	var eye_center := look * radius * 0.28
	var side := look.orthogonal() * radius * 0.34
	draw_circle(eye_center + side, radius * 0.16, Color("120a0a"))
	draw_circle(eye_center - side, radius * 0.16, Color("120a0a"))

	# hp bar for durable enemies
	if max_hp > 40.0 and hp < max_hp:
		var w := radius * 2.2
		var y := -radius - 12.0
		draw_rect(Rect2(-w * 0.5, y, w, 5.0), Color(0, 0, 0, 0.6))
		draw_rect(Rect2(-w * 0.5, y, w * (hp / max_hp), 5.0), Color("d94f4f"))


func _draw_boss(body: Color) -> void:
	var pulse := 1.0 + 0.04 * sin(_wobble * 3.0)
	# aura
	draw_circle(Vector2.ZERO, radius * 1.5 * pulse, Color(color.r, color.g, color.b, 0.12))
	draw_arc(Vector2.ZERO, radius * 1.35, 0.0, TAU, 48, Color(color.r, color.g, color.b, 0.5), 3.0)

	# spiked crown
	var spikes := 10
	var pts := PackedVector2Array()
	for i in spikes * 2:
		var ang := TAU * float(i) / float(spikes * 2) + _wobble * 0.4
		var r := radius * (1.18 if i % 2 == 0 else 0.95)
		pts.append(Vector2(cos(ang), sin(ang)) * r)
	draw_colored_polygon(pts, body.darkened(0.35))

	# core
	draw_circle(Vector2.ZERO, radius, body)
	draw_circle(Vector2.ZERO, radius * 0.78, body.lightened(0.15))
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 40, Color(0, 0, 0, 0.55), 3.0)

	# burning eye
	var look := Vector2.RIGHT
	if game != null and game.player != null:
		var d: Vector2 = game.player.position - position
		if d.length_squared() > 0.001:
			look = d.normalized()
	draw_circle(look * radius * 0.3, radius * 0.22, Color("160b10"))
	draw_circle(look * radius * 0.34, radius * 0.12, Color("ffd27a"))
