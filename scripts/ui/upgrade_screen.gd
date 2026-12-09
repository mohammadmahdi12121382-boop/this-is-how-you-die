extends CanvasLayer
class_name UpgradeScreen
## Pause screen shown on level up. Three cards, pick one.

signal upgrade_chosen(id: String)

var _root: Control
var _cards_box: HBoxContainer
var _cards: Array = []
var _ids: Array = []


func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS

	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)

	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.02, 0.04, 0.86)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.add_child(dim)

	var title := UIStyle.label("LEVEL UP", 54, UIStyle.GOLD)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.anchor_right = 1.0
	title.offset_top = 74.0
	title.offset_bottom = 140.0
	_root.add_child(title)

	var subtitle := UIStyle.label("Choose one gift.   Press 1, 2 or 3.", 20, UIStyle.MUTED)
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.anchor_right = 1.0
	subtitle.offset_top = 142.0
	subtitle.offset_bottom = 170.0
	_root.add_child(subtitle)

	_cards_box = HBoxContainer.new()
	_cards_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_cards_box.add_theme_constant_override("separation", 28)
	_cards_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_cards_box.offset_top = 190.0
	_cards_box.offset_bottom = -40.0
	_root.add_child(_cards_box)

	visible = false


func show_options(options: Array, levels: Dictionary) -> void:
	for card in _cards:
		card.queue_free()
	_cards.clear()
	_ids.clear()

	for i in options.size():
		var upgrade: Dictionary = options[i]
		var id := String(upgrade["id"])
		var current := int(levels.get(id, 0))
		var card := _make_card(upgrade, current, i)
		_cards_box.add_child(card)
		_cards.append(card)
		_ids.append(id)

	visible = true


func hide_screen() -> void:
	visible = false


func _make_card(upgrade: Dictionary, current_level: int, index: int) -> Button:
	var card := Button.new()
	card.custom_minimum_size = Vector2(310, 380)
	card.add_theme_stylebox_override("normal", UIStyle.box(UIStyle.PANEL, 14, Color("3a2f52"), 2))
	card.add_theme_stylebox_override("hover", UIStyle.box(UIStyle.PANEL_HI, 14, UIStyle.GOLD, 3))
	card.add_theme_stylebox_override("pressed", UIStyle.box(Color("2a1230"), 14, UIStyle.GOLD, 3))
	card.add_theme_stylebox_override("focus", UIStyle.box(Color(0, 0, 0, 0), 14, UIStyle.GOLD, 2))
	card.focus_mode = Control.FOCUS_NONE

	var vb := VBoxContainer.new()
	vb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vb.offset_left = 22.0
	vb.offset_right = -22.0
	vb.offset_top = 26.0
	vb.offset_bottom = -26.0
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 14)
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(vb)

	var key := UIStyle.label("[ %d ]" % (index + 1), 16, UIStyle.MUTED)
	key.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	key.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(key)

	var title := UIStyle.label(String(upgrade["title"]), 30, UIStyle.GOLD)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(title)

	var desc := UIStyle.label(String(upgrade["desc"]), 18, UIStyle.TEXT)
	desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.custom_minimum_size = Vector2(260, 70)
	desc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(desc)

	var amount := UIStyle.label(String(upgrade["amount"]), 22, UIStyle.GREEN)
	amount.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	amount.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(amount)

	var level_text := "LEVEL %d / %d" % [current_level, Config.UPGRADE_MAX_LEVEL]
	var lvl := UIStyle.label(level_text, 16, UIStyle.MUTED)
	lvl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lvl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(lvl)

	var id := String(upgrade["id"])
	card.pressed.connect(func() -> void: _choose(id))
	return card


func _choose(id: String) -> void:
	if not visible:
		return
	Audio.play("click")
	visible = false
	upgrade_chosen.emit(id)


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var index := -1
		match event.keycode:
			KEY_1:
				index = 0
			KEY_2:
				index = 1
			KEY_3:
				index = 2
		if index >= 0 and index < _ids.size():
			_choose(String(_ids[index]))
			get_viewport().set_input_as_handled()
