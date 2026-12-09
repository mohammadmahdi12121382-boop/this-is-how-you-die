extends CanvasLayer
class_name HUD
## In-game readouts: health, experience, level, timer, kills and boss health.

var game: Game

var _hp_bar: ProgressBar
var _hp_label: Label
var _xp_bar: ProgressBar
var _level_label: Label
var _timer_label: Label
var _kills_label: Label
var _boss_box: Control
var _boss_bar: ProgressBar
var _boss_name: Label
var _hurt_overlay: ColorRect
var _hurt_alpha := 0.0


func _ready() -> void:
	layer = 5

	var root := Control.new()
	root.name = "HUDRoot"
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	# ---- health ----
	_hp_label = UIStyle.label("HEALTH", 16, UIStyle.MUTED)
	_hp_label.position = Vector2(26, 14)
	_hp_label.size = Vector2(320, 20)
	root.add_child(_hp_label)

	_hp_bar = UIStyle.progress_bar(UIStyle.ACCENT)
	_hp_bar.position = Vector2(26, 36)
	_hp_bar.size = Vector2(322, 20)
	_hp_bar.max_value = 100.0
	_hp_bar.value = 100.0
	root.add_child(_hp_bar)

	# ---- experience ----
	_xp_bar = UIStyle.progress_bar(UIStyle.GOLD)
	_xp_bar.position = Vector2(26, 62)
	_xp_bar.size = Vector2(322, 10)
	_xp_bar.max_value = 100.0
	root.add_child(_xp_bar)

	_level_label = UIStyle.label("LV 1", 18, UIStyle.GOLD)
	_level_label.position = Vector2(358, 50)
	_level_label.size = Vector2(130, 26)
	root.add_child(_level_label)

	# ---- timer ----
	_timer_label = UIStyle.label("00:00", 34, UIStyle.TEXT)
	_timer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_timer_label.anchor_left = 0.5
	_timer_label.anchor_right = 0.5
	_timer_label.offset_left = -110.0
	_timer_label.offset_right = 110.0
	_timer_label.offset_top = 10.0
	_timer_label.offset_bottom = 56.0
	root.add_child(_timer_label)

	# ---- kills ----
	_kills_label = UIStyle.label("KILLS  0", 20, UIStyle.TEXT)
	_kills_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_kills_label.anchor_left = 1.0
	_kills_label.anchor_right = 1.0
	_kills_label.offset_left = -300.0
	_kills_label.offset_right = -26.0
	_kills_label.offset_top = 18.0
	_kills_label.offset_bottom = 46.0
	root.add_child(_kills_label)

	# ---- boss health ----
	_boss_box = Control.new()
	_boss_box.anchor_left = 0.5
	_boss_box.anchor_right = 0.5
	_boss_box.offset_left = -280.0
	_boss_box.offset_right = 280.0
	_boss_box.offset_top = 66.0
	_boss_box.offset_bottom = 112.0
	_boss_box.visible = false
	_boss_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_boss_box)

	_boss_name = UIStyle.label("BOSS", 18, Color("ff8a6a"))
	_boss_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_name.position = Vector2(0, 0)
	_boss_name.size = Vector2(560, 24)
	_boss_box.add_child(_boss_name)

	_boss_bar = UIStyle.progress_bar(Color("e0602b"))
	_boss_bar.position = Vector2(0, 24)
	_boss_bar.size = Vector2(560, 16)
	_boss_bar.max_value = 100.0
	_boss_box.add_child(_boss_bar)

	# ---- red flash when hurt ----
	_hurt_overlay = ColorRect.new()
	_hurt_overlay.color = Color(0.75, 0.05, 0.05, 0.0)
	_hurt_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_hurt_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_hurt_overlay)

	# ---- touch controls ----
	var joystick := VirtualJoystick.new()
	joystick.name = "Joystick"
	root.add_child(joystick)


func flash_hurt() -> void:
	_hurt_alpha = 0.5


func _process(delta: float) -> void:
	if game == null or game.player == null:
		return
	var p: Player = game.player

	_hp_bar.max_value = maxf(1.0, p.max_health)
	_hp_bar.value = p.health
	_hp_label.text = "HEALTH  %d / %d" % [int(ceil(p.health)), int(p.max_health)]

	var needed: int = Config.xp_to_next(p.level)
	_xp_bar.max_value = maxf(1.0, float(needed))
	_xp_bar.value = p.xp
	_level_label.text = "LV %d" % p.level

	var t: int = int(game.elapsed)
	_timer_label.text = "%02d:%02d" % [t / 60, t % 60]
	_kills_label.text = "KILLS  %d" % game.kills

	var boss: Enemy = game.current_boss()
	if boss != null:
		_boss_box.visible = true
		_boss_name.text = boss.display_name
		_boss_bar.max_value = maxf(1.0, boss.max_hp)
		_boss_bar.value = boss.hp
	else:
		_boss_box.visible = false

	_hurt_alpha = maxf(0.0, _hurt_alpha - delta * 1.8)
	var health_ratio: float = clampf(p.health / maxf(1.0, p.max_health), 0.0, 1.0)
	var low: float = 0.0
	if health_ratio < 0.3:
		low = (0.3 - health_ratio) * 0.5
	_hurt_overlay.color = Color(0.72, 0.05, 0.05, clampf(_hurt_alpha * 0.45 + low * 0.25, 0.0, 0.55))
