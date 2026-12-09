extends Node2D
class_name Player
## The player: free movement, stats, health and experience.

var game: Game
var radius := 16.0

# Base stats live in Config; these are the effective values after upgrades.
var max_health := 100.0
var health := 100.0
var move_speed := 240.0
var damage := 18.0
var attack_range := 600.0
var projectile_speed := 520.0
var attack_interval := 0.65
var pickup_radius := 80.0
var regen := 0.0

var level := 1
var xp := 0
var pending_upgrades := 0

var alive := true
var invuln := 0.0

var levels := {
	"damage": 0,
	"rate": 0,
	"health": 0,
	"speed": 0,
	"pickup": 0,
	"projectile": 0,
	"regen": 0,
}

var _aim := Vector2.RIGHT
var _regen_acc := 0.0
var _pulse := 0.0


func _ready() -> void:
	radius = Config.PLAYER_RADIUS
	max_health = Config.PLAYER_MAX_HEALTH
	health = max_health
	recalc()


func recalc() -> void:
	move_speed = Config.PLAYER_SPEED * (1.0 + Config.UPG_SPEED * int(levels["speed"]))
	damage = Config.PLAYER_DAMAGE * (1.0 + Config.UPG_DAMAGE * int(levels["damage"]))
	attack_interval = Config.ATTACK_INTERVAL / (1.0 + Config.UPG_RATE * int(levels["rate"]))
	attack_range = Config.PLAYER_ATTACK_RANGE
	projectile_speed = Config.PROJECTILE_SPEED * (1.0 + Config.UPG_PROJ_SPEED * int(levels["projectile"]))
	pickup_radius = Config.PICKUP_RADIUS * (1.0 + Config.UPG_PICKUP * int(levels["pickup"]))
	regen = Config.UPG_REGEN * int(levels["regen"])

	var new_max := Config.PLAYER_MAX_HEALTH + Config.UPG_HEALTH * int(levels["health"])
	if new_max > max_health:
		health = minf(new_max, health + (new_max - max_health))
	max_health = new_max
	health = minf(health, max_health)


func apply_upgrade(id: String) -> void:
	levels[id] = int(levels.get(id, 0)) + 1
	recalc()


func add_xp(amount: int) -> void:
	if amount <= 0:
		return
	xp += amount
	var leveled := false
	while xp >= Config.xp_to_next(level):
		xp -= Config.xp_to_next(level)
		level += 1
		pending_upgrades += 1
		leveled = true
	if leveled and game != null:
		game.on_level_up()


func _physics_process(delta: float) -> void:
	_pulse += delta
	if game == null or not game.running or not alive:
		return

	var dir := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if dir.length_squared() < 0.0001:
		dir = TouchInput.dir
	if dir.length() > 1.0:
		dir = dir.normalized()
	if dir.length_squared() > 0.0001:
		_aim = dir.normalized()
		position += dir * move_speed * delta
		position = position.clamp(Vector2(24, 24), Config.ARENA_SIZE - Vector2(24, 24))

	if invuln > 0.0:
		invuln = maxf(0.0, invuln - delta)
		modulate.a = 0.35 if fmod(invuln, 0.18) < 0.09 else 1.0
		if invuln <= 0.0:
			modulate.a = 1.0

	if regen > 0.0 and health < max_health:
		_regen_acc += regen * delta
		if _regen_acc >= 1.0:
			var heal := floorf(_regen_acc)
			_regen_acc -= heal
			health = minf(max_health, health + heal)

	queue_redraw()


func take_damage(amount: float) -> void:
	if not alive or invuln > 0.0:
		return
	if game == null or game.finished:
		return
	health -= amount
	invuln = Config.INVULN_TIME
	Audio.play("hurt")
	if game != null:
		if game.hud != null:
			game.hud.flash_hurt()
		game.spawn_effect("spark", position, Color("ff5a4a"), radius * 2.4, 0.35)
		game.spawn_text(position, "-%d" % int(round(amount)), Color("ff6b5e"))
	queue_redraw()
	if health <= 0.0:
		health = 0.0
		die()


func heal(amount: float) -> void:
	health = minf(max_health, health + amount)


func die() -> void:
	if not alive:
		return
	alive = false
	invuln = 0.0
	modulate.a = 1.0
	visible = true
	queue_redraw()
	if game != null:
		game.on_player_died()


func _draw() -> void:
	var pulse := 1.0 + 0.06 * sin(_pulse * 4.0)

	# shadow
	draw_circle(Vector2(0, 5), radius * 0.95, Color(0, 0, 0, 0.35))
	# outer aura
	draw_circle(Vector2.ZERO, radius * 2.0 * pulse, Color(0.35, 0.72, 1.0, 0.06))
	# cloak
	draw_circle(Vector2.ZERO, radius, Color("2c4a72"))
	draw_circle(Vector2.ZERO, radius * 0.92, Color("456ea0"))
	# inner light
	draw_circle(Vector2.ZERO, radius * 0.48, Color("9fd8f5"))
	draw_circle(Vector2.ZERO, radius * 0.24, Color("eaf6ff"))
	# aim wedge
	var side := _aim.orthogonal() * radius * 0.55
	var tip := _aim * (radius + 13.0)
	draw_colored_polygon(
		PackedVector2Array([_aim * (radius - 2.0) + side, tip, _aim * (radius - 2.0) - side]),
		Color(0.85, 0.95, 1.0, 0.85)
	)
	# outline
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 32, Color("0c1220"), 2.5)
