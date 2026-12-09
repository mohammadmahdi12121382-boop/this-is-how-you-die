extends Node2D
class_name Game
## One run. Owns the player, the enemy/projectile/orb/effect pools, the spawner,
## upgrades, bosses and the end of the run.

signal exit_to_menu
signal restart_requested

const CELL := 72.0
const PROJECTILE_LIFETIME_FACTOR := 1.3

# Nodes
var player: Player
var hud: HUD
var upgrade_screen: UpgradeScreen
var game_over_screen: GameOverScreen
var _enemies_root: Node2D
var _projectiles_root: Node2D
var _orbs_root: Node2D
var _effects_root: Node2D

# Live entities
var enemies: Array = []
var projectiles: Array = []
var orbs: Array = []
var effects: Array = []

# Pools (recycled nodes)
var _enemy_pool: Array = []
var _projectile_pool: Array = []
var _orb_pool: Array = []
var _effect_pool: Array = []

# Run state
var elapsed := 0.0
var kills := 0
var boss_kills := 0
var running := false
var finished := false
var upgrade_open := false

var _spawn_timer := 0.6
var _attack_timer := 0.0
var _grid := {}
var _boss_ref: Array = [null, null]
var _boss_spawned: Array = [false, false]
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	running = true

	var arena := Arena.new()
	arena.name = "Arena"
	add_child(arena)

	_enemies_root = _make_layer("Enemies", 1)
	_orbs_root = _make_layer("Orbs", 2)
	_projectiles_root = _make_layer("Projectiles", 3)
	_effects_root = _make_layer("Effects", 7)

	player = Player.new()
	player.name = "Player"
	player.game = self
	player.position = Config.ARENA_SIZE * 0.5
	player.z_index = 5
	add_child(player)

	var cam := Camera2D.new()
	cam.position_smoothing_enabled = true
	cam.position_smoothing_speed = 8.0
	cam.limit_left = 0
	cam.limit_top = 0
	cam.limit_right = int(Config.ARENA_SIZE.x)
	cam.limit_bottom = int(Config.ARENA_SIZE.y)
	player.add_child(cam)
	cam.make_current()

	hud = HUD.new()
	hud.game = self
	add_child(hud)

	upgrade_screen = UpgradeScreen.new()
	upgrade_screen.upgrade_chosen.connect(_on_upgrade_chosen)
	add_child(upgrade_screen)

	game_over_screen = GameOverScreen.new()
	game_over_screen.restart_pressed.connect(func() -> void: restart_requested.emit())
	game_over_screen.menu_pressed.connect(func() -> void: exit_to_menu.emit())
	add_child(game_over_screen)


func _make_layer(layer_name: String, z: int) -> Node2D:
	var n := Node2D.new()
	n.name = layer_name
	n.z_index = z
	add_child(n)
	return n


# ------------------------------------------------------------- main loop ----
func _physics_process(delta: float) -> void:
	if not running or finished:
		return
	elapsed += delta
	_rebuild_grid()
	_update_spawning(delta)
	_update_attack(delta)
	_check_boss_timers()


func _update_spawning(delta: float) -> void:
	if enemies.size() >= Config.MAX_ENEMIES:
		_spawn_timer = maxf(_spawn_timer, 0.1)
		return

	_spawn_timer -= delta
	var guard := 0
	while _spawn_timer <= 0.0 and guard < 4:
		guard += 1
		var minute := int(elapsed / 60.0)
		_spawn_timer += Config.spawn_interval(minute)
		if enemies.size() >= Config.MAX_ENEMIES:
			_spawn_timer = 0.2
			break
		_spawn_enemy()


func _spawn_enemy() -> void:
	var minute := int(elapsed / 60.0)
	var type_id := Config.pick_enemy_type(minute, _rng)
	var enemy := _acquire_enemy()
	enemy.setup(type_id, _spawn_point())
	enemies.append(enemy)


func _spawn_point() -> Vector2:
	var angle := _rng.randf() * TAU
	var margin := 80.0
	var low := Vector2(margin, margin)
	var high: Vector2 = Config.ARENA_SIZE - Vector2(margin, margin)
	for attempt in 8:
		var dist := maxf(_rng.randf_range(Config.SPAWN_RADIUS_MIN, Config.SPAWN_RADIUS_MAX), Config.MIN_SPAWN_DISTANCE)
		var p: Vector2 = (player.position + Vector2(cos(angle), sin(angle)) * dist).clamp(low, high)
		if p.distance_to(player.position) >= Config.MIN_SPAWN_DISTANCE:
			return p
		angle += PI * 0.5
	# Fallback: straight toward the arena centre.
	return (player.position + (Config.ARENA_SIZE * 0.5 - player.position).normalized() * (Config.MIN_SPAWN_DISTANCE * 2.0)).clamp(low, high)


func _update_attack(delta: float) -> void:
	if player == null or not player.alive:
		return
	_attack_timer -= delta
	if _attack_timer > 0.0:
		return
	var target := nearest_enemy(player.position, player.attack_range)
	if target == null:
		_attack_timer = 0.0
		return
	_attack_timer = player.attack_interval
	_fire_at(target.position)


func _fire_at(target_pos: Vector2) -> void:
	var dir: Vector2 = target_pos - player.position
	if dir.length_squared() < 0.0001:
		dir = Vector2.RIGHT
	dir = dir.normalized()
	var lifetime: float = (player.attack_range / maxf(1.0, player.projectile_speed)) * PROJECTILE_LIFETIME_FACTOR
	var shot := _acquire_projectile()
	shot.setup(player.position + dir * (player.radius + 8.0), dir, player.projectile_speed, player.damage, lifetime)
	projectiles.append(shot)
	Audio.play("shoot")


func _check_boss_timers() -> void:
	for i in Config.BOSSES.size():
		if _boss_spawned[i]:
			continue
		if elapsed >= float(Config.BOSSES[i]["at"]):
			_boss_spawned[i] = true
			_spawn_boss(i)


func _spawn_boss(index: int) -> void:
	var enemy := _acquire_enemy()
	var angle := _rng.randf() * TAU
	var pos: Vector2 = (player.position + Vector2(cos(angle), sin(angle)) * 640.0).clamp(
		Vector2(80, 80), Config.ARENA_SIZE - Vector2(80, 80)
	)
	enemy.setup("boss", pos, index)
	enemies.append(enemy)
	_boss_ref[index] = enemy
	Audio.play("warn")
	spawn_text(player.position, String(Config.BOSSES[index]["name"]), Color("ff8a6a"), 28, 1.6)
	spawn_effect("levelup", pos, Color("ff8a6a"), 140.0, 0.8)


# ---------------------------------------------------------------- combat ----
func _rebuild_grid() -> void:
	_grid.clear()
	for e in enemies:
		if not e.alive:
			continue
		var key := Vector2i(floori(e.position.x / CELL), floori(e.position.y / CELL))
		if _grid.has(key):
			_grid[key].append(e)
		else:
			_grid[key] = [e]


func grid_neighbors(pos: Vector2) -> Array:
	var out := []
	var cx := floori(pos.x / CELL)
	var cy := floori(pos.y / CELL)
	for dx in range(-1, 2):
		for dy in range(-1, 2):
			var key := Vector2i(cx + dx, cy + dy)
			if _grid.has(key):
				out.append_array(_grid[key])
	return out


## Soft push away from nearby enemies so they do not stack in one spot.
func separation_for(e: Enemy) -> Vector2:
	var push := Vector2.ZERO
	for other in grid_neighbors(e.position):
		if other == e or not other.alive:
			continue
		var d: Vector2 = e.position - other.position
		var dist2 := d.length_squared()
		var min_d: float = e.radius + other.radius
		if dist2 > 0.0001 and dist2 < min_d * min_d:
			var dist := sqrt(dist2)
			push += (d / dist) * (1.0 - dist / min_d)
	return push.limit_length(1.0)


func nearest_enemy(from: Vector2, max_dist: float) -> Enemy:
	var best: Enemy = null
	var best_d := max_dist * max_dist
	for e in enemies:
		if not e.alive:
			continue
		var d: float = from.distance_squared_to(e.position)
		if d <= best_d:
			best_d = d
			best = e
	return best


func enemy_at(pos: Vector2, radius: float) -> Enemy:
	for e in enemies:
		if not e.alive:
			continue
		var reach: float = radius + float(e.radius)
		if pos.distance_squared_to(e.position) <= reach * reach:
			return e
	return null


func current_boss() -> Enemy:
	for i in _boss_ref.size():
		var b = _boss_ref[i]
		if b != null and is_instance_valid(b) and b.alive:
			return b
	return null


func boss_blast(pos: Vector2, radius: float, dmg: float) -> void:
	spawn_effect("blast", pos, Color("ff6a3c"), radius, 0.55)
	Audio.play("blast")
	if player != null and player.alive:
		if player.position.distance_to(pos) <= radius + player.radius:
			player.take_damage(dmg)


func on_enemy_killed(enemy: Enemy) -> void:
	var was_boss := enemy.is_boss
	var boss_index := enemy.boss_index
	var xp_value := enemy.xp_value
	var pos := enemy.position
	var col := enemy.color
	var rad := enemy.radius

	kills += 1
	if was_boss:
		boss_kills += 1
		if boss_index >= 0 and boss_index < _boss_ref.size():
			_boss_ref[boss_index] = null
		spawn_effect("death", pos, col, rad * 3.0, 0.9)
		spawn_effect("blast", pos, Color("ffb35c"), rad * 4.0, 0.8)
		Audio.play("blast")
	else:
		spawn_effect("death", pos, col, rad * 1.8, 0.42)
		Audio.play("kill")

	spawn_orb(pos, xp_value)
	_release_enemy(enemy)

	if was_boss and boss_index == Config.BOSSES.size() - 1:
		win()


func on_player_died() -> void:
	if finished:
		return
	finished = true
	running = false
	Audio.play("death")
	spawn_effect("death", player.position, Color("7fc4e8"), 70.0, 1.0)
	await get_tree().create_timer(0.9).timeout
	_end_run(false)


func win() -> void:
	if finished:
		return
	finished = true
	running = false
	Audio.play("win")
	spawn_effect("levelup", player.position, Color("e9c46a"), 260.0, 1.2)
	await get_tree().create_timer(1.0).timeout
	_end_run(true)


func _end_run(won: bool) -> void:
	if game_over_screen == null:
		return
	var score := _score()
	var is_record := SaveData.submit_run(score, elapsed, kills, player.level)
	game_over_screen.show_result(won, elapsed, kills, player.level, score, is_record)
	get_tree().paused = true


func _score() -> int:
	return kills * 10 + player.level * 100 + int(elapsed) * 5 + boss_kills * 1000


# -------------------------------------------------------------- upgrades ----
func on_level_up() -> void:
	if finished:
		return
	Audio.play("levelup")
	spawn_effect("levelup", player.position, Color("e9c46a"), 130.0, 0.8)
	if not upgrade_open:
		_open_upgrade()


func _open_upgrade() -> void:
	if finished:
		return
	var options := UpgradeRoll.roll(Config.UPGRADES, player.levels, 3)
	if options.is_empty():
		player.pending_upgrades = 0
		return
	upgrade_open = true
	get_tree().paused = true
	upgrade_screen.show_options(options, player.levels)


func _on_upgrade_chosen(id: String) -> void:
	if not upgrade_open:
		return
	player.apply_upgrade(id)
	player.pending_upgrades = maxi(0, player.pending_upgrades - 1)
	Audio.play("upgrade")
	spawn_effect("levelup", player.position, Color("e9c46a"), 90.0, 0.6)

	if player.pending_upgrades > 0:
		var more := UpgradeRoll.roll(Config.UPGRADES, player.levels, 3)
		if not more.is_empty():
			upgrade_screen.show_options(more, player.levels)
			return
		player.pending_upgrades = 0

	upgrade_open = false
	get_tree().paused = false


# ---------------------------------------------------------------- effects ---
func spawn_effect(kind: String, pos: Vector2, col: Color, rad: float, dur := 0.35) -> void:
	var fx: Effect = _acquire_effect()
	fx.setup(kind, pos, col, rad, dur)
	effects.append(fx)


func spawn_text(pos: Vector2, text: String, col: Color, size := 20, dur := 0.65) -> void:
	var fx: Effect = _acquire_effect()
	fx.setup_text(pos, text, col, size, dur)
	effects.append(fx)


func spawn_telegraph(pos: Vector2, radius: float, dur: float) -> void:
	spawn_effect("telegraph", pos, Color("ff3b30"), radius, dur)


func spawn_orb(pos: Vector2, value: int) -> void:
	# Keep the node count bounded: fold the oldest orb into the new one.
	if orbs.size() >= Config.MAX_ORBS:
		var oldest: XPOrb = orbs.pop_front()
		if oldest != null and is_instance_valid(oldest):
			value += oldest.value
			oldest.alive = false
			oldest.visible = false
			oldest.set_physics_process(false)
			_orb_pool.append(oldest)

	var orb: XPOrb
	if _orb_pool.is_empty():
		orb = XPOrb.new()
		orb.game = self
		_orbs_root.add_child(orb)
	else:
		orb = _orb_pool.pop_back()
		orb.set_physics_process(true)
	orb.setup(pos, value)
	orbs.append(orb)


func recycle_orb(orb: XPOrb) -> void:
	orbs.erase(orb)
	orb.set_physics_process(false)
	_orb_pool.append(orb)


func recycle_projectile(p: Projectile) -> void:
	projectiles.erase(p)
	p.set_physics_process(false)
	_projectile_pool.append(p)


func recycle_effect(fx: Effect) -> void:
	effects.erase(fx)
	fx.set_process(false)
	_effect_pool.append(fx)


# ----------------------------------------------------------------- pools ----
func _acquire_enemy() -> Enemy:
	var e: Enemy
	if _enemy_pool.is_empty():
		e = Enemy.new()
		e.game = self
		_enemies_root.add_child(e)
	else:
		e = _enemy_pool.pop_back()
		e.visible = true
		e.set_physics_process(true)
		e.set_process(true)
	return e


func _release_enemy(e: Enemy) -> void:
	enemies.erase(e)
	e.alive = false
	e.visible = false
	e.set_physics_process(false)
	e.set_process(false)
	_enemy_pool.append(e)


func _acquire_projectile() -> Projectile:
	var p: Projectile
	if _projectile_pool.is_empty():
		p = Projectile.new()
		p.game = self
		_projectiles_root.add_child(p)
	else:
		p = _projectile_pool.pop_back()
		p.visible = true
		p.set_physics_process(true)
	return p


func _acquire_effect() -> Effect:
	var fx: Effect
	if _effect_pool.is_empty():
		fx = Effect.new()
		fx.game = self
		_effects_root.add_child(fx)
	else:
		fx = _effect_pool.pop_back()
		fx.visible = true
		fx.set_process(true)
	return fx
