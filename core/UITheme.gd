class_name UITheme
extends RefCounted
## Shared widget factories for the UI layer. Presentation only.
##
## Design tokens (casual-game hierarchy, one accent level per button kind):
##   primary   berry fill, thick darker edge, deep shadow that squashes on press
##   secondary white fill, ink border (the default action affordance)
##   gold      coin/reward purchases only (currency, not progression)
##   small     header/meta buttons (back, pause)
##   ghost     tertiary exits (menu/close/back-in-flow): no fill, no shadow
##   danger    destructive only (reset save); fills red when armed
##   chip      equal-width booster/language pills
##   toggle    pressed pill switch for boolean settings
## Radii: 24 buttons / 18 small / 26 chips. Focus ring is gold everywhere.
## Pressed states shrink the shadow instead of shifting content (stable bounds).

const DARK_TEXT: Color = Color(0.16, 0.20, 0.28)
const GOLD: Color = Color(0.92, 0.62, 0.12)
const GOLD_DARK_TEXT: Color = Color(0.30, 0.19, 0.02)
const DANGER: Color = Color(0.75, 0.22, 0.22)
const FOCUS_RING: Color = Color(0.98, 0.72, 0.20)
const BORDER_INK: Color = Color(0.16, 0.20, 0.28, 0.55)
const DISABLED_BG: Color = Color(0.84, 0.85, 0.88)
const DISABLED_TEXT: Color = Color(0.42, 0.45, 0.52)

const RADIUS_BUTTON: int = 24
const RADIUS_SMALL: int = 18
const RADIUS_CHIP: int = 26
const RADIUS_PANEL: int = 28


static func panel_style(bg: Color = Color(1, 1, 1, 0.95), radius: int = RADIUS_PANEL) -> StyleBoxFlat:
	return _flat(bg, radius, 1, Color(0.10, 0.12, 0.18, 0.10), 10, Vector2(0, 4))


static func flat_style(bg: Color, radius: int, border_width: int = 0, border_color: Color = Color(0, 0, 0, 0)) -> StyleBoxFlat:
	return _flat(bg, radius, border_width, border_color, 0, Vector2.ZERO)


# --------------------------------------------------------------------- paint

static func _paint(b: Button, normal: Color, hover: Color, pressed: Color, border_w: int, border_col: Color, font_col: Color, font_size: int, radius: int, shadow_col: Color, shadow: bool = true) -> void:
	var sh_n: int = 8 if shadow else 0
	var sh_h: int = 10 if shadow else 0
	var sh_p: int = 3 if shadow else 0
	b.add_theme_stylebox_override("normal", _flat(normal, radius, border_w, border_col, sh_n, Vector2(0, 3), shadow_col))
	b.add_theme_stylebox_override("hover", _flat(hover, radius, border_w, border_col, sh_h, Vector2(0, 4), shadow_col))
	b.add_theme_stylebox_override("pressed", _flat(pressed, radius, border_w, border_col, sh_p, Vector2(0, 1), shadow_col))
	b.add_theme_stylebox_override("focus", _flat(hover, radius, 3, FOCUS_RING, sh_n, Vector2(0, 3), shadow_col))
	b.add_theme_stylebox_override("disabled", _flat(DISABLED_BG, radius, border_w, border_col, 0, Vector2.ZERO))
	b.add_theme_color_override("font_color", font_col)
	b.add_theme_color_override("font_hover_color", font_col)
	b.add_theme_color_override("font_pressed_color", font_col)
	b.add_theme_color_override("font_focus_color", font_col)
	b.add_theme_color_override("font_disabled_color", DISABLED_TEXT)
	b.add_theme_font_size_override("font_size", font_size)


static func paint_primary(b: Button) -> void:
	var berry: Color = PourColorPalette.color_of("berry")
	_paint(b, berry.darkened(0.10), berry.darkened(0.04), berry.darkened(0.20), 3, berry.darkened(0.24), Color.WHITE, 27, RADIUS_BUTTON, Color(0.42, 0.07, 0.16, 0.38))


static func paint_secondary(b: Button) -> void:
	_paint(b, Color(1, 1, 1, 0.98), Color(0.93, 0.95, 1.0), Color(0.87, 0.90, 0.97), 3, BORDER_INK, DARK_TEXT, 23, RADIUS_BUTTON, Color(0.10, 0.12, 0.18, 0.13))


static func paint_small(b: Button) -> void:
	_paint(b, Color(1, 1, 1, 0.98), Color(0.93, 0.95, 1.0), Color(0.87, 0.90, 0.97), 2, BORDER_INK, DARK_TEXT, 20, RADIUS_SMALL, Color(0.10, 0.12, 0.18, 0.13))


static func paint_chip(b: Button) -> void:
	_paint(b, Color(1, 1, 1, 0.98), Color(0.93, 0.95, 1.0), Color(0.87, 0.90, 0.97), 2, BORDER_INK, DARK_TEXT, 21, RADIUS_CHIP, Color(0.10, 0.12, 0.18, 0.13))


static func paint_gold(b: Button) -> void:
	_paint(b, GOLD, GOLD.lightened(0.06), GOLD.darkened(0.10), 3, GOLD.darkened(0.28), GOLD_DARK_TEXT, 24, RADIUS_BUTTON, Color(0.45, 0.30, 0.04, 0.35))


static func paint_ghost(b: Button, dark: bool = false) -> void:
	if dark:
		_paint(b, Color(1, 1, 1, 0.0), Color(1, 1, 1, 0.12), Color(1, 1, 1, 0.20), 0, Color(0, 0, 0, 0), Color(0.92, 0.94, 1.0), 20, RADIUS_SMALL, Color(0, 0, 0, 0), false)
	else:
		_paint(b, Color(0.16, 0.20, 0.28, 0.0), Color(0.16, 0.20, 0.28, 0.07), Color(0.16, 0.20, 0.28, 0.14), 0, Color(0, 0, 0, 0), DARK_TEXT.lightened(0.15), 20, RADIUS_SMALL, Color(0, 0, 0, 0), false)


static func paint_danger(b: Button, armed: bool = false) -> void:
	if armed:
		_paint(b, DANGER, DANGER.darkened(0.06), DANGER.darkened(0.14), 3, DANGER.darkened(0.25), Color.WHITE, 23, RADIUS_BUTTON, Color(0.42, 0.10, 0.10, 0.35))
	else:
		_paint(b, Color(1, 1, 1, 0.98), Color(1.0, 0.94, 0.94), Color(1.0, 0.89, 0.89), 3, DANGER, DANGER.darkened(0.08), 23, RADIUS_BUTTON, Color(0.42, 0.10, 0.10, 0.18))


static func paint_toggle(b: Button) -> void:
	var berry: Color = PourColorPalette.color_of("berry")
	_paint(b, Color(1, 1, 1, 0.98), Color(0.93, 0.95, 1.0), berry.darkened(0.08), 2, BORDER_INK, DARK_TEXT, 22, RADIUS_SMALL, Color(0.10, 0.12, 0.18, 0.13))
	b.add_theme_color_override("font_pressed_color", Color.WHITE)
	b.add_theme_color_override("font_hover_color", DARK_TEXT)


## Selected chip/language state: berry fill when active, small style otherwise.
static func paint_selected(b: Button, selected: bool) -> void:
	if selected:
		paint_primary(b)
	else:
		paint_small(b)


# ----------------------------------------------------------------- factories

static func _make(text: String, height: float) -> Button:
	var b: Button = Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, height)
	return b


static func primary_button(text: String) -> Button:
	var b: Button = _make(text, 68.0)
	paint_primary(b)
	return b


static func secondary_button(text: String) -> Button:
	var b: Button = _make(text, 62.0)
	paint_secondary(b)
	return b


static func small_button(text: String) -> Button:
	var b: Button = _make(text, 52.0)
	paint_small(b)
	return b


static func gold_button(text: String) -> Button:
	var b: Button = _make(text, 60.0)
	paint_gold(b)
	return b


static func ghost_button(text: String, dark: bool = false) -> Button:
	var b: Button = _make(text, 52.0)
	paint_ghost(b, dark)
	return b


static func danger_button(text: String) -> Button:
	var b: Button = _make(text, 60.0)
	paint_danger(b, false)
	return b


static func chip_button(text: String) -> Button:
	var b: Button = _make(text, 56.0)
	paint_chip(b)
	return b


static func toggle_button() -> Button:
	var b: Button = _make("✓", 48.0)
	b.custom_minimum_size = Vector2(96.0, 48.0)
	b.toggle_mode = true
	paint_toggle(b)
	return b


# -------------------------------------------------------------- screen parts

## Standard screen header: back button, truly centered title (symmetric
## trailing slot), optional trailing control (e.g. coins pill) at same width.
static func screen_header(back_text: String, title_text: String, trailing: Control = null) -> Dictionary:
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 12)
	var back: Button = small_button(back_text)
	back.custom_minimum_size = Vector2(118.0, 52.0)
	header.add_child(back)
	var title: Label = title_label(title_text)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	header.add_child(title)
	if trailing != null:
		trailing.custom_minimum_size.x = maxf(trailing.custom_minimum_size.x, 118.0)
		header.add_child(trailing)
	else:
		var sp := Control.new()
		sp.custom_minimum_size = Vector2(118.0, 52.0)
		sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
		header.add_child(sp)
	return {"header": header, "back": back, "title": title}


static func coins_pill(text: String, dark: bool = false) -> PanelContainer:
	var p := PanelContainer.new()
	p.custom_minimum_size = Vector2(118.0, 48.0)
	var bg: Color = Color(1, 1, 1, 0.10) if dark else Color(1.0, 0.95, 0.85)
	var border: Color = Color(GOLD, 0.85) if dark else GOLD.darkened(0.15)
	var fg: Color = Color(1.0, 0.82, 0.40) if dark else Color(0.55, 0.36, 0.04)
	p.add_theme_stylebox_override("panel", _flat(bg, RADIUS_SMALL, 2, border, 0, Vector2.ZERO))
	var lab: Label = label(text, 21, fg)
	lab.name = "CoinsText"
	lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lab.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	p.add_child(lab)
	return p


static func set_coins_pill(p: PanelContainer, text: String) -> void:
	if p == null:
		return
	var lab: Label = p.find_child("CoinsText", true, false) as Label
	if lab != null:
		lab.text = text


# -------------------------------------------------------------------- labels

static func label(text: String, size: int = 24, color: Color = Color(0.16, 0.20, 0.28)) -> Label:
	var l: Label = Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l


static func title_label(text: String) -> Label:
	return label(text, 44, DARK_TEXT)


static func _flat(bg: Color, radius: int, border_width: int, border_color: Color, shadow_size: int = 8, shadow_offset: Vector2 = Vector2(0, 3), shadow_color: Color = Color(0.10, 0.12, 0.18, 0.14)) -> StyleBoxFlat:
	var s: StyleBoxFlat = StyleBoxFlat.new()
	s.bg_color = bg
	s.set_corner_radius_all(radius)
	if border_width > 0:
		s.set_border_width_all(border_width)
		s.border_color = border_color
	if shadow_size > 0:
		s.shadow_color = shadow_color
		s.shadow_size = shadow_size
		s.shadow_offset = shadow_offset
	s.content_margin_left = 16.0
	s.content_margin_right = 16.0
	s.content_margin_top = 8.0
	s.content_margin_bottom = 8.0
	return s
