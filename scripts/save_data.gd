extends Node
## Best record and audio settings, stored in user:// so they survive a restart.

const SAVE_PATH := "user://thus_is_how_you_die.cfg"

var best_score := 0
var best_time := 0.0
var best_kills := 0
var best_level := 1
var music_on := true
var sfx_on := true


func _ready() -> void:
	load_data()


func load_data() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return
	best_score = int(cfg.get_value("record", "best_score", 0))
	best_time = float(cfg.get_value("record", "best_time", 0.0))
	best_kills = int(cfg.get_value("record", "best_kills", 0))
	best_level = int(cfg.get_value("record", "best_level", 1))
	music_on = bool(cfg.get_value("audio", "music", true))
	sfx_on = bool(cfg.get_value("audio", "sfx", true))


func save() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("record", "best_score", best_score)
	cfg.set_value("record", "best_time", best_time)
	cfg.set_value("record", "best_kills", best_kills)
	cfg.set_value("record", "best_level", best_level)
	cfg.set_value("audio", "music", music_on)
	cfg.set_value("audio", "sfx", sfx_on)
	cfg.save(SAVE_PATH)


## Stores a finished run. Returns true when it beats the old record.
func submit_run(score: int, time: float, kills: int, level: int) -> bool:
	var is_record := score > best_score
	if is_record:
		best_score = score
		best_time = time
		best_kills = kills
		best_level = level
	save()
	return is_record
