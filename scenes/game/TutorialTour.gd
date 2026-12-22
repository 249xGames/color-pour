class_name TutorialTour
extends Control
## First-launch guided tour: spotlight holes, animated bubble steps, and
## hands-on moments (select a tube, then really pour) before free play.
## Reduced Motion: instant hole snaps, static outline, no ripples/tweens.

signal tour_finished

const SPOTLIGHT_SHADER: String = "res://shaders/tutorial_spotlight.gdshader"

var _game: Node = null
var _active: bool = false
var _step: int = 0
var _steps: Array = []
var _time: float = 0.0
var _hole: Rect2 = Rect2()
var _target_hole: Rect2 = Rect2()
var _show_highlight: bool = false
var _expected_src: int = 0
var _pour_dest: int = -1
var _advancing: bool = false
var _dim_mat: ShaderMaterial = null
var _bubble: PanelContainer = null
var _title_label: Label = null
var _body_label: Label = null
var _next_button: Button = null
var _skip_button: Button = null
var _dots_box: HBoxContainer = null
var _bubble_tween: Tween = null
var _hl_style: StyleBoxFlat = null
var _bus: Node = null


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	set_process(false)
	_steps = [
		{"kind": "info", "title": "tut_welcome_t", "body": "tut_welcome", "hole": "companion", "react": "burst"},
		{"kind": "select", "title": "tut_select_t", "body": "tut_select", "hole": "tube0"},
		{"kind": "pour", "title": "tut_pour_t", "body": "tut_pour", "hole": "dest"},
		{"kind": "info", "title": "tut_rule_t", "body": "tut_rule", "hole": "dest_top"},
		{"kind": "info", "title": "tut_goal_t", "body": "tut_goal", "hole": "sculpt_bar"},
		{"kind": "info", "title": "tut_boost_t", "body": "tut_boost", "hole": "boosters"},
		{"kind": "info", "title": "tut_overflow_t", "body": "tut_overflow", "hole": "tube0", "react": "spill"},
		{"kind": "info", "title": "tut_finish_t", "body": "tut_finish", "hole": "none", "react": "win"},
	]
	_hl_style = StyleBoxFlat.new()
	_hl_style.bg_color = Color(0.0, 0.0, 0.0, 0.0)
	_hl_style.set_border_width_all(3)
	_hl_style.border_color = Color(0.91, 0.25, 0.42, 0.9)
	_hl_style.set_corner_radius_all(18)
	var dim := ColorRect.new()
	dim.color = Color(1, 1, 1, 1)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh: Shader = load(SPOTLIGHT_SHADER) as Shader
	if sh != null:
		_dim_mat = ShaderMaterial.new()
		_dim_mat.shader = sh
		dim.material = _dim_mat
	add_child(dim)
	_build_bubble()
	_skip_button = UITheme.small_button(_t("skip_tour")) as Button
	_skip_button.anchor_left = 1.0
	_skip_button.anchor_right = 1.0
	_skip_button.offset_left = -132.0
	_skip_button.offset_right = -12.0
	_skip_button.offset_top = 10.0
	_skip_button.offset_bottom = 56.0
	_skip_button.pressed.connect(_finish)
	add_child(_skip_button)


func _build_bubble() -> void:
	_bubble = PanelContainer.new()
	_bubble.mouse_filter = Control.MOUSE_FILTER_STOP
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(1.0, 1.0, 1.0, 0.97)
	sb.set_corner_radius_all(18)
	sb.set_border_width_all(2)
	sb.border_color = Color(0.16, 0.20, 0.28, 0.20)
	sb.shadow_color = Color(0.10, 0.12, 0.18, 0.25)
	sb.shadow_size = 10
	sb.shadow_offset = Vector2(0, 4)
	sb.content_margin_left = 16.0
	sb.content_margin_right = 16.0
	sb.content_margin_top = 12.0
	sb.content_margin_bottom = 12.0
	_bubble.add_theme_stylebox_override("panel", sb)
	_bubble.custom_minimum_size = Vector2(300.0, 0.0)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	_bubble.add_child(v)
	_title_label = UITheme.label("", 20, Color(0.16, 0.20, 0.28)) as Label
	v.add_child(_title_label)
	_body_label = UITheme.label("", 16, Color(0.42, 0.47, 0.58)) as Label
	_body_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body_label.custom_minimum_size = Vector2(264.0, 0.0)
	v.add_child(_body_label)
	_dots_box = HBoxContainer.new()
	_dots_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_dots_box.add_theme_constant_override("separation", 6)
	v.add_child(_dots_box)
	_next_button = UITheme.primary_button(_t("next")) as Button
	_next_button.pressed.connect(_advance)
	v.add_child(_next_button)
	_bubble.set_anchors_preset(Control.PRESET_TOP_LEFT)
	add_child(_bubble)


func _t(key: String) -> String:
	var loc: Node = get_node_or_null("/root/LocalizationManager")
	if loc != null and loc.has_method("t"):
		return str(loc.call("t", key))
	return key


func _reduced() -> bool:
	var sm: Node = get_node_or_null("/root/SaveManager")
	if sm != null and sm.has_method("get_setting"):
		return bool(sm.call("get_setting", "reduced_motion", false))
	return false


func start_tour(game: Node) -> void:
	_game = game
	visible = true
	_active = true
	_step = 0
	_advancing = false
	_time = 0.0
	set_process(true)
	if size.x > 10.0 and size.y > 10.0:
		_hole = Rect2(size * 0.5 - Vector2(40.0, 40.0), Vector2(80.0, 80.0))
	_bus = get_node_or_null("/root/EventBus")
	if _bus != null and _bus.has_signal("pour_started"):
		var cb: Callable = Callable(self, "_on_pour_started")
		if not _bus.is_connected("pour_started", cb):
			_bus.connect("pour_started", cb)
	_apply_step()


func is_active() -> bool:
	return _active


func blocks_input() -> bool:
	if not _active or _step < 0 or _step >= _steps.size():
		return false
	var kind: String = str((_steps[_step] as Dictionary).get("kind", "info"))
	return kind != "select" and kind != "pour"


## Returns true when the tap is consumed by the tour (wrong tube); false lets
## Gameplay process the real tap (correct select/pour targets).
func handle_board_tap(tube_idx: int) -> bool:
	if not _active or _step < 0 or _step >= _steps.size():
		return false
	var kind: String = str((_steps[_step] as Dictionary).get("kind", "info"))
	if kind == "select":
		return tube_idx != _expected_src
	if kind == "pour":
		return tube_idx != _pour_dest
	return true


func _finish() -> void:
	if not _active:
		return
	_active = false
	visible = false
	set_process(false)
	if _bus != null and _bus.has_signal("pour_started"):
		var cb: Callable = Callable(self, "_on_pour_started")
		if _bus.is_connected("pour_started", cb):
			_bus.disconnect("pour_started", cb)
	var sm: Node = get_node_or_null("/root/SaveManager")
	if sm != null and sm.has_method("set_setting"):
		sm.call("set_setting", "tutorial_done", true)
	tour_finished.emit()


func _advance() -> void:
	if not _active:
		return
	if _step + 1 >= _steps.size():
		_finish()
		return
	_step += 1
	_apply_step()


func _on_pour_started(_src: int, _dest: int) -> void:
	if not _active or _advancing or _step < 0 or _step >= _steps.size():
		return
	if str((_steps[_step] as Dictionary).get("kind", "")) != "pour":
		return
	_advancing = true
	get_tree().create_timer(0.45).timeout.connect(_advance_after_pour)


func _advance_after_pour() -> void:
	_advancing = false
	if _active and _step >= 0 and _step < _steps.size() and str((_steps[_step] as Dictionary).get("kind", "")) == "pour":
		_advance()


func _apply_step() -> void:
	if _step < 0 or _step >= _steps.size():
		return
	var data: Dictionary = _steps[_step] as Dictionary
	_title_label.text = _t(str(data.get("title", "")))
	_body_label.text = _t(str(data.get("body", "")))
	var kind: String = str(data.get("kind", "info"))
	_next_button.visible = kind == "info"
	_next_button.text = _t("play") if _step == _steps.size() - 1 else _t("next")
	_expected_src = _first_nonempty_tube()
	if kind == "pour":
		_pour_dest = _find_pour_dest()
	_target_hole = _resolve_hole(str(data.get("hole", "none")))
	_show_highlight = str(data.get("hole", "none")) != "none"
	var react_kind: String = str(data.get("react", ""))
	if react_kind != "" and _game != null and _game.has_method("_companion_react"):
		_game.call("_companion_react", react_kind)
	_rebuild_dots()
	if not _reduced():
		_bubble.pivot_offset = _bubble.get_combined_minimum_size() * 0.5
		_bubble.scale = Vector2(0.92, 0.92)
		_bubble.modulate.a = 0.0
		if _bubble_tween != null and _bubble_tween.is_valid():
			_bubble_tween.kill()
		_bubble_tween = create_tween()
		_bubble_tween.set_parallel(true)
		_bubble_tween.tween_property(_bubble, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_bubble_tween.tween_property(_bubble, "modulate:a", 1.0, 0.16)
	else:
		_bubble.modulate.a = 1.0
		_bubble.scale = Vector2.ONE
	call_deferred("_place_bubble")
	queue_redraw()


func _rebuild_dots() -> void:
	for c in _dots_box.get_children():
		c.queue_free()
	for i in _steps.size():
		var dot := PanelContainer.new()
		var sb := StyleBoxFlat.new()
		if i == _step:
			sb.bg_color = Color(0.91, 0.25, 0.42)
		elif i < _step:
			sb.bg_color = Color(0.55, 0.60, 0.72)
		else:
			sb.bg_color = Color(0.82, 0.85, 0.92)
		sb.set_corner_radius_all(5)
		dot.add_theme_stylebox_override("panel", sb)
		dot.custom_minimum_size = Vector2(10.0, 10.0)
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_dots_box.add_child(dot)


func _place_bubble() -> void:
	if not _active or size.x < 10.0:
		return
	var bh: float = _bubble.get_combined_minimum_size().y
	var bw: float = _bubble.get_combined_minimum_size().x
	var y: float = _target_hole.position.y + _target_hole.size.y + 18.0
	if y + bh > size.y - 12.0:
		y = _target_hole.position.y - 18.0 - bh
	y = clampf(y, 64.0, maxf(64.0, size.y - bh - 12.0))
	var x: float = clampf(_target_hole.get_center().x - bw * 0.5, 12.0, maxf(12.0, size.x - bw - 12.0))
	_bubble.position = Vector2(x, y)


func _process(delta: float) -> void:
	if not _active:
		return
	_time += delta
	var reduced: bool = _reduced()
	var w: float = 1.0 if reduced else clampf(delta * 7.0, 0.0, 1.0)
	_hole.position = _hole.position.lerp(_target_hole.position, w)
	_hole.size = _hole.size.lerp(_target_hole.size, w)
	_update_dim_uniforms()
	if _step >= 0 and _step < _steps.size() and str((_steps[_step] as Dictionary).get("kind", "")) == "select":
		if _game != null and int(_game.get("selected")) == _expected_src:
			_advance()
			return
	if not reduced:
		queue_redraw()


func _update_dim_uniforms() -> void:
	if _dim_mat == null or size.x < 10.0 or size.y < 10.0:
		return
	var center: Vector2 = _hole.get_center()
	_dim_mat.set_shader_parameter("hole_center", Vector2(center.x / size.x, center.y / size.y))
	_dim_mat.set_shader_parameter("hole_radii", Vector2(maxf(_hole.size.x * 0.5 / size.x, 0.001), maxf(_hole.size.y * 0.5 / size.y, 0.001)))


func _draw() -> void:
	if not _active:
		return
	var reduced: bool = _reduced()
	if _show_highlight:
		_hl_style.border_color.a = 0.9 if reduced else 0.65 + 0.35 * sin(_time * 3.2)
		draw_style_box(_hl_style, _hole.grow(5.0))
		if not reduced:
			var center: Vector2 = _hole.get_center()
			var phase: float = fmod(_time * 0.85, 1.0)
			for k in 2:
				var t: float = fmod(phase + float(k) * 0.5, 1.0)
				var r: float = lerpf(10.0, 46.0, t)
				draw_arc(center, r, 0.0, TAU, 40, Color(1.0, 1.0, 1.0, (1.0 - t) * 0.8), 3.0, true)
			var dot_pos: Vector2 = center + Vector2(14.0, 18.0 + sin(_time * 4.0) * 3.0)
			draw_circle(dot_pos, 7.0, Color(1.0, 1.0, 1.0, 0.95))
			draw_arc(dot_pos, 8.5, 0.0, TAU, 24, Color(0.16, 0.20, 0.28, 0.5), 2.0, true)


func _to_local_rect(global_rect: Rect2) -> Rect2:
	return Rect2(global_rect.position - global_position, global_rect.size)


func _rect_of(ctrl: Variant) -> Rect2:
	if ctrl != null and ctrl is Control:
		return _to_local_rect((ctrl as Control).get_global_rect()).grow(10.0)
	return Rect2(Vector2.ZERO, size)


func _tube_rect(idx: int) -> Rect2:
	if _game == null or not _game.has_method("_tube_node_at"):
		return Rect2(Vector2.ZERO, size)
	var node: Variant = _game.call("_tube_node_at", idx)
	return _rect_of(node)


func _board_tubes() -> Array:
	if _game == null:
		return []
	var board: Variant = _game.get("board")
	if board == null:
		return []
	var tubes: Variant = board.get("tubes")
	return tubes if tubes is Array else []


func _first_nonempty_tube() -> int:
	var tubes: Array = _board_tubes()
	for i in tubes.size():
		var t: Variant = tubes[i]
		if t != null and t.has_method("is_empty") and not bool(t.call("is_empty")):
			return i
	return 0


func _find_pour_dest() -> int:
	var tubes: Array = _board_tubes()
	var src: int = _expected_src
	if _game != null:
		var sel: int = int(_game.get("selected"))
		if sel >= 0:
			src = sel
	var cap: int = 4
	if _game != null:
		var board: Variant = _game.get("board")
		if board != null:
			cap = int(board.get("capacity"))
	for d in tubes.size():
		if d == src:
			continue
		var ev: Dictionary = PourRules.evaluate(tubes, cap, src, d)
		if bool(ev.get("valid", false)) and not bool(ev.get("overflow", false)):
			return d
	for d in tubes.size():
		if d != src:
			var t: Variant = tubes[d]
			if t != null and t.has_method("is_empty") and bool(t.call("is_empty")):
				return d
	return 1 if tubes.size() > 1 else 0


func _resolve_hole(kind: String) -> Rect2:
	match kind:
		"companion":
			if _game != null:
				return _rect_of(_game.get("_companion"))
		"tube0":
			return _tube_rect(_expected_src)
		"dest":
			return _tube_rect(_pour_dest)
		"dest_top":
			var r: Rect2 = _tube_rect(_pour_dest)
			return Rect2(r.position, Vector2(r.size.x, r.size.y * 0.38))
		"sculpt_bar":
			if _game != null:
				return _rect_of(_game.get("_sculpt_bar"))
		"boosters":
			if _game != null:
				var u: Variant = _game.get("_undo_btn")
				var c: Variant = _game.get("_clean_btn")
				if u != null and c != null and u is Control and c is Control:
					return _to_local_rect((u as Control).get_global_rect().merge((c as Control).get_global_rect())).grow(10.0)
		"none":
			return Rect2(-size.x * 0.5, -size.y * 0.5, size.x * 2.0, size.y * 2.0)
		_:
			pass
	return _tube_rect(_expected_src)
