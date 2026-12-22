extends Control
## Sculpt gallery grid with locked states and a detail overlay for completed sculpts.

signal back_pressed

const SCULPTS_PATH := "res://data/sculpts.json"

var _built: bool = false
var _grid: GridContainer
var _title_label: Label
var _back_button: Button
var _overlay: Control
var _detail_preview: SculptPreview
var _detail_name: Label
var _detail_status: Label
var _detail_story: Label
var _detail_panel: PanelContainer
var _rotate_button: Button
var _close_button: Button
var _detail_sculpt_id: String = ""
var _rotate_on: bool = false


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
	var header := HBoxContainer.new()
	col.add_child(header)
	_back_button = UITheme.small_button(_t("back")) as Button
	_back_button.pressed.connect(func() -> void: back_pressed.emit())
	header.add_child(_back_button)
	_title_label = UITheme.title_label(_t("gallery")) as Label
	_title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	header.add_child(_title_label)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(scroll)
	_grid = GridContainer.new()
	_grid.columns = 2
	_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_grid.add_theme_constant_override("h_separation", 12)
	_grid.add_theme_constant_override("v_separation", 12)
	scroll.add_child(_grid)
	# Detail overlay.
	_overlay = Control.new()
	_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_overlay.visible = false
	add_child(_overlay)
	var dim := ColorRect.new()
	dim.color = Color(0.0, 0.0, 0.0, 0.5)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.add_child(center)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UITheme.panel_style(Color(1.0, 1.0, 1.0, 0.97), 24))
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
	_rotate_button = UITheme.secondary_button(_t("rotate")) as Button
	_rotate_button.pressed.connect(_on_rotate_pressed)
	dv.add_child(_rotate_button)
	_close_button = UITheme.primary_button(_t("close")) as Button
	_close_button.pressed.connect(func() -> void: _overlay.visible = false)
	dv.add_child(_close_button)


func _reduced() -> bool:
	var sm: Node = get_node_or_null("/root/SaveManager")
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
		_detail_preview.set_fake_rotation(_rotate_on)


func _clear_grid() -> void:
	while _grid.get_child_count() > 0:
		var c: Node = _grid.get_child(0)
		_grid.remove_child(c)
		c.free()


func refresh(_lang: String = "") -> void:
	if not _built:
		_build()
	_back_button.text = _t("back")
	_title_label.text = _t("gallery")
	_rotate_button.text = _t("rotate")
	_close_button.text = _t("close")
	_clear_grid()
	var sm: Node = _save()
	var completed: Array = []
	if sm != null and sm.has_method("completed_sculpts_list"):
		var v: Variant = sm.call("completed_sculpts_list")
		if v is Array:
			completed = (v as Array).duplicate()
	var prev_done: bool = true
	for e in _entries():
		var entry: Dictionary = e if e is Dictionary else {}
		var sid: String = str(entry.get("id", ""))
		var name_key: String = str(entry.get("name_key", ""))
		var story_key: String = str(entry.get("story_key", ""))
		var chapter: int = int(entry.get("chapter", 0))
		if sid == "":
			continue
		var is_done: bool = completed.has(sid)
		var is_locked: bool = not prev_done and not is_done
		var prog: float = 1.0 if is_done else 0.0
		if sm != null and sm.has_method("sculpt_progress"):
			prog = float(sm.call("sculpt_progress", sid))
		_make_card(sid, name_key, story_key, chapter, is_locked, is_done, prog)
		prev_done = is_done


func _make_card(sid: String, name_key: String, story_key: String, chapter: int, locked: bool, done: bool, prog: float) -> void:
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(320.0, 330.0)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override("panel", UITheme.panel_style(Color(1.0, 1.0, 1.0, 0.95), 20))
	_grid.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	panel.add_child(v)
	var preview: SculptPreview = SculptPreview.new()
	preview.custom_minimum_size = Vector2(150.0, 150.0)
	var sm2: Node = _save()
	if sm2 != null and sm2.has_method("get_setting"):
		preview.set_skin(str(sm2.call("get_setting", "skin", "default")))
	preview.set_sculpt(sid, 0.0 if locked else prog)
	v.add_child(preview)
	if chapter > 0:
		var chapter_text: String = _t("chapter_num")
		var chapter_label: Label = UITheme.label(chapter_text % chapter if chapter_text.contains("%d") else chapter_text + " " + str(chapter), 15, Color(0.72, 0.30, 0.45)) as Label
		chapter_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(chapter_label)
	var name_label: Label = UITheme.label(_t(name_key), 22, Color(0.16, 0.18, 0.28)) as Label
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(name_label)
	if story_key != "":
		var story_label: Label = UITheme.label(_t(story_key), 16, Color(0.45, 0.48, 0.58)) as Label
		story_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		story_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		story_label.custom_minimum_size = Vector2(240.0, 0.0)
		v.add_child(story_label)
	var status_text: String = ""
	if done:
		status_text = _t("completed")
	elif locked:
		status_text = _t("locked")
	else:
		status_text = _t("in_progress") + " " + str(int(prog * 100.0)) + "%"
	var status_label: Label = UITheme.label(status_text, 18, Color(0.42, 0.47, 0.58)) as Label
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(status_label)
	panel.gui_input.connect(_on_card_gui_input.bind(sid, done))


func _on_card_gui_input(event: InputEvent, sid: String, done: bool) -> void:
	var pressed: bool = false
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		pressed = mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT
	elif event is InputEventScreenTouch:
		pressed = (event as InputEventScreenTouch).pressed
	if pressed and done:
		_open_detail(sid)


func _open_detail(sid: String) -> void:
	_detail_sculpt_id = sid
	_rotate_on = false
	var name_key: String = ""
	var story_key: String = ""
	for e in _entries():
		if e is Dictionary and str((e as Dictionary).get("id", "")) == sid:
			name_key = str((e as Dictionary).get("name_key", ""))
			story_key = str((e as Dictionary).get("story_key", ""))
			break
	_detail_name.text = _t(name_key) if name_key != "" else sid
	_detail_status.text = _t("completed")
	_detail_story.text = _t(story_key) if story_key != "" else ""
	var sm3: Node = _save()
	if _detail_preview != null and sm3 != null and sm3.has_method("get_setting"):
		_detail_preview.set_skin(str(sm3.call("get_setting", "skin", "default")))
	if _detail_preview != null and _detail_preview.has_method("set_sculpt"):
		_detail_preview.set_sculpt(sid, 1.0)
	if _detail_preview != null and _detail_preview.has_method("set_fake_rotation"):
		_detail_preview.set_fake_rotation(false)
	_overlay.visible = true
	_animate_in(_detail_panel)
