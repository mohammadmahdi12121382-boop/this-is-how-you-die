extends CanvasLayer
class_name GameOverScreen
## End of run screen: death or victory, with stats and restart.

signal restart_pressed
signal menu_pressed

var _root: Control
var _title: Label
var _subtitle: Label
var _stats: VBoxContainer


func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS

	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)

	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.01, 0.02, 0.9)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.add_child(dim)

	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UIStyle.box(UIStyle.PANEL, 16, Color("3a2f52"), 2))
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.custom_minimum_size = Vector2(520, 480)
	panel.position = -Vector2(260, 240)
	_root.add_child(panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 36)
	margin.add_theme_constant_override("margin_right", 36)
	margin.add_theme_constant_override("margin_top", 28)
	margin.add_theme_constant_override("margin_bottom", 28)
	panel.add_child(margin)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	margin.add_child(vb)

	_title = UIStyle.label("YOU DIED", 52, UIStyle.ACCENT)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(_title)

	_subtitle = UIStyle.label("", 18, UIStyle.MUTED)
	_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(_subtitle)

	var sep := HSeparator.new()
	vb.add_child(sep)

	_stats = VBoxContainer.new()
	_stats.add_theme_constant_override("separation", 8)
	vb.add_child(_stats)

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 16)
	vb.add_child(spacer)

	var restart := UIStyle.button("START AGAIN", 24)
	restart.custom_minimum_size = Vector2(0, 58)
	restart.pressed.connect(func() -> void:
		Audio.play("click")
		restart_pressed.emit()
	)
	vb.add_child(restart)

	var menu := UIStyle.button("MAIN MENU", 20)
	menu.custom_minimum_size = Vector2(0, 48)
	menu.pressed.connect(func() -> void:
		Audio.play("click")
		menu_pressed.emit()
	)
	vb.add_child(menu)

	visible = false


func show_result(win: bool, run_time: float, kills: int, level: int, score: int, is_record: bool) -> void:
	_title.text = "VICTORY" if win else "YOU DIED"
	_title.add_theme_color_override("font_color", UIStyle.GOLD if win else UIStyle.ACCENT)
	_subtitle.text = "A new record." if is_record else "The dark takes another."

	for child in _stats.get_children():
		child.queue_free()

	var minutes := int(run_time) / 60
	var seconds := int(run_time) % 60
	_add_row("SURVIVED", "%02d:%02d" % [minutes, seconds])
	_add_row("ENEMIES KILLED", str(kills))
	_add_row("FINAL LEVEL", str(level))
	_add_row("SCORE", str(score))
	if is_record:
		_add_row("BEST", "NEW RECORD")

	visible = true


func _add_row(name: String, value: String) -> void:
	var row := HBoxContainer.new()
	var left := UIStyle.label(name, 18, UIStyle.MUTED)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var right := UIStyle.label(value, 18, UIStyle.TEXT)
	right.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(left)
	row.add_child(right)
	_stats.add_child(row)
