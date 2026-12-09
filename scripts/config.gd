extends Node
## Central configuration for "Thus Is How You Die".
## Every gameplay number that a designer may want to tune lives here.
## Nothing in this script depends on other game code.

# ---------------------------------------------------------------- run --------
var GAME_DURATION := 600.0          # seconds in one run (10 minutes)
var ARENA_SIZE := Vector2(8000, 8000)
var MAX_ENEMIES := 100
var MIN_SPAWN_DISTANCE := 350.0     # never spawn closer than this to the player
var SPAWN_RADIUS_MIN := 760.0       # ring around the player, just off screen
var SPAWN_RADIUS_MAX := 980.0
var MAX_ORBS := 400                  # extra orbs merge so long runs stay smooth

# ------------------------------------------------------------- player --------
var PLAYER_MAX_HEALTH := 100.0
var PLAYER_SPEED := 240.0
var PLAYER_DAMAGE := 18.0
var PLAYER_ATTACK_RANGE := 600.0
var PROJECTILE_SPEED := 520.0
var ATTACK_INTERVAL := 0.65
var PICKUP_RADIUS := 80.0
var INVULN_TIME := 0.6
var PLAYER_RADIUS := 16.0
var PROJECTILE_RADIUS := 6.0

# ------------------------------------------------------------ upgrades ------
var UPGRADE_MAX_LEVEL := 5
var UPG_DAMAGE := 0.15              # +15% attack damage per level
var UPG_RATE := 0.12                # +12% attack speed per level
var UPG_HEALTH := 20.0              # +20 max health per level
var UPG_SPEED := 0.08               # +8% move speed per level
var UPG_PICKUP := 0.20              # +20% pickup radius per level
var UPG_PROJ_SPEED := 0.15          # +15% projectile speed per level
var UPG_REGEN := 0.2                # +1 hp every 5 s per level (0.2 hp/s)

var UPGRADES := [
	{
		"id": "damage",
		"title": "WRATH",
		"desc": "Your shots hurt more.",
		"amount": "+15% damage",
	},
	{
		"id": "rate",
		"title": "FRENZY",
		"desc": "You attack faster.",
		"amount": "+12% attack speed",
	},
	{
		"id": "health",
		"title": "VITALITY",
		"desc": "More life to lose.",
		"amount": "+20 max health",
	},
	{
		"id": "speed",
		"title": "SWIFTNESS",
		"desc": "You move faster.",
		"amount": "+8% move speed",
	},
	{
		"id": "pickup",
		"title": "MAGNETISM",
		"desc": "You pull experience from further away.",
		"amount": "+20% pickup range",
	},
	{
		"id": "projectile",
		"title": "VELOCITY",
		"desc": "Your shots travel faster.",
		"amount": "+15% shot speed",
	},
	{
		"id": "regen",
		"title": "REGENERATION",
		"desc": "Your wounds close over time.",
		"amount": "+1 HP every 5 s",
	},
]

# ------------------------------------------------------------- enemies ------
var ENEMIES := {
	"grunt": {
		"name": "Grunt",
		"hp": 22.0,
		"damage": 10.0,
		"speed": 70.0,
		"xp": 1,
		"radius": 16.0,
		"color": Color("b6483c"),
	},
	"fast": {
		"name": "Stalker",
		"hp": 14.0,
		"damage": 7.0,
		"speed": 115.0,
		"xp": 1,
		"radius": 12.0,
		"color": Color("c9d24b"),
	},
	"heavy": {
		"name": "Brute",
		"hp": 85.0,
		"damage": 18.0,
		"speed": 42.0,
		"xp": 4,
		"radius": 24.0,
		"color": Color("7a4bb8"),
	},
}

# Spawn interval per minute (index 0 is minute 0, index 9 is minute 9).
var SPAWN_INTERVALS := [1.8, 1.5, 1.25, 1.05, 0.9, 0.8, 0.7, 0.6, 0.55, 0.5]

# Which enemies may appear, by minute. The highest key <= current minute wins.
var SPAWN_WEIGHTS := {
	0: {"grunt": 100},
	1: {"grunt": 100},
	2: {"grunt": 70, "fast": 30},
	3: {"grunt": 55, "fast": 25, "heavy": 20},
	6: {"grunt": 40, "fast": 35, "heavy": 25},
	9: {"grunt": 30, "fast": 40, "heavy": 30},
}

# ---------------------------------------------------------- difficulty ------
var HP_GROWTH_PER_MIN := 0.08
var SPEED_GROWTH_PER_MIN := 0.03
var DAMAGE_GROWTH_PER_MIN := 0.05
var HP_GROWTH_CAP := 1.00          # +100%
var SPEED_GROWTH_CAP := 0.30       # +30%
var DAMAGE_GROWTH_CAP := 0.50      # +50%

# -------------------------------------------------------------- bosses ------
# Special attack: warning circle for BOSS_WINDUP seconds, then a blast.
var BOSS_WINDUP := 0.9
var BOSS_BLAST_RADIUS := 165.0
var BOSS_SPECIAL_COOLDOWN := 3.5

var BOSSES := [
	{
		"at": 300.0,
		"name": "THE WARDEN",
		"hp": 1800.0,
		"damage": 20.0,
		"speed": 55.0,
		"radius": 40.0,
		"xp": 25,
		"color": Color("e0602b"),
	},
	{
		"at": 600.0,
		"name": "THE HOLLOW KING",
		"hp": 3500.0,
		"damage": 30.0,
		"speed": 62.0,
		"radius": 48.0,
		"xp": 100,
		"color": Color("d92b6a"),
	},
]

# -------------------------------------------------------------- helpers -----
func _ready() -> void:
	_setup_input()


## Estimated XP needed to go from `level` to `level + 1`.
func xp_to_next(level: int) -> int:
	return int(ceil(5.0 + 3.0 * float(level)))


## Spawn interval for the given minute of play.
func spawn_interval(minute: int) -> float:
	var i: int = clampi(minute, 0, SPAWN_INTERVALS.size() - 1)
	return float(SPAWN_INTERVALS[i])


## Enemy mix for the given minute of play.
func weights_for(minute: int) -> Dictionary:
	var best := 0
	for key in SPAWN_WEIGHTS.keys():
		var k := int(key)
		if k <= minute and k >= best:
			best = k
	return SPAWN_WEIGHTS[best]


## Random enemy type id for the given minute.
func pick_enemy_type(minute: int, rng: RandomNumberGenerator) -> String:
	var weights: Dictionary = weights_for(minute)
	var total := 0
	for type_id in weights:
		total += int(weights[type_id])
	if total <= 0:
		return "grunt"
	var roll := rng.randi_range(1, total)
	var acc := 0
	for type_id in weights:
		acc += int(weights[type_id])
		if roll <= acc:
			return String(type_id)
	return "grunt"


## Difficulty multipliers from the base stats, based on whole minutes played.
func difficulty_multipliers(minute: int) -> Dictionary:
	return {
		"hp": 1.0 + minf(HP_GROWTH_PER_MIN * minute, HP_GROWTH_CAP),
		"speed": 1.0 + minf(SPEED_GROWTH_PER_MIN * minute, SPEED_GROWTH_CAP),
		"damage": 1.0 + minf(DAMAGE_GROWTH_PER_MIN * minute, DAMAGE_GROWTH_CAP),
	}


func _setup_input() -> void:
	_add_action(&"move_left", [KEY_A, KEY_LEFT])
	_add_action(&"move_right", [KEY_D, KEY_RIGHT])
	_add_action(&"move_up", [KEY_W, KEY_UP])
	_add_action(&"move_down", [KEY_S, KEY_DOWN])


func _add_action(action: StringName, keys: Array) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	for key in keys:
		var ev := InputEventKey.new()
		ev.physical_keycode = key
		if not InputMap.action_has_event(action, ev):
			InputMap.action_add_event(action, ev)
