extends Control
class_name MainMenu
## Title screen: start, settings and the best record.

signal start_pressed

var _settings: SettingsPanel
var _update_button: Button
var _update_label: Label
var _update_ready := false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	process_mode = Node.PROCESS_MODE_ALWAYS

	var bg := ColorRect.new()
	bg.color = UIStyle.BG
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var glow := ColorRect.new()
	glow.color = Color(0.55, 0.10, 0.08, 0.16)
	glow.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	glow.offset_bottom = 240.0
	add_child(glow)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 8)
	center.add_child(vb)

	var title_a := UIStyle.label("THUS IS", 60, UIStyle.GOLD)
	title_a.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_a.custom_minimum_size = Vector2(560, 0)
	vb.add_child(title_a)

	var title_b := UIStyle.label("HOW YOU DIE", 60, UIStyle.ACCENT)
	title_b.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_b.custom_minimum_size = Vector2(560, 0)
	vb.add_child(title_b)

	var tagline := UIStyle.label("SURVIVE THE DARK FOR TEN MINUTES", 18, UIStyle.MUTED)
	tagline.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(tagline)

	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 34)
	vb.add_child(gap)

	var start := UIStyle.button("START RUN", 26)
	start.custom_minimum_size = Vector2(380, 66)
	start.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	start.pressed.connect(func() -> void:
		Audio.play("click")
		start_pressed.emit()
	)
	vb.add_child(start)

	var settings := UIStyle.button("SETTINGS", 22)
	settings.custom_minimum_size = Vector2(380, 56)
	settings.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	settings.pressed.connect(func() -> void:
		Audio.play("click")
		_settings.open()
	)
	vb.add_child(settings)

	var gap2 := Control.new()
	gap2.custom_minimum_size = Vector2(0, 26)
	vb.add_child(gap2)

	var record := UIStyle.label(_record_text(), 18, UIStyle.MUTED)
	record.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(record)

	var hint := UIStyle.label("WASD / ARROWS to move.  Aiming and shooting are automatic.", 15, Color(0.55, 0.53, 0.64))
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(hint)

	var gap3 := Control.new()
	gap3.custom_minimum_size = Vector2(0, 14)
	vb.add_child(gap3)

	_update_button = UIStyle.button("CHECK FOR UPDATES", 16)
	_update_button.custom_minimum_size = Vector2(380, 44)
	_update_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_update_button.pressed.connect(_on_update_pressed)
	vb.add_child(_update_button)

	_update_label = UIStyle.label("VERSION %s" % Updater.VERSION, 14, UIStyle.MUTED)
	_update_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(_update_label)

	_settings = SettingsPanel.new()
	add_child(_settings)

	Updater.status_changed.connect(_on_update_status)
	if Updater.last_status != "":
		_on_update_status(Updater.last_status, Updater.update_available)


func _on_update_pressed() -> void:
	Audio.play("click")
	if _update_ready:
		Updater.open_download()
	else:
		Updater.check()


func _on_update_status(text: String, can_download: bool) -> void:
	_update_ready = can_download
	_update_label.text = text
	_update_label.add_theme_color_override("font_color", UIStyle.GREEN if can_download else UIStyle.MUTED)
	_update_button.text = "DOWNLOAD UPDATE" if can_download else "CHECK FOR UPDATES"


func _record_text() -> String:
	if SaveData.best_score <= 0:
		return "NO RECORD YET"
	var minutes := int(SaveData.best_time) / 60
	var seconds := int(SaveData.best_time) % 60
	return "BEST  %d pts   |   %02d:%02d   |   %d kills   |   LV %d" % [
		SaveData.best_score, minutes, seconds, SaveData.best_kills, SaveData.best_level
	]
