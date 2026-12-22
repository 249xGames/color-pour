extends Control
## First-launch flow: pick a language (auto-detected suggestion), then age.
## Both answers persist via SaveManager; age drives AdsManager.age_group().

signal completed

const LANG_OPTIONS: Array = [["ar", "العربية"], ["en", "English"], ["es", "Español"], ["zh", "中文"], ["hi", "हिन्दी"]]

var _built: bool = false
var _step: int = 0
var _detected: String = "en"
var _chosen_lang: String = ""
var _prompt_label: Label
var _lang_box: VBoxContainer
var _rec_labels: Dictionary = {}
var _age_box: VBoxContainer
var _age_edit: LineEdit
var _age_error_label: Label
var _age_confirm_button: Button
var _age_back_button: Button


func _ready() -> void:
	_detected = _detect_lang()
	_build()
	var loc: Node = get_node_or_null("/root/LocalizationManager")
	if loc != null and loc.has_signal("language_changed"):
		loc.connect("language_changed", Callable(self, "_refresh_texts"))
	_show_step(0)


func _t(key: String) -> String:
	var loc: Node = get_node_or_null("/root/LocalizationManager")
	if loc != null and loc.has_method("t"):
		return str(loc.call("t", key))
	return key


func _detect_lang() -> String:
	var loc: Node = get_node_or_null("/root/LocalizationManager")
	if loc != null and loc.has_method("lang"):
		var v: String = str(loc.call("lang"))
		for opt_v in LANG_OPTIONS:
			if str((opt_v as Array)[0]) == v:
				return v
	for opt_v in LANG_OPTIONS:
		var code: String = str((opt_v as Array)[0])
		if OS.get_locale().begins_with(code):
			return code
	return "en"


func _build() -> void:
	if _built:
		return
	_built = true
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	margin.add_theme_constant_override("margin_left", 28)
	margin.add_theme_constant_override("margin_right", 28)
	margin.add_theme_constant_override("margin_top", 40)
	margin.add_theme_constant_override("margin_bottom", 40)
	add_child(margin)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 16)
	margin.add_child(col)
	var title := UITheme.title_label("Color Pour") as Label
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(title)
	_prompt_label = UITheme.label("", 24, Color(0.16, 0.20, 0.28)) as Label
	_prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_prompt_label)
	_lang_box = VBoxContainer.new()
	_lang_box.add_theme_constant_override("separation", 10)
	col.add_child(_lang_box)
	for opt_v in LANG_OPTIONS:
		var opt: Array = opt_v as Array
		var code: String = str(opt[0])
		var caption: String = str(opt[1])
		var opt_box := VBoxContainer.new()
		opt_box.add_theme_constant_override("separation", 2)
		_lang_box.add_child(opt_box)
		var b: Button = (UITheme.primary_button(caption) if code == _detected else UITheme.secondary_button(caption)) as Button
		b.custom_minimum_size = Vector2(0.0, 60.0)
		b.pressed.connect(Callable(self, "_select_language").bind(code))
		opt_box.add_child(b)
		var rec: Label = UITheme.label(_t("recommended"), 15, Color(0.72, 0.30, 0.45)) as Label
		rec.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		rec.visible = code == _detected
		opt_box.add_child(rec)
		_rec_labels[code] = rec
	_age_box = VBoxContainer.new()
	_age_box.add_theme_constant_override("separation", 12)
	_age_box.visible = false
	col.add_child(_age_box)
	var age_center := CenterContainer.new()
	_age_box.add_child(age_center)
	_age_edit = LineEdit.new()
	_age_edit.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_age_edit.add_theme_font_size_override("font_size", 34)
	_age_edit.custom_minimum_size = Vector2(220.0, 68.0)
	_age_edit.max_length = 3
	_age_edit.placeholder_text = _t("age_placeholder")
	_age_edit.text_changed.connect(_on_age_text_changed)
	age_center.add_child(_age_edit)
	_age_error_label = UITheme.label(_t("age_invalid"), 16, Color(0.85, 0.30, 0.30)) as Label
	_age_error_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_age_error_label.visible = false
	_age_box.add_child(_age_error_label)
	_age_confirm_button = UITheme.primary_button(_t("continue_")) as Button
	_age_confirm_button.custom_minimum_size = Vector2(0.0, 64.0)
	_age_confirm_button.disabled = true
	_age_confirm_button.pressed.connect(_confirm_age)
	_age_box.add_child(_age_confirm_button)
	_age_back_button = UITheme.ghost_button(_t("back")) as Button
	_age_back_button.pressed.connect(func() -> void: _show_step(0))
	_age_box.add_child(_age_back_button)


func _refresh_texts(_lang: String = "") -> void:
	if not _built:
		_build()
	_prompt_label.text = _t("choose_age") if _step == 1 else _t("choose_language")
	for code_v in _rec_labels.keys():
		var rec_l: Label = _rec_labels[code_v] as Label
		if rec_l != null:
			rec_l.visible = str(code_v) == _detected
			rec_l.text = _t("recommended")
	_age_edit.placeholder_text = _t("age_placeholder")
	_age_error_label.text = _t("age_invalid")
	_age_confirm_button.text = _t("continue_")
	_age_back_button.text = _t("back")


func _show_step(step: int) -> void:
	_step = step
	if _lang_box != null:
		_lang_box.visible = step == 0
	if _age_box != null:
		_age_box.visible = step == 1
	_refresh_texts()
	if step == 1 and _age_edit != null:
		_age_edit.call_deferred("grab_focus")


func _select_language(lang: String) -> void:
	_chosen_lang = lang
	var loc: Node = get_node_or_null("/root/LocalizationManager")
	if loc != null and loc.has_method("set_language"):
		loc.call("set_language", lang)
	_show_step(1)


func _is_valid_age() -> bool:
	var txt: String = _age_edit.text.strip_edges() if _age_edit != null else ""
	if txt == "":
		return false
	var v: int = int(txt)
	return v >= 3 and v <= 120


func _on_age_text_changed(new_text: String) -> void:
	var filtered: String = ""
	for i in new_text.length():
		var ch: String = new_text[i]
		if ch >= "0" and ch <= "9":
			filtered += ch
	if filtered != new_text:
		_age_edit.text = filtered
		_age_edit.caret_column = filtered.length()
	_age_confirm_button.disabled = not _is_valid_age()
	if _is_valid_age():
		_age_error_label.visible = false


func _confirm_age() -> void:
	if not _is_valid_age():
		_age_error_label.visible = true
		return
	var age_value: int = int(_age_edit.text.strip_edges())
	var sm: Node = get_node_or_null("/root/SaveManager")
	if sm != null and sm.has_method("set_setting"):
		sm.call("set_setting", "age", age_value)
		sm.call("set_setting", "onboarding_done", true)
	var ads: Node = get_node_or_null("/root/AdsManager")
	if ads != null and ads.has_method("configure_for_age"):
		ads.call("configure_for_age", age_value)
	completed.emit()
