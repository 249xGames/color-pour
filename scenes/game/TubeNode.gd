class_name TubeNode
extends Control
## One glass tube: draws liquid layers, overflow rim, lock and selection.

signal tapped(index: int)

var tube_id: String = ""
var tube_index: int = -1
var capacity: int = 4
var skin: String = "default"
var tube_theme: String = TubeTheme.DEFAULT_KEY
var display_layers: Array[String] = []
var is_selected: bool = false
var is_locked_now: bool = false
var has_overflow: bool = false
var wave_phase: float = 0.0

var _lift_px: float = 0.0
var _base_position: Vector2 = Vector2.ZERO
var _last_tap_msec: int = 0
var _glass_style: StyleBoxFlat = null
var _glass_skin: String = ""
var _selection_style: StyleBoxFlat = null
var _selection_skin: String = ""
var _layer_styles: Dictionary = {}
var _lift_tween: Tween = null
var _shake_tween: Tween = null
var _intro_tween: Tween = null
var _bounce_tween: Tween = null
var _tilt_tween: Tween = null
var _pour_activity: float = 0.0
var _crater: float = 0.0
var _rise_kick: float = 0.0
var _surface_tween: Tween = null
var _pour_tween: Tween = null
var _reduced_motion: bool = false


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	custom_minimum_size = Vector2(90.0, 260.0)


func _ready() -> void:
	_reduced_motion = _read_reduced_motion()
	resized.connect(_on_resized)
	_update_pivot()


func setup(p_id: String, p_index: int, cap: int, p_skin: String) -> void:
	tube_id = p_id
	tube_index = p_index
	capacity = maxi(1, cap)
	skin = p_skin
	_reduced_motion = _read_reduced_motion()
	_update_pivot()
	queue_redraw()


func refresh_from_state(t: TubeState, locked: bool) -> void:
	tube_id = t.id
	display_layers.clear()
	display_layers.append_array(t.layers)
	has_overflow = t.size() > capacity
	is_locked_now = locked
	queue_redraw()


func set_display(arr: Array) -> void:
	var grew: bool = arr.size() > display_layers.size()
	display_layers.clear()
	for v in arr:
		display_layers.append(str(v))
	has_overflow = display_layers.size() > capacity
	if grew:
		_kick_surface(5.0, 0.22)
	queue_redraw()


## The surface springs up and settles when a unit lands, instead of snapping.
func _kick_surface(amount: float, secs: float) -> void:
	if _surface_tween != null and _surface_tween.is_valid():
		_surface_tween.kill()
	_rise_kick = amount
	_surface_tween = create_tween()
	_surface_tween.tween_method(_set_rise_kick, amount, 0.0, secs) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func _set_rise_kick(v: float) -> void:
	_rise_kick = v
	queue_redraw()


## A stream landing here: the surface dips into a crater that closes again.
func splash(strength: float = 1.0) -> void:
	_crater = 12.0 * clampf(strength, 0.2, 1.6)
	var tw: Tween = create_tween()
	tw.tween_method(_set_crater, _crater, 0.0, 0.30).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func _set_crater(v: float) -> void:
	_crater = v
	queue_redraw()


func set_selected(on: bool) -> void:
	is_selected = on
	if _lift_tween != null and _lift_tween.is_valid():
		_lift_tween.kill()
	_lift_tween = create_tween()
	var target: float = -14.0 if on else 0.0
	_lift_tween.tween_method(_set_lift, _lift_px, target, 0.01 if _reduced_motion else 0.15)
	queue_redraw()


func shake() -> void:
	if _reduced_motion:
		return
	_base_position = position
	pivot_offset = _center_pivot()
	if _shake_tween != null and _shake_tween.is_valid():
		_shake_tween.kill()
	_shake_tween = create_tween()
	_shake_tween.tween_property(self, "position:x", _base_position.x + 8.0, 0.05)
	_shake_tween.tween_property(self, "position:x", _base_position.x - 8.0, 0.06)
	_shake_tween.tween_property(self, "position:x", _base_position.x + 5.0, 0.06)
	_shake_tween.tween_property(self, "position:x", _base_position.x, 0.06)


func bounce(delay: float = 0.0) -> void:
	if _reduced_motion:
		return
	pivot_offset = _bottom_pivot()
	if _bounce_tween != null and _bounce_tween.is_valid():
		_bounce_tween.kill()
	scale = Vector2.ONE
	_bounce_tween = create_tween()
	if delay > 0.0:
		_bounce_tween.tween_interval(delay)
	_bounce_tween.tween_property(self, "scale", Vector2(1.07, 0.93), 0.08)
	_bounce_tween.tween_property(self, "scale", Vector2(0.98, 1.03), 0.09)
	_bounce_tween.tween_property(self, "scale", Vector2.ONE, 0.14)


func set_tilt(dir: float) -> void:
	pivot_offset = _bottom_pivot()
	if _tilt_tween != null and _tilt_tween.is_valid():
		_tilt_tween.kill()
	_tilt_tween = create_tween()
	var target: float = clampf(dir, -1.0, 1.0) * 0.18
	_tilt_tween.tween_property(self, "rotation", target, 0.01 if _reduced_motion else 0.18)


func _process(delta: float) -> void:
	if _reduced_motion:
		return
	if display_layers.is_empty() and not has_overflow and not is_selected:
		return
	wave_phase += delta * 1.6
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	var pressed_now: bool = false
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			pressed_now = true
	elif event is InputEventScreenTouch:
		var st: InputEventScreenTouch = event as InputEventScreenTouch
		if st.pressed:
			pressed_now = true
	if not pressed_now:
		return
	var now: int = Time.get_ticks_msec()
	if now - _last_tap_msec < 200:
		return
	_last_tap_msec = now
	tapped.emit(tube_index)
	accept_event()


func _draw() -> void:
	var rect_size: Vector2 = size if size.x > 10.0 and size.y > 10.0 else Vector2(90.0, 260.0)
	var theme_p: Dictionary = TubeTheme.params(tube_theme)
	var glass: Rect2 = Rect2(Vector2(6.0, 6.0 + _lift_px), rect_size - Vector2(12.0, 12.0))
	var inset: float = float(theme_p.get("inner_inset", 5.0))
	var inner_top: float = float(theme_p.get("inner_top", 28.0))
	var wall: float = float(theme_p.get("wall", 2.0))
	# The well runs to the glass's own inner bottom, so the lowest layer sits on
	# the base instead of stopping short and leaving a crescent of empty glass.
	var inner: Rect2 = Rect2(
		glass.position.x + inset,
		glass.position.y + inner_top,
		glass.size.x - inset * 2.0,
		glass.size.y - inner_top - wall
	)
	_ensure_styles()
	draw_style_box(_glass_style, glass)
	var rim: float = float(theme_p.get("rim", 0.0))
	if rim > 0.0:
		var rim_rect: Rect2 = Rect2(glass.position.x - 3.0, glass.position.y - rim, glass.size.x + 6.0, rim + 2.0)
		draw_style_box(_glass_style, rim_rect)

	var cap: int = maxi(1, capacity)
	var cell_h: float = inner.size.y / float(cap)
	var inner_bottom: float = inner.position.y + inner.size.y
	if absf(rotation) > 0.5:
		# Tipped for a pour: the liquid sits level with the ground inside the
		# glass and pools at the mouth, instead of filling from the closed end.
		_draw_tipped_liquid(inner, cap)
		_draw_glass_overlay(glass)
		return
	for i in display_layers.size():
		var layer_id: String = display_layers[i]
		var col: Color = PourColorPalette.color_of(layer_id, skin)
		var is_bottom: bool = i == 0
		if i < cap:
			var y: float = inner_bottom - float(i + 1) * cell_h
			var seg: Rect2 = Rect2(inner.position.x, y, inner.size.x, cell_h + 1.0)
			draw_style_box(_style_for(col, is_bottom), seg)
		else:
			var over_col: Color = col.lerp(Color(1.0, 0.35, 0.10), 0.55)
			var oy: float = inner.position.y - 9.0 * float(i - cap + 1)
			var oseg: Rect2 = Rect2(inner.position.x, oy, inner.size.x, 8.0)
			draw_style_box(_style_for(over_col, false), oseg)

	if not display_layers.is_empty():
		var top_i: int = display_layers.size() - 1
		var top_rect: Rect2 = _layer_rect(top_i, inner, cell_h)
		var top_col: Color = PourColorPalette.color_of(display_layers[top_i], skin)
		if top_i >= cap:
			top_col = top_col.lerp(Color(1.0, 0.35, 0.10), 0.55)
		_draw_wave_top(top_rect, top_col.lightened(0.28))
		_draw_meniscus(inner, top_rect, top_col)

	# Glass highlight streak.
	draw_rect(Rect2(glass.position.x + 8.0, glass.position.y + 12.0, 5.0, glass.size.y - 24.0), Color(1.0, 1.0, 1.0, 0.20))
	draw_rect(Rect2(glass.position.x + 15.0, glass.position.y + 12.0, 2.0, glass.size.y - 24.0), Color(1.0, 1.0, 1.0, 0.28))

	if has_overflow:
		var pulse: float = 0.5 + 0.5 * sin(wave_phase * 2.0)
		var rim_col: Color = Color(1.0, 0.38, 0.12, 0.75 + 0.25 * pulse)
		draw_line(
			Vector2(inner.position.x, inner.position.y - 1.0),
			Vector2(inner.position.x + inner.size.x, inner.position.y - 1.0),
			rim_col,
			3.0 + 2.0 * pulse,
			true
		)

	if is_selected:
		draw_style_box(_selection_style_for(), glass.grow(2.0))

	if is_locked_now:
		_draw_lock(glass)


func _layer_rect(i: int, inner: Rect2, cell_h: float) -> Rect2:
	var cap: int = maxi(1, capacity)
	if i < cap:
		var bottom: float = inner.position.y + inner.size.y
		var y: float = bottom - float(i + 1) * cell_h
		return Rect2(inner.position.x, y, inner.size.x, cell_h)
	var oy: float = inner.position.y - 9.0 * float(i - cap + 1)
	return Rect2(inner.position.x, oy, inner.size.x, 8.0)


func _draw_wave_top(r: Rect2, col: Color) -> void:
	if r.size.x <= 4.0:
		return
	var band_h: float = minf(12.0, r.size.y * 0.35)
	var pts: PackedVector2Array = PackedVector2Array()
	pts.append(Vector2(r.position.x, r.position.y + band_h))
	pts.append(Vector2(r.position.x + r.size.x, r.position.y + band_h))
	var steps: int = 12
	for s in range(steps, -1, -1):
		var frac: float = float(s) / float(steps)
		var x: float = r.position.x + frac * r.size.x
		var dip: float = -_crater * exp(-pow((frac - 0.5) * 3.4, 2.0))
		var y_off: float = sin(frac * TAU * 1.5 + wave_phase) * 3.0 * (1.0 + _pour_activity * 1.4)
		pts.append(Vector2(x, r.position.y - _rise_kick + y_off + dip))
	draw_colored_polygon(pts, col)


func _draw_lock(glass: Rect2) -> void:
	var cx: float = glass.position.x + glass.size.x * 0.5
	var cy: float = glass.position.y + 42.0
	var gray: Color = Color(0.32, 0.33, 0.38)
	draw_circle(Vector2(cx, cy - 1.0), 17.0, Color(1.0, 1.0, 1.0, 0.88))
	draw_arc(Vector2(cx, cy - 6.0), 10.0, PI, TAU, 20, gray, 3.5, true)
	var body: Rect2 = Rect2(cx - 13.0, cy - 6.0, 26.0, 21.0)
	draw_style_box(_style_for(gray.darkened(0.15), false), body)
	draw_circle(Vector2(cx, cy + 3.0), 3.2, Color(0.92, 0.92, 0.95))
	draw_rect(Rect2(cx - 1.6, cy + 3.0, 3.2, 6.0), Color(0.92, 0.92, 0.95))


func _ensure_styles() -> void:
	var style_key: String = skin + "|" + TubeTheme.normalize(tube_theme)
	if _glass_style != null and _glass_skin == style_key:
		return
	_glass_style = StyleBoxFlat.new()
	_glass_skin = style_key
	match skin:
		"pastel":
			_glass_style.bg_color = Color(1.0, 1.0, 1.0, 0.24)
			_glass_style.border_color = Color(0.55, 0.55, 0.62, 0.50)
		"neon":
			_glass_style.bg_color = Color(1.0, 0.40, 0.80, 0.10)
			_glass_style.border_color = Color(0.95, 0.35, 0.75, 0.75)
		"crystal":
			_glass_style.bg_color = Color(0.70, 0.88, 1.0, 0.22)
			_glass_style.border_color = Color(0.45, 0.70, 0.95, 0.75)
		_:
			_glass_style.bg_color = Color(1.0, 1.0, 1.0, 0.18)
			_glass_style.border_color = Color(0.35, 0.42, 0.55, 0.55)
	var shape: Dictionary = TubeTheme.params(tube_theme)
	_glass_style.set_border_width_all(int(shape.get("wall", 2)))
	_glass_style.corner_radius_top_left = int(shape.get("corner_top", 18.0))
	_glass_style.corner_radius_top_right = int(shape.get("corner_top", 18.0))
	_glass_style.corner_radius_bottom_left = int(shape.get("corner_bottom", 18.0))
	_glass_style.corner_radius_bottom_right = int(shape.get("corner_bottom", 18.0))


func _selection_style_for() -> StyleBoxFlat:
	if _selection_style != null and _selection_skin == skin:
		return _selection_style
	_selection_skin = skin
	_selection_style = StyleBoxFlat.new()
	_selection_style.bg_color = Color(0.0, 0.0, 0.0, 0.0)
	_selection_style.border_color = PourColorPalette.color_of("berry", skin)
	_selection_style.set_border_width_all(4)
	_selection_style.set_corner_radius_all(20)
	return _selection_style


func _style_for(col: Color, is_bottom: bool) -> StyleBoxFlat:
	var radius: int = 0
	if is_bottom:
		# The liquid follows the glass's own base, not a fixed radius: a rect
		# with the wrong radius either clips the corner or leaves a gap.
		var shape: Dictionary = TubeTheme.params(tube_theme)
		radius = maxi(0, int(float(shape.get("corner_bottom", 18.0)) - float(shape.get("wall", 2.0))))
	var key: String = str(col.to_rgba32()) + ("_b%d" % radius if is_bottom else "_n")
	if _layer_styles.has(key):
		return _layer_styles[key] as StyleBoxFlat
	var s: StyleBoxFlat = StyleBoxFlat.new()
	s.bg_color = col
	s.set_corner_radius_all(0)
	if is_bottom:
		s.corner_radius_bottom_left = radius
		s.corner_radius_bottom_right = radius
	_layer_styles[key] = s
	return s


func set_pouring(on: bool) -> void:
	if _pour_tween != null and _pour_tween.is_valid():
		_pour_tween.kill()
	if _reduced_motion:
		_pour_activity = 0.0
		return
	_pour_tween = create_tween()
	_pour_tween.tween_property(self, "_pour_activity", 1.0 if on else 0.0, 0.18)


func intro_drop(delay: float = 0.0) -> void:
	if _reduced_motion:
		return
	var target: Vector2 = position
	position = target + Vector2(0.0, -46.0)
	modulate.a = 0.0
	_intro_tween = create_tween()
	if delay > 0.0:
		_intro_tween.tween_interval(delay)
	_intro_tween.set_parallel(true)
	_intro_tween.tween_property(self, "position:y", target.y, 0.38).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_intro_tween.tween_property(self, "modulate:a", 1.0, 0.25)


## Layout changes must win over intro/shake tweens still driving position.
func cancel_position_tweens() -> void:
	if _intro_tween != null and _intro_tween.is_valid():
		_intro_tween.kill()
	if _shake_tween != null and _shake_tween.is_valid():
		_shake_tween.kill()
	modulate.a = 1.0


func _read_reduced_motion() -> bool:
	var sm: Node = get_node_or_null("/root/SaveManager")
	if sm != null and sm.has_method("get_setting"):
		return bool(sm.call("get_setting", "reduced_motion", false))
	return false


func _set_lift(v: float) -> void:
	_lift_px = v
	queue_redraw()


func _on_resized() -> void:
	_update_pivot()


func _update_pivot() -> void:
	if absf(rotation) > 0.001:
		pivot_offset = _bottom_pivot()
	else:
		pivot_offset = _center_pivot()


func _center_pivot() -> Vector2:
	var s: Vector2 = size if size.x > 1.0 and size.y > 1.0 else custom_minimum_size
	return s * 0.5


func _bottom_pivot() -> Vector2:
	var s: Vector2 = size if size.x > 1.0 and size.y > 1.0 else custom_minimum_size
	return Vector2(s.x * 0.5, s.y)


## The liquid inside a tipped tube: the glass is rotated, the liquid is not.
## Each layer is the well clipped to a horizontal band, so the surface stays
## level with the ground and the fill pools at the mouth end.
func _draw_tipped_liquid(inner: Rect2, cap: int) -> void:
	if display_layers.is_empty():
		return
	var poly: PackedVector2Array = PackedVector2Array([
		inner.position,
		Vector2(inner.position.x + inner.size.x, inner.position.y),
		inner.position + inner.size,
		Vector2(inner.position.x, inner.position.y + inner.size.y),
	])
	var th: float = rotation
	var lo: float = INF
	var hi: float = -INF
	for p: Vector2 in poly:
		var gy: float = (p - pivot_offset).rotated(th).y
		lo = minf(lo, gy)
		hi = maxf(hi, gy)
	var slab: float = (hi - lo) / float(maxi(1, cap))
	var n: int = mini(display_layers.size(), cap)
	for i: int in range(n):
		var y_top: float = hi - float(i + 1) * slab
		var y_bot: float = hi - float(i) * slab
		var part: PackedVector2Array = _clip_band(poly, th, y_top, y_bot)
		if part.size() >= 3:
			draw_colored_polygon(part, PourColorPalette.color_of(display_layers[i], skin))
	if n > 0:
		var surf: float = hi - float(n) * slab
		var line: PackedVector2Array = _clip_band(poly, th, surf - 1.2, surf + 1.2)
		if line.size() >= 2:
			var sc: Color = PourColorPalette.color_of(display_layers[n - 1], skin).lightened(0.30)
			draw_polyline(line, sc, 2.0, true)


## Clip a polygon to the horizontal band [y_min, y_max] as seen after rotating by
## `th` about the pivot, in the node's own space.
func _clip_band(poly: PackedVector2Array, th: float, y_min: float, y_max: float) -> PackedVector2Array:
	return _clip_half(_clip_half(poly, th, y_min, true), th, y_max, false)


func _clip_half(poly: PackedVector2Array, th: float, bound: float, keep_above: bool) -> PackedVector2Array:
	var out: PackedVector2Array = PackedVector2Array()
	var n: int = poly.size()
	if n == 0:
		return out
	for i: int in range(n):
		var a: Vector2 = poly[i]
		var b: Vector2 = poly[(i + 1) % n]
		var da: float = (a - pivot_offset).rotated(th).y - bound
		var db: float = (b - pivot_offset).rotated(th).y - bound
		var ina: bool = da >= 0.0 if keep_above else da <= 0.0
		var inb: bool = db >= 0.0 if keep_above else db <= 0.0
		if ina:
			out.append(a)
		if ina != inb:
			var t: float = da / (da - db)
			out.append(a.lerp(b, t))
	return out


## A thin brighter line where the liquid meets the glass, so the surface reads as
## a meniscus rather than a cut edge.
func _draw_meniscus(inner: Rect2, top_rect: Rect2, col: Color) -> void:
	if top_rect.size.x <= 4.0:
		return
	var y: float = top_rect.position.y - _rise_kick
	var edge: Color = col.lightened(0.35)
	edge.a = 0.55
	draw_line(Vector2(inner.position.x + 1.0, y + 1.5), Vector2(inner.position.x + 6.0, y - 1.5), edge, 2.0, true)
	draw_line(
		Vector2(inner.position.x + inner.size.x - 6.0, y - 1.5),
		Vector2(inner.position.x + inner.size.x - 1.0, y + 1.5),
		edge,
		2.0,
		true
	)


## Glass highlights, overflow rim, selection and lock - shared by the upright and
## the tipped drawing paths.
func _draw_glass_overlay(glass: Rect2) -> void:
	draw_rect(Rect2(glass.position.x + 8.0, glass.position.y + 12.0, 5.0, glass.size.y - 24.0), Color(1.0, 1.0, 1.0, 0.20))
	draw_rect(Rect2(glass.position.x + 15.0, glass.position.y + 12.0, 2.0, glass.size.y - 24.0), Color(1.0, 1.0, 1.0, 0.28))
	if has_overflow:
		var pulse: float = 0.5 + 0.5 * sin(wave_phase * 2.0)
		draw_line(
			Vector2(glass.position.x, glass.position.y),
			Vector2(glass.position.x + glass.size.x, glass.position.y),
			Color(1.0, 0.38, 0.12, 0.75 + 0.25 * pulse),
			3.0 + 2.0 * pulse,
			true
		)
	if is_selected:
		draw_style_box(_selection_style_for(), glass.grow(2.0))
	if is_locked_now:
		_draw_lock(glass)
