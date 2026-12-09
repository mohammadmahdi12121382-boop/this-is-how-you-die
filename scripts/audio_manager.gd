extends Node
## All audio is generated at startup, so the project ships with no sound files.
## Swap the generated streams for real files later without touching the game code.

const MIX_RATE := 22050
const VOICES := 12

var sfx_on := true
var music_on := true

var _players: Array = []
var _next_voice := 0
var _music_player: AudioStreamPlayer
var _sounds := {}


func _ready() -> void:
	sfx_on = SaveData.sfx_on
	music_on = SaveData.music_on

	for i in VOICES:
		var p := AudioStreamPlayer.new()
		p.volume_db = -6.0
		add_child(p)
		_players.append(p)

	_music_player = AudioStreamPlayer.new()
	_music_player.volume_db = -16.0
	add_child(_music_player)

	_build_sounds()
	_music_player.stream = _build_music()
	if music_on:
		_music_player.play()


func play(sound: String, variance := 0.05) -> void:
	if not sfx_on:
		return
	if not _sounds.has(sound):
		return
	if _players.is_empty():
		return
	var p: AudioStreamPlayer = _players[_next_voice]
	_next_voice = (_next_voice + 1) % _players.size()
	p.stream = _sounds[sound]
	p.pitch_scale = 1.0 + randf_range(-variance, variance)
	p.play()


func set_sfx_enabled(enabled: bool) -> void:
	sfx_on = enabled
	SaveData.sfx_on = enabled
	SaveData.save()


func set_music_enabled(enabled: bool) -> void:
	music_on = enabled
	SaveData.music_on = enabled
	if enabled:
		if not _music_player.playing:
			_music_player.play()
	else:
		_music_player.stop()
	SaveData.save()


# ------------------------------------------------------------- synthesis ----
func _build_sounds() -> void:
	# shoot: short descending zap
	_sounds["shoot"] = _make(880.0, 380.0, 0.11, 0.30, 0, 0.15, 2.2)
	# hit: noisy tick
	_sounds["hit"] = _make(320.0, 180.0, 0.07, 0.34, 3, 0.55, 3.0)
	# kill: low thud
	_sounds["kill"] = _make(210.0, 70.0, 0.20, 0.30, 1, 0.20, 3.0)
	# xp: bright blip
	_sounds["xp"] = _make(900.0, 1350.0, 0.07, 0.16, 0, 0.0, 3.5)
	# upgrade: rising three note chord
	_sounds["upgrade"] = _make(523.25, 1046.5, 0.42, 0.26, 3, 0.0, 1.4)
	# level up sting
	_sounds["levelup"] = _make(392.0, 1567.98, 0.55, 0.24, 3, 0.0, 1.2)
	# player hurt
	_sounds["hurt"] = _make(180.0, 60.0, 0.26, 0.36, 2, 0.35, 2.4)
	# death
	_sounds["death"] = _make(320.0, 40.0, 1.10, 0.40, 2, 0.10, 1.6)
	# victory
	_sounds["win"] = _make(523.25, 2093.0, 1.20, 0.32, 3, 0.0, 0.9)
	# boss warning
	_sounds["warn"] = _make(120.0, 220.0, 0.55, 0.34, 2, 0.10, 1.0)
	# boss blast
	_sounds["blast"] = _make(160.0, 40.0, 0.45, 0.40, 3, 0.60, 2.0)
	# ui click
	_sounds["click"] = _make(700.0, 500.0, 0.05, 0.16, 1, 0.0, 3.0)


## shape: 0 sine, 1 square, 2 saw, 3 bell mix
func _make(f0: float, f1: float, dur: float, vol: float, shape: int, noise: float, decay: float) -> AudioStreamWAV:
	var count := int(MIX_RATE * dur)
	var data := PackedByteArray()
	data.resize(count * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 9137
	var phase := 0.0
	for i in count:
		var t := float(i) / float(count)
		var f: float = lerpf(f0, f1, t)
		phase += TAU * f / MIX_RATE
		var v := 0.0
		match shape:
			0:
				v = sin(phase)
			1:
				v = 1.0 if sin(phase) >= 0.0 else -1.0
			2:
				v = 2.0 * fmod(phase / TAU, 1.0) - 1.0
			_:
				v = sin(phase) * 0.6 + sin(phase * 2.01) * 0.28 + sin(phase * 3.03) * 0.12
		if noise > 0.0:
			v = lerpf(v, rng.randf_range(-1.0, 1.0), noise)
		var env: float = pow(1.0 - t, decay)
		env *= minf(1.0, float(i) / 64.0)
		data.encode_s16(i * 2, int(clampf(v * env * vol, -1.0, 1.0) * 32000.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = MIX_RATE
	stream.stereo = false
	stream.data = data
	return stream


func _build_music() -> AudioStreamWAV:
	# A slow 8 second loop: drone pad, bass pulse and a sparse lead.
	var dur := 8.0
	var count := int(MIX_RATE * dur)
	var data := PackedByteArray()
	data.resize(count * 2)
	var bass_notes := [55.0, 55.0, 43.65, 49.0]
	var lead_notes := [440.0, 523.25, 587.33, 523.25, 440.0, 392.0, 349.23, 392.0]
	for i in count:
		var t := float(i) / MIX_RATE
		var v := 0.0

		# drone pad
		v += 0.10 * sin(TAU * 55.0 * t) * (0.75 + 0.25 * sin(TAU * t / dur))
		v += 0.05 * sin(TAU * 82.41 * t)
		v += 0.03 * sin(TAU * 110.0 * t + 1.2)

		# bass: one note every 2 seconds
		var bp := 2.0
		var b_idx := int(t / bp) % bass_notes.size()
		var b_local: float = fmod(t, bp)
		v += 0.12 * sin(TAU * bass_notes[b_idx] * t) * exp(-b_local * 2.4)

		# lead: one pluck per second
		var lp := 1.0
		var l_idx := int(t / lp) % lead_notes.size()
		var l_local: float = fmod(t, lp)
		v += 0.05 * sin(TAU * lead_notes[l_idx] * t) * exp(-l_local * 7.0)

		data.encode_s16(i * 2, int(clampf(v, -1.0, 1.0) * 30000.0))

	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = MIX_RATE
	stream.stereo = false
	stream.data = data
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_begin = 0
	stream.loop_end = count
	return stream
