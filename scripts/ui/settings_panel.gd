extends Control
class_name SettingsPanel
## Simple settings overlay: music and sound toggles.

signal closed

var _music_button: Button
var _sfx_button: Button


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false

	var dim := ColorRect.new()
	dim.color = Color(0.0, 0.0, 0.0, 0.78)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UIStyle.box(UIStyle.PANEL, 16, Color("3a2f52"), 2))
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.custom_minimum_size = Vector2(460, 360)
	panel.position = Vector2(-230, -180)
	add_child(panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 32)
	margin.add_theme_constant_override("margin_right", 32)
	margin.add_theme_constant_override("margin_top", 26)
	margin.add_theme_constant_override("margin_bottom", 26)
	panel.add_child(margin)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 18)
	margin.add_child(vb)

	var title := UIStyle.label("SETTINGS", 40, UIStyle.TEXT)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(title)

	_music_button = UIStyle.button("", 22)
	_music_button.custom_minimum_size = Vector2(0, 58)
	_music_button.pressed.connect(_toggle_music)
	vb.add_child(_music_button)

	_sfx_button = UIStyle.button("", 22)
	_sfx_button.custom_minimum_size = Vector2(0, 58)
	_sfx_button.pressed.connect(_toggle_sfx)
	vb.add_child(_sfx_button)

	var back := UIStyle.button("BACK", 22)
	back.custom_minimum_size = Vector2(0, 58)
	back.pressed.connect(func() -> void:
		Audio.play("click")
		visible = false
		closed.emit()
	)
	vb.add_child(back)

	_refresh()


func open() -> void:
	_refresh()
	visible = true


func _refresh() -> void:
	_music_button.text = "MUSIC:  %s" % ("ON" if Audio.music_on else "OFF")
	_sfx_button.text = "SOUND:  %s" % ("ON" if Audio.sfx_on else "OFF")


func _toggle_music() -> void:
	Audio.set_music_enabled(not Audio.music_on)
	Audio.play("click")
	_refresh()


func _toggle_sfx() -> void:
	Audio.set_sfx_enabled(not Audio.sfx_on)
	Audio.play("click")
	_refresh()
