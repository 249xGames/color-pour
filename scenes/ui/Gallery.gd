extends Control
## Sculpt gallery: featured current sculpt + collection grid, locked states, detail overlay.

signal back_pressed

const SCULPTS_PATH := "res://data/sculpts.json"
const INDIGO := Color(0.153, 0.153, 0.427)
const INDIGO_BORDER := Color(0.35, 0.36, 0.66)
const GOLD := Color(0.92, 0.62, 0.12)

var _built: bool = false
var _featured_host: VBoxContainer
var _grid: GridContainer
var _title_label: Label
var _back_button: Button
var _overlay: Control
var _detail_preview: SculptPreview
var _detail_chapter: Label
var _detail_name: Label
var _detail_status: Label
var _detail_story: Label
var _detail_panel: PanelContainer
var _rotate_button: Button
var _close_button: Button
var _detail_sculpt_id: String = ""
var _detail_done: bool = false
var _detail_prog: float = 0.0
var _rotate_on: bool = false
var _shake_active: bool = false
var _states_by_id: Dictionary = {}


func _ready() -> void:
	_build()
	var loc: Node = get_node_or_null("/root/LocalizationManager")
	if loc != null and loc.has_signal("language_changed"):
		loc.connect("language_changed", Callable(self, "refresh"))
	refresh()


func _save() -> Node:
	return get_node_or_null("/root/SaveManager")


func _t(key: String) -> String:
	var loc: Node = get_node_or_null("/root/LocalizationManager")
	if loc != null and loc.has_method("t"):
		return str(loc.call("t", key))
	return key


func _berry() -> Color:
	return PourColorPalette.color_of("berry")


func _skin_name() -> String:
	var sm: Node = _save()
	if sm != null and sm.has_method("get_setting"):
		return str(sm.call("get_setting", "skin", "default"))
	return "default"


func _chapter_text(chapter: int) -> String:
	var fmt: String = _t("chapter_num")
	if fmt.contains("%d"):
		return fmt % chapter
	return fmt + " " + str(chapter)


func _percent_text(prog: float) -> String:
	return str(int(roundf(clampf(prog, 0.0, 1.0) * 100.0))) + "%"


func _flat(bg: Color, radius: int, border_width: int = 0, border_color: Color = Color(0, 0, 0, 0), h_margin: float = 16.0, v_margin: float = 8.0, shadow: bool = false) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.set_corner_radius_all(radius)
	if border_width > 0:
		s.set_border_width_all(border_width)
		s.border_color = border_color
	s.content_margin_left = h_margin
	s.content_margin_right = h_margin
	s.content_margin_top = v_margin
	s.content_margin_bottom = v_margin
	if shadow:
		s.shadow_color = Color(0.10, 0.12, 0.18, 0.14)
		s.shadow_size = 8
		s.shadow_offset = Vector2(0, 3)
	return s


func _make_progress_bar(prog: float, height_px: float, fill: Color, bg: Color) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(0, height_px)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.min_value = 0.0
	bar.max_value = 100.0
	bar.value = int(roundf(clampf(prog, 0.0, 1.0) * 100.0))
	bar.show_percentage = false
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var radius: int = int(height_px * 0.5)
	bar.add_theme_stylebox_override("background", _flat(bg, radius, 0, Color(0, 0, 0, 0), 1.0, 1.0))
	bar.add_theme_stylebox_override("fill", _flat(fill, radius, 0, Color(0, 0, 0, 0), 1.0, 1.0))
	return bar


func _make_chip(text: String, bg: Color, fg: Color, font_size: int = 15) -> PanelContainer:
	var chip := PanelContainer.new()
	chip.custom_minimum_size = Vector2(0, 32)
	chip.add_theme_stylebox_override("panel", _flat(bg, 12, 0, Color(0, 0, 0, 0), 12.0, 4.0))
	var label: Label = UITheme.label(text, font_size, fg) as Label
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	chip.add_child(label)
	return chip


func _make_status_chip(locked: bool, done: bool, prog: float) -> PanelContainer:
	if done:
		return _make_chip(_t("completed"), GOLD, Color(0.30, 0.20, 0.03))
	if locked:
		return _make_chip(_t("locked"), Color(0.85, 0.87, 0.92), Color(0.35, 0.38, 0.48))
	return _make_chip(_t("in_progress") + " " + _percent_text(prog), _berry(), Color.WHITE)


func _make_pips(prog: float) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 6)
	var filled: int = clampi(int(roundf(clampf(prog, 0.0, 1.0) * 4.0)), 0, 4)
	for i in 4:
		var pip := Panel.new()
		pip.custom_minimum_size = Vector2(12, 12)
		var col: Color = _berry() if i < filled else Color(1, 1, 1, 0.25)
		pip.add_theme_stylebox_override("panel", _flat(col, 6, 0, Color(0, 0, 0, 0), 1.0, 1.0))
		row.add_child(pip)
	return row


func _make_preview_node(sid: String, prog: float, min_size: Vector2) -> SculptPreview:
	var preview: SculptPreview = SculptPreview.new()
	preview.custom_minimum_size = min_size
	preview.set_skin(_skin_name())
	preview.set_sculpt(sid, prog)
	return preview


func _ignore_mouse(c: Control) -> void:
	for child in c.get_children():
		if child is Control:
			var cc: Control = child as Control
			cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_ignore_mouse(cc)


func _is_tap(event: InputEvent) -> bool:
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		return mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT
	if event is InputEventScreenTouch:
		return (event as InputEventScreenTouch).pressed
	return false


func _entries() -> Array:
	var out: Array = []
	var metas: Array = SculptPreview.all_sculpt_metas()
	if not metas.is_empty():
		return metas
	if FileAccess.file_exists(SCULPTS_PATH):
		var f: FileAccess = FileAccess.open(SCULPTS_PATH, FileAccess.READ)
		if f != null:
			var parsed: Variant = JSON.parse_string(f.get_as_text())
			if parsed is Dictionary:
				var arr: Variant = (parsed as Dictionary).get("sculpts", [])
				if arr is Array:
					out = (arr as Array).duplicate()
	if out.is_empty():
		out = [
			{"id": "mug_01", "name_key": "sculpt_mug"},
			{"id": "rocket_01", "name_key": "sculpt_rocket"},
			{"id": "flower_01", "name_key": "sculpt_flower"},
			{"id": "cat_01", "name_key": "sculpt_cat"},
		]
	return out


func _build() -> void:
	if _built:
		return
	_built = true
	var root := VBoxContainer.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_theme_constant_override("separation", 10)
	add_child(root)
	var margin := MarginContainer.new()
	margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_top", 14)
	margin.add_theme_constant_override("margin_bottom", 14)
	root.add_child(margin)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	margin.add_child(col)
	var parts: Dictionary = UITheme.screen_header(_t("back"), _t("gallery"))
	col.add_child(parts["header"] as Control)
	_back_button = parts["back"] as Button
	_back_button.pressed.connect(func() -> void: back_pressed.emit())
	_title_label = parts["title"] as Label
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(scroll)
	var scroll_box := VBoxContainer.new()
	scroll_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll_box.add_theme_constant_override("separation", 12)
	scroll.add_child(scroll_box)
	_featured_host = VBoxContainer.new()
	_featured_host.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll_box.add_child(_featured_host)
	_grid = GridContainer.new()
	_grid.columns = 2
	_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_grid.add_theme_constant_override("h_separation", 12)
	_grid.add_theme_constant_override("v_separation", 12)
	scroll_box.add_child(_grid)

	# Detail overlay.
	_overlay = Control.new()
	_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_overlay.visible = false
	add_child(_overlay)
	var dim := ColorRect.new()
	dim.color = Color(0.0, 0.0, 0.0, 0.52)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.gui_input.connect(func(event: InputEvent) -> void:
		if _is_tap(event):
			_close_detail()
	)
	_overlay.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(500.0, 0.0)
	panel.add_theme_stylebox_override("panel", UITheme.panel_style(Color(1.0, 1.0, 1.0, 0.98), 28))
	center.add_child(panel)
	_detail_panel = panel
	var pm := MarginContainer.new()
	pm.add_theme_constant_override("margin_left", 24)
	pm.add_theme_constant_override("margin_right", 24)
	pm.add_theme_constant_override("margin_top", 24)
	pm.add_theme_constant_override("margin_bottom", 24)
	panel.add_child(pm)
	var dv := VBoxContainer.new()
	dv.add_theme_constant_override("separation", 10)
	pm.add_child(dv)
	_detail_preview = SculptPreview.new()
	_detail_preview.custom_minimum_size = Vector2(320.0, 320.0)
	dv.add_child(_detail_preview)
	_detail_chapter = UITheme.label("", 15, _berry().darkened(0.08)) as Label
	_detail_chapter.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dv.add_child(_detail_chapter)
	_detail_name = UITheme.title_label("") as Label
	_detail_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dv.add_child(_detail_name)
	_detail_status = UITheme.label("", 20, Color(0.3, 0.35, 0.5)) as Label
	_detail_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dv.add_child(_detail_status)
	_detail_story = UITheme.label("", 18, Color(0.45, 0.48, 0.58)) as Label
	_detail_story.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_detail_story.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_story.custom_minimum_size = Vector2(300.0, 0.0)
	dv.add_child(_detail_story)
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 12)
	dv.add_child(actions)
	_rotate_button = UITheme.secondary_button(_t("rotate")) as Button
	_rotate_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rotate_button.pressed.connect(_on_rotate_pressed)
	actions.add_child(_rotate_button)
	_close_button = UITheme.primary_button(_t("close")) as Button
	_close_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_close_button.pressed.connect(_close_detail)
	actions.add_child(_close_button)


func _reduced() -> bool:
	var sm: Node = _save()
	if sm != null and sm.has_method("get_setting"):
		return bool(sm.call("get_setting", "reduced_motion", false))
	return false


func _animate_in(panel: Control) -> void:
	if panel == null or _reduced():
		return
	await get_tree().process_frame
	if not is_instance_valid(panel):
		return
	panel.pivot_offset = panel.size * 0.5
	panel.scale = Vector2(0.92, 0.92)
	panel.modulate.a = 0.0
	var tw: Tween = create_tween()
	tw.set_parallel(true)
	tw.tween_property(panel, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(panel, "modulate:a", 1.0, 0.16)


func _on_rotate_pressed() -> void:
	_rotate_on = not _rotate_on
	if _detail_preview != null and _detail_preview.has_method("set_fake_rotation"):
		_detail_preview.set_fake_rotation(_rotate_on and not _reduced())


func _close_detail() -> void:
	_rotate_on = false
	if _detail_preview != null and _detail_preview.has_method("set_fake_rotation"):
		_detail_preview.set_fake_rotation(false)
	_overlay.visible = false


func _clear_children(c: Container) -> void:
	while c.get_child_count() > 0:
		var child: Node = c.get_child(0)
		c.remove_child(child)
		child.free()


func refresh(_lang: String = "") -> void:
	if not _built:
		_build()
	_shake_active = false
	_back_button.text = _t("back")
	_title_label.text = _t("gallery")
	_rotate_button.text = _t("rotate")
	_close_button.text = _t("close")
	_clear_children(_featured_host)
	_clear_children(_grid)
	_states_by_id.clear()
	var sm: Node = _save()
	var completed: Array = []
	if sm != null and sm.has_method("completed_sculpts_list"):
		var v: Variant = sm.call("completed_sculpts_list")
		if v is Array:
			completed = (v as Array).duplicate()
	var states: Array = []
	var prev_done: bool = true
	var all_done: bool = true
	for e in _entries():
		if not (e is Dictionary):
			continue
		var entry: Dictionary = e as Dictionary
		var sid: String = str(entry.get("id", ""))
		if sid == "":
			continue
		var is_done: bool = completed.has(sid)
		var is_locked: bool = not prev_done and not is_done
		if not is_done:
			all_done = false
		var prog: float = 1.0 if is_done else 0.0
		if not is_done and sm != null and sm.has_method("sculpt_progress"):
			prog = clampf(float(sm.call("sculpt_progress", sid)), 0.0, 1.0)
		var st_dict: Dictionary = {
			"sid": sid,
			"name_key": str(entry.get("name_key", "")),
			"story_key": str(entry.get("story_key", "")),
			"chapter": int(entry.get("chapter", 0)),
			"locked": is_locked,
			"done": is_done,
			"prog": prog,
		}
		states.append(st_dict)
		_states_by_id[sid] = st_dict
		prev_done = is_done
	var featured_idx: int = -1
	if all_done and not states.is_empty():
		featured_idx = states.size() - 1
	else:
		var cur_sid: String = ""
		if sm != null and sm.has_method("current_sculpt_id"):
			cur_sid = str(sm.call("current_sculpt_id"))
		if cur_sid != "":
			for i in states.size():
				var stc: Dictionary = states[i] as Dictionary
				if str(stc.get("sid", "")) == cur_sid and not bool(stc.get("locked", false)):
					featured_idx = i
					break
		if featured_idx < 0:
			for i in states.size():
				var st0: Dictionary = states[i] as Dictionary
				if not bool(st0.get("locked", false)) and not bool(st0.get("done", false)):
					featured_idx = i
					break
		if featured_idx < 0:
			for i in states.size():
				var st1: Dictionary = states[i] as Dictionary
				if not bool(st1.get("locked", false)):
					featured_idx = i
					break
	_featured_host.visible = featured_idx >= 0
	for i in states.size():
		var st: Dictionary = states[i] as Dictionary
		var sid: String = str(st.get("sid", ""))
		var name_key: String = str(st.get("name_key", ""))
		var story_key: String = str(st.get("story_key", ""))
		var chapter: int = int(st.get("chapter", 0))
		var locked: bool = bool(st.get("locked", false))
		var done: bool = bool(st.get("done", false))
		var prog: float = clampf(float(st.get("prog", 0.0)), 0.0, 1.0)
		if i == featured_idx:
			_make_featured(sid, name_key, story_key, chapter, locked, done, prog)
		else:
			_make_card(sid, name_key, story_key, chapter, locked, done, prog)
	if _overlay.visible and _detail_sculpt_id != "":
		_update_detail_texts(_detail_sculpt_id, _detail_done, _detail_prog)


func _make_featured(sid: String, name_key: String, story_key: String, chapter: int, locked: bool, done: bool, prog: float) -> void:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override("panel", _flat(INDIGO, 24, 1, INDIGO_BORDER, 20.0, 20.0, true))
	_featured_host.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	panel.add_child(v)
	if chapter > 0:
		var eyebrow: Label = UITheme.label(_chapter_text(chapter).to_upper(), 15, Color(1.0, 0.75, 0.8)) as Label
		eyebrow.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(eyebrow)
	var name_label: Label = UITheme.label(_t(name_key) if name_key != "" else sid, 30, Color.WHITE) as Label
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(name_label)
	if story_key != "":
		var story_label: Label = UITheme.label(_t(story_key), 17, Color(0.85, 0.87, 1.0)) as Label
		story_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		story_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		story_label.custom_minimum_size = Vector2(280.0, 0.0)
		v.add_child(story_label)
	var center := CenterContainer.new()
	v.add_child(center)
	var backdrop := PanelContainer.new()
	backdrop.add_theme_stylebox_override("panel", _flat(Color(1, 1, 1, 0.14), 16, 0, Color(0, 0, 0, 0), 12.0, 12.0))
	center.add_child(backdrop)
	backdrop.add_child(_make_preview_node(sid, prog, Vector2(200.0, 200.0)))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	v.add_child(row)
	row.add_child(_make_progress_bar(prog, 14.0, GOLD if done else _berry(), Color(1, 1, 1, 0.25)))
	var pct_label: Label = UITheme.label(_percent_text(prog), 16, Color.WHITE) as Label
	pct_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(pct_label)
	v.add_child(_make_pips(prog))
	var bottom := HBoxContainer.new()
	bottom.alignment = BoxContainer.ALIGNMENT_CENTER
	bottom.add_theme_constant_override("separation", 12)
	v.add_child(bottom)
	bottom.add_child(_make_status_chip(locked, done, prog))
	var hint_label: Label = UITheme.label(_t("tap_to_view"), 14, Color(0.78, 0.80, 1.0)) as Label
	hint_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	bottom.add_child(hint_label)
	panel.gui_input.connect(_on_card_gui_input.bind(sid, done, prog, locked, panel))
	_ignore_mouse(panel)


func _make_card(sid: String, name_key: String, story_key: String, chapter: int, locked: bool, done: bool, prog: float) -> void:
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(300.0, 340.0)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if done:
		panel.add_theme_stylebox_override("panel", _flat(Color(1.0, 1.0, 1.0, 0.97), 20, 3, GOLD, 16.0, 12.0, true))
	else:
		panel.add_theme_stylebox_override("panel", UITheme.panel_style(Color(1.0, 1.0, 1.0, 0.97), 20))
	_grid.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	panel.add_child(v)
	var zone := Control.new()
	zone.custom_minimum_size = Vector2(0, 166)
	v.add_child(zone)
	var zone_panel := PanelContainer.new()
	zone_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	zone_panel.add_theme_stylebox_override("panel", _flat(Color(0.93, 0.94, 0.99), 16, 0, Color(0, 0, 0, 0), 8.0, 8.0))
	zone.add_child(zone_panel)
	var zone_center := CenterContainer.new()
	zone_panel.add_child(zone_center)
	zone_center.add_child(_make_preview_node(sid, 0.0 if locked else prog, Vector2(150.0, 150.0)))
	if locked:
		var lock_center := CenterContainer.new()
		lock_center.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
		lock_center.offset_top = -40.0
		lock_center.offset_bottom = -8.0
		zone.add_child(lock_center)
		lock_center.add_child(_make_chip(_t("locked"), Color(0.85, 0.87, 0.92), Color(0.35, 0.38, 0.48), 14))
	if chapter > 0:
		var chapter_label: Label = UITheme.label(_chapter_text(chapter), 14, _berry().darkened(0.08)) as Label
		chapter_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(chapter_label)
	var name_label: Label = UITheme.label(_t(name_key) if name_key != "" else sid, 22, UITheme.DARK_TEXT) as Label
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(name_label)
	var body_text: String = ""
	if locked:
		body_text = _t("locked_hint")
	elif story_key != "":
		body_text = _t(story_key)
	var body_label: Label = UITheme.label(body_text, 16, Color(0.45, 0.48, 0.58)) as Label
	body_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body_label.custom_minimum_size = Vector2(240.0, 0.0)
	body_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(body_label)
	var fill_col: Color = GOLD if done else _berry()
	var bar_bg: Color = Color(0.88, 0.90, 0.96)
	v.add_child(_make_progress_bar(0.0 if locked else prog, 10.0, fill_col, bar_bg))
	var status_row := CenterContainer.new()
	v.add_child(status_row)
	status_row.add_child(_make_status_chip(locked, done, prog))
	panel.gui_input.connect(_on_card_gui_input.bind(sid, done, prog, locked, panel))
	_ignore_mouse(panel)


func _on_card_gui_input(event: InputEvent, sid: String, done: bool, prog: float, locked: bool, card: Control) -> void:
	if not _is_tap(event):
		return
	if locked:
		_shake(card)
		return
	_open_detail(sid, done, prog)


func _shake(card: Control) -> void:
	if card == null or not is_instance_valid(card) or _reduced() or _shake_active:
		return
	_shake_active = true
	var base_x: float = card.position.x
	var tw: Tween = card.create_tween()
	tw.tween_property(card, "position:x", base_x + 4.0, 0.03)
	tw.tween_property(card, "position:x", base_x - 4.0, 0.05)
	tw.tween_property(card, "position:x", base_x, 0.04)
	tw.finished.connect(func() -> void: _shake_active = false)


func _update_detail_texts(sid: String, done: bool, prog: float) -> void:
	var st: Dictionary = _states_by_id.get(sid, {}) as Dictionary
	var name_key: String = str(st.get("name_key", ""))
	var story_key: String = str(st.get("story_key", ""))
	var chapter: int = int(st.get("chapter", 0))
	_detail_chapter.visible = chapter > 0
	_detail_chapter.text = _chapter_text(chapter) if chapter > 0 else ""
	_detail_name.text = _t(name_key) if name_key != "" else sid
	_detail_status.text = _t("completed") if done else _t("in_progress") + " " + _percent_text(prog)
	_detail_story.text = _t(story_key) if story_key != "" else ""


func _open_detail(sid: String, done: bool, prog: float) -> void:
	_detail_sculpt_id = sid
	_detail_done = done
	_detail_prog = clampf(prog, 0.0, 1.0)
	_rotate_on = false
	_update_detail_texts(sid, _detail_done, _detail_prog)
	_rotate_button.visible = _detail_done
	if _detail_preview != null:
		_detail_preview.set_skin(_skin_name())
		_detail_preview.set_sculpt(sid, 1.0 if _detail_done else _detail_prog)
		_detail_preview.set_fake_rotation(false)
	_overlay.visible = true
	_animate_in(_detail_panel)