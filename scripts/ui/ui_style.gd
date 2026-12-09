extends RefCounted
class_name UIStyle
## Shared colours and small factory helpers so every screen looks the same.

const BG := Color("07070c")
const PANEL := Color("12121f")
const PANEL_HI := Color("1e1e33")
const ACCENT := Color("d1382f")
const ACCENT_DARK := Color("6d1b18")
const GOLD := Color("e9c46a")
const TEXT := Color("ece9f4")
const MUTED := Color("8d89a8")
const GREEN := Color("5ad48a")
const BLUE := Color("4aa8e0")
const PURPLE := Color("7a4bb8")


static func box(color: Color, radius := 10, border_color := Color.TRANSPARENT, border := 0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.corner_radius_top_left = radius
	sb.corner_radius_top_right = radius
	sb.corner_radius_bottom_left = radius
	sb.corner_radius_bottom_right = radius
	if border > 0:
		sb.border_color = border_color
		sb.set_border_width_all(border)
	return sb


static func label(text: String, size := 20, color := TEXT) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l


static func button(text: String, size := 22) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", size)
	b.add_theme_color_override("font_color", TEXT)
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	b.add_theme_color_override("font_pressed_color", GOLD)
	b.add_theme_stylebox_override("normal", box(PANEL_HI, 10, ACCENT_DARK, 2))
	b.add_theme_stylebox_override("hover", box(Color("2a2a46"), 10, ACCENT, 2))
	b.add_theme_stylebox_override("pressed", box(Color("3a1414"), 10, GOLD, 2))
	b.add_theme_stylebox_override("focus", box(Color(0, 0, 0, 0), 10, GOLD, 2))
	b.add_theme_stylebox_override("disabled", box(Color("15151f"), 10, Color("2a2a3a"), 2))
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	return b


static func progress_bar(fill: Color) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.add_theme_stylebox_override("background", box(Color("14141f"), 6, Color("26263a"), 1))
	var fill_box := box(fill, 6)
	bar.add_theme_stylebox_override("fill", fill_box)
	return bar
