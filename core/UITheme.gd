class_name UITheme
extends RefCounted
## Shared widget factories for the UI layer. Presentation only.

const DARK_TEXT: Color = Color(0.16, 0.20, 0.28)


static func panel_style(bg: Color = Color(1, 1, 1, 0.95), radius: int = 24) -> StyleBoxFlat:
	return _flat(bg, radius, 1, Color(0.10, 0.12, 0.18, 0.10))


static func primary_button(text: String) -> Button:
	var berry: Color = PourColorPalette.color_of("berry")
	var b: Button = Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 64)
	b.add_theme_stylebox_override("normal", _flat(berry.darkened(0.10), 18, 0, Color(0, 0, 0, 0)))
	b.add_theme_stylebox_override("hover", _flat(berry.darkened(0.04), 18, 0, Color(0, 0, 0, 0)))
	b.add_theme_stylebox_override("pressed", _flat(berry.darkened(0.18), 18, 0, Color(0, 0, 0, 0)))
	b.add_theme_stylebox_override("focus", _flat(berry.darkened(0.04), 18, 2, Color(1, 1, 1, 0.85)))
	b.add_theme_stylebox_override("disabled", _flat(Color(0.75, 0.76, 0.80), 18, 0, Color(0, 0, 0, 0)))
	b.add_theme_color_override("font_color", Color.WHITE)
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	b.add_theme_color_override("font_pressed_color", Color.WHITE)
	b.add_theme_font_size_override("font_size", 26)
	return b


static func secondary_button(text: String) -> Button:
	var b: Button = Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 60)
	var border: Color = Color(0.16, 0.20, 0.28, 0.50)
	b.add_theme_stylebox_override("normal", _flat(Color(1, 1, 1, 0.95), 18, 2, border))
	b.add_theme_stylebox_override("hover", _flat(Color(0.94, 0.96, 0.99), 18, 2, border))
	b.add_theme_stylebox_override("pressed", _flat(Color(0.88, 0.91, 0.95), 18, 2, border))
	b.add_theme_stylebox_override("focus", _flat(Color(1, 1, 1, 0.95), 18, 3, Color(0.82, 0.22, 0.38, 0.85)))
	b.add_theme_stylebox_override("disabled", _flat(Color(0.92, 0.93, 0.95), 18, 2, border))
	b.add_theme_color_override("font_color", DARK_TEXT)
	b.add_theme_color_override("font_hover_color", DARK_TEXT.darkened(0.15))
	b.add_theme_color_override("font_pressed_color", DARK_TEXT)
	b.add_theme_color_override("font_disabled_color", Color(0.55, 0.58, 0.62))
	b.add_theme_color_override("font_focus_color", DARK_TEXT)
	b.add_theme_font_size_override("font_size", 22)
	return b


static func small_button(text: String) -> Button:
	var b: Button = Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 52)
	var border: Color = Color(0.16, 0.20, 0.28, 0.50)
	b.add_theme_stylebox_override("normal", _flat(Color(1, 1, 1, 0.95), 14, 2, border))
	b.add_theme_stylebox_override("hover", _flat(Color(0.94, 0.96, 0.99), 14, 2, border))
	b.add_theme_stylebox_override("pressed", _flat(Color(0.88, 0.91, 0.95), 14, 2, border))
	b.add_theme_stylebox_override("focus", _flat(Color(1, 1, 1, 0.95), 14, 3, Color(0.82, 0.22, 0.38, 0.85)))
	b.add_theme_stylebox_override("disabled", _flat(Color(0.92, 0.93, 0.95), 14, 2, border))
	b.add_theme_color_override("font_color", DARK_TEXT)
	b.add_theme_color_override("font_hover_color", DARK_TEXT.darkened(0.15))
	b.add_theme_color_override("font_pressed_color", DARK_TEXT)
	b.add_theme_color_override("font_disabled_color", Color(0.55, 0.58, 0.62))
	b.add_theme_color_override("font_focus_color", DARK_TEXT)
	b.add_theme_font_size_override("font_size", 18)
	return b


static func label(text: String, size: int = 24, color: Color = Color(0.16, 0.20, 0.28)) -> Label:
	var l: Label = Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l


static func title_label(text: String) -> Label:
	return label(text, 44, DARK_TEXT)


static func _flat(bg: Color, radius: int, border_width: int, border_color: Color) -> StyleBoxFlat:
	var s: StyleBoxFlat = StyleBoxFlat.new()
	s.bg_color = bg
	s.set_corner_radius_all(radius)
	if border_width > 0:
		s.set_border_width_all(border_width)
		s.border_color = border_color
	s.shadow_color = Color(0.10, 0.12, 0.18, 0.14)
	s.shadow_size = 8
	s.shadow_offset = Vector2(0, 3)
	s.content_margin_left = 16.0
	s.content_margin_right = 16.0
	s.content_margin_top = 8.0
	s.content_margin_bottom = 8.0
	return s
