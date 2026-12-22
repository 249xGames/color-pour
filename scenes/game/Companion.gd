class_name Companion
extends Control
## Droplet buddy at the board corner; reacts to pours and never blocks input.

signal reaction_shown(kind: String)

const DARK: Color = Color(0.13, 0.13, 0.20)
const FALLBACK_TEXTS: Dictionary = {
	"idle": "Let's make something beautiful.",
	"pour": "Nice pour!",
	"spill": "Careful... it's bubbling over!",
	"burst": "Look at it sparkle!",
	"win": "We did it!",
}
const SPARKLE_OFFSETS: Array = [Vector2(-34.0, -30.0), Vector2(30.0, -38.0), Vector2(36.0, 2.0)]

var skin: String = "default"

var _mood: String = "idle"
var _mood_t: float = 0.0
var _time: float = 0.0
var _bounce_t: float = 0.0
var _blink_t: float = 0.0
var _is_blinking: bool = false
var _bubble_tween: Tween = null
var _bubble_panel: PanelContainer = null
var _bubble_label: Label = null
var _reduced_cached: bool = false
var _mood_textures: Dictionary = {}


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	_reduced()
	resized.connect(queue_redraw)
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(1.0, 1.0, 1.0, 0.96)
	style.border_color = Color(0.16, 0.20, 0.28, 0.35)
	style.set_border_width_all(2)
	style.set_corner_radius_all(14)
	style.content_margin_left = 10.0
	style.content_margin_right = 10.0
	style.content_margin_top = 6.0
	style.content_margin_bottom = 6.0
	_bubble_panel = PanelContainer.new()
	_bubble_panel.add_theme_stylebox_override("panel", style)
	_bubble_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bubble_panel.anchor_left = 0.0
	_bubble_panel.anchor_right = 1.0
	_bubble_panel.anchor_top = 0.0
	_bubble_panel.anchor_bottom = 0.0
	_bubble_panel.offset_left = 4.0
	_bubble_panel.offset_right = -4.0
	_bubble_panel.offset_top = 0.0
	_bubble_panel.offset_bottom = 0.0
	_bubble_panel.custom_minimum_size = Vector2(0.0, 54.0)
	_bubble_panel.modulate.a = 0.0
	_bubble_label = Label.new()
	_bubble_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_bubble_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_bubble_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_bubble_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bubble_label.add_theme_font_size_override("font_size", 15)
	_bubble_label.add_theme_color_override("font_color", Color(0.16, 0.20, 0.28))
	_bubble_label.text = _bubble_text_for("idle")
	_bubble_panel.add_child(_bubble_label)
	add_child(_bubble_panel)


func react(kind: String) -> void:
	var norm: String = _normalize(kind)
	var red: bool = _reduced()
	_mood = norm
	_mood_t = _duration_for(norm)
	_bounce_t = 0.0 if norm == "idle" or red else 1.0
	if _bubble_label != null:
		_bubble_label.text = _bubble_text_for(norm)
	if norm == "idle":
		_hide_bubble()
	else:
		_show_bubble()
	reaction_shown.emit(norm)
	queue_redraw()


func set_skin(s: String) -> void:
	skin = s
	queue_redraw()


func _process(delta: float) -> void:
	_time += delta
	_blink_t += delta
	_is_blinking = fmod(_blink_t, 3.4) < 0.12
	if _bounce_t > 0.0:
		_bounce_t = maxf(0.0, _bounce_t - delta / 0.45)
	if _mood != "idle":
		_mood_t -= delta
		if _mood_t <= 0.0:
			_expire()
	# Reduced motion redraws only via react()/expiry; otherwise bobbing needs per-frame redraws.
	if not _reduced():
		queue_redraw()


func _draw() -> void:
	var reduced_now: bool = _reduced()
	var base_cx: float = size.x * 0.5
	var cx: float = base_cx
	var cy: float = size.y - 44.0
	var bob_n: float = 0.0
	if not reduced_now:
		bob_n = sin(_time * 2.2)
		cy += bob_n * 3.0
		if _bounce_t > 0.0:
			var jump_phase: float = clampf(1.0 - _bounce_t, 0.0, 1.0)
			cy -= sin(jump_phase * PI) * 13.0
		if _mood == "spill":
			cx += sin(_time * 40.0) * 1.5
	# Ground shadow (shrinks slightly as the buddy rises).
	var shadow_scale: float = 1.0 - bob_n * 0.1
	var shadow_center: Vector2 = Vector2(base_cx, cy + 30.0)
	var shadow_pts: PackedVector2Array = PackedVector2Array()
	for i in 24:
		var ang: float = TAU * float(i) / 24.0
		shadow_pts.append(shadow_center + Vector2(cos(ang) * 30.0 * shadow_scale, sin(ang) * 8.0 * shadow_scale))
	draw_colored_polygon(shadow_pts, Color(0.0, 0.0, 0.0, 0.16))
	var tex: Texture2D = _texture_for(_mood)
	if tex != null:
		draw_texture_rect(tex, Rect2(cx - 52.0, cy - 56.0, 104.0, 104.0), false)
	else:
		# Teardrop body: round base plus triangular tip.
		var body_col: Color = PourColorPalette.color_of("sky", skin).lightened(0.08)
		var tip: PackedVector2Array = PackedVector2Array([Vector2(cx - 14.0, cy - 14.0), Vector2(cx + 14.0, cy - 14.0), Vector2(cx, cy - 52.0)])
		draw_colored_polygon(tip, body_col)
		draw_circle(Vector2(cx, cy), 28.0, body_col)
		draw_circle(Vector2(cx, cy + 10.0), 17.0, Color(1.0, 1.0, 1.0, 0.30))
		draw_circle(Vector2(cx - 11.0, cy - 12.0), 6.0, Color(1.0, 1.0, 1.0, 0.45))
		draw_circle(Vector2(cx - 6.0, cy - 6.0), 3.0, Color(1.0, 1.0, 1.0, 0.30))
		var is_happy: bool = _mood == "pour" or _mood == "burst" or _mood == "win"
		var is_worried: bool = _mood == "spill"
		var cheek_alpha: float = 0.30
		if is_worried:
			cheek_alpha = 0.15
		elif is_happy:
			cheek_alpha = 0.55
		var cheek_col: Color = Color(1.0, 0.45, 0.6, cheek_alpha)
		draw_circle(Vector2(cx - 17.0, cy + 6.0), 6.0, cheek_col)
		draw_circle(Vector2(cx + 17.0, cy + 6.0), 6.0, cheek_col)
		# Eyes and brows by mood; blink lines replace dots in idle mood.
		var eye_y: float = cy - 4.0
		var blinking: bool = _is_blinking and _mood == "idle" and not reduced_now
		if is_happy:
			draw_arc(Vector2(cx - 11.0, eye_y), 6.0, PI, TAU, 16, DARK, 3.0, true)
			draw_arc(Vector2(cx + 11.0, eye_y), 6.0, PI, TAU, 16, DARK, 3.0, true)
		elif blinking:
			draw_line(Vector2(cx - 15.0, eye_y), Vector2(cx - 7.0, eye_y), DARK, 2.5, true)
			draw_line(Vector2(cx + 7.0, eye_y), Vector2(cx + 15.0, eye_y), DARK, 2.5, true)
		else:
			draw_circle(Vector2(cx - 11.0, eye_y), 3.4, DARK)
			draw_circle(Vector2(cx + 11.0, eye_y), 3.4, DARK)
			if is_worried:
				draw_line(Vector2(cx - 16.0, cy - 13.0), Vector2(cx - 6.0, cy - 9.0), DARK, 2.5, true)
				draw_line(Vector2(cx + 16.0, cy - 13.0), Vector2(cx + 6.0, cy - 9.0), DARK, 2.5, true)
		# Mouth by mood.
		match _mood:
			"pour":
				_draw_open_smile(Vector2(cx, cy + 4.0), 8.0)
			"burst", "win":
				_draw_open_smile(Vector2(cx, cy + 4.0), 10.0)
			"spill":
				draw_circle(Vector2(cx, cy + 10.0), 4.0, DARK)
			_:
				draw_arc(Vector2(cx, cy + 5.0), 7.0, 0.15 * PI, 0.85 * PI, 16, DARK, 2.6, true)
	# Twinkling sparkles on big reactions.
	if (_mood == "burst" or _mood == "win") and not reduced_now:
		for i in SPARKLE_OFFSETS.size():
			var off: Vector2 = SPARKLE_OFFSETS[i]
			var twinkle: float = 0.7 + 0.3 * sin(_time * 6.0 + float(i))
			var star_col: Color = Color(1.0, 0.85, 0.3, 0.9) if i % 2 == 0 else Color(0.35, 0.65, 1.0, 0.9)
			_draw_star(Vector2(cx, cy) + off, 7.0 * twinkle, star_col)


func _texture_for(mood: String) -> Texture2D:
	if _mood_textures.has(mood):
		return _mood_textures[mood] as Texture2D
	var tex: Texture2D = null
	var file_mood: String = "excited" if mood == "burst" else mood
	var path: String = "res://assets/companion/companion_%s.png" % file_mood
	if ResourceLoader.exists(path):
		tex = load(path) as Texture2D
	_mood_textures[mood] = tex
	return tex


func _draw_open_smile(center: Vector2, r: float) -> void:
	var pts: PackedVector2Array = PackedVector2Array()
	pts.append(center)
	var steps: int = 12
	for i in steps + 1:
		var ang: float = PI * float(i) / float(steps)
		pts.append(center + Vector2(cos(ang), sin(ang)) * r)
	draw_colored_polygon(pts, DARK)
	draw_circle(center + Vector2(0.0, r * 0.45), r * 0.30, Color(1.0, 0.5, 0.62, 0.9))


func _draw_star(center: Vector2, radius: float, col: Color) -> void:
	var pts: PackedVector2Array = PackedVector2Array()
	for i in 8:
		var ang: float = -PI * 0.5 + float(i) * PI * 0.25
		var r: float = radius if i % 2 == 0 else radius * 0.32
		pts.append(center + Vector2(cos(ang), sin(ang)) * r)
	draw_colored_polygon(pts, col)


func _normalize(kind: String) -> String:
	match kind:
		"pour", "pour_started":
			return "pour"
		"spill", "spill_warning", "spilled":
			return "spill"
		"burst", "sculpt_burst":
			return "burst"
		"win", "level_win", "level_won":
			return "win"
		_:
			return "idle"


func _duration_for(norm: String) -> float:
	match norm:
		"pour":
			return 1.8
		"spill":
			return 2.4
		"burst":
			return 2.8
		"win":
			return 2.8
		_:
			return 0.0


func _bubble_text_for(norm: String) -> String:
	var key: String = "companion_" + norm
	var loc: Node = get_node_or_null("/root/LocalizationManager")
	if loc != null and loc.has_method("t"):
		var text: String = str(loc.call("t", key))
		if text != "" and text != key:
			return text
	return str(FALLBACK_TEXTS.get(norm, FALLBACK_TEXTS.get("idle", "")))


func _reduced() -> bool:
	var sm: Node = get_node_or_null("/root/SaveManager")
	if sm != null and sm.has_method("get_setting"):
		_reduced_cached = bool(sm.call("get_setting", "reduced_motion", false))
		return _reduced_cached
	return _reduced_cached


func _expire() -> void:
	_mood = "idle"
	_mood_t = 0.0
	_hide_bubble()
	queue_redraw()


func _show_bubble() -> void:
	if _bubble_panel == null:
		return
	_kill_bubble_tween()
	if _reduced():
		_bubble_panel.modulate.a = 1.0
	else:
		_bubble_panel.modulate.a = 0.0
		_bubble_tween = create_tween()
		_bubble_tween.tween_property(_bubble_panel, "modulate:a", 1.0, 0.16)


func _hide_bubble() -> void:
	if _bubble_panel == null:
		return
	_kill_bubble_tween()
	if _reduced():
		_bubble_panel.modulate.a = 0.0
	else:
		_bubble_tween = create_tween()
		_bubble_tween.tween_property(_bubble_panel, "modulate:a", 0.0, 0.25)


func _kill_bubble_tween() -> void:
	if _bubble_tween != null and _bubble_tween.is_valid():
		_bubble_tween.kill()
	_bubble_tween = null
