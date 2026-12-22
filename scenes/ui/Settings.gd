extends Control
## Settings: audio/haptics/motion toggles, language, skin, restore, reset save.

signal back_pressed

var _built: bool = false
var _back_button: Button
var _title_label: Label
var _toggles: Dictionary = {}
var _toggle_rows: Dictionary = {}
var _lang_buttons: Dictionary = {}
var _skin_label: Label
var _restore_button: Button
var _reset_button: Button
var _reset_armed: bool = false
var _version_label: Label
var _rows_box: VBoxContainer


func _ready() -> void:
	_build()
	var loc: Node = get_node_or_null("/root/LocalizationManager")
	if loc != null and loc.has_signal("language_changed"):
		loc.connect("language_changed", Callable(self, "refresh"))
	var sm: Node = get_node_or_null("/root/SaveManager")
	if sm != null:
		if sm.has_signal("settings_changed"):
			sm.connect("settings_changed", Callable(self, "refresh"))
		if sm.has_signal("save_changed"):
			sm.connect("save_changed", Callable(self, "refresh"))
	refresh()


func _save() -> Node:
	return get_node_or_null("/root/SaveManager")


func _t(key: String) -> String:
	var loc: Node = get_node_or_null("/root/LocalizationManager")
	if loc != null and loc.has_method("t"):
		return str(loc.call("t", key))
	return key


func _get_setting(key: String, default_value: Variant) -> Variant:
	var sm: Node = _save()
	if sm != null and sm.has_method("get_setting"):
		return sm.call("get_setting", key, default_value)
	return default_value


func _set_setting(key: String, value: Variant) -> void:
	var sm: Node = _save()
	if sm != null and sm.has_method("set_setting"):
		sm.call("set_setting", key, value)


func _card() -> PanelContainer:
	var p := PanelContainer.new()
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.add_theme_stylebox_override("panel", UITheme.panel_style(Color(1.0, 1.0, 1.0, 0.95), 18))
	return p


func _make_toggle_row(key: String, label_key: String, desc_key: String = "") -> void:
	var card: PanelContainer = _card()
	card.set_meta("desc_key", desc_key)
	_toggle_rows[key] = card
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 16)
	m.add_theme_constant_override("margin_right", 16)
	m.add_theme_constant_override("margin_top", 12)
	m.add_theme_constant_override("margin_bottom", 12)
	card.add_child(m)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	m.add_child(row)
	var text_col := VBoxContainer.new()
	text_col.add_theme_constant_override("separation", 2)
	text_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text_col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(text_col)
	var lab: Label = UITheme.label(_t(label_key), 22, Color(0.16, 0.18, 0.28)) as Label
	lab.name = "RowLabel"
	lab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text_col.add_child(lab)
	if desc_key != "":
		var desc: Label = UITheme.label(_t(desc_key), 16, Color(0.42, 0.45, 0.55)) as Label
		desc.name = "RowDesc"
		desc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		text_col.add_child(desc)
	var cb: Button = UITheme.toggle_button()
	cb.toggled.connect(_on_toggle.bind(key))
	row.add_child(cb)
	_toggles[key] = cb
	_rows_box.add_child(card)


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
	col.add_theme_constant_override("separation", 12)
	margin.add_child(col)
	var parts: Dictionary = UITheme.screen_header(_t("back"), _t("settings"))
	col.add_child(parts["header"] as Control)
	_back_button = parts["back"] as Button
	_back_button.pressed.connect(func() -> void: back_pressed.emit())
	_title_label = parts["title"] as Label
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(scroll)
	var content := VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 10)
	scroll.add_child(content)
	_rows_box = VBoxContainer.new()
	_rows_box.add_theme_constant_override("separation", 10)
	content.add_child(_rows_box)
	_make_toggle_row("music", "music")
	_make_toggle_row("sfx", "sound")
	_make_toggle_row("haptics", "haptics")
	_make_toggle_row("reduced_motion", "reduced_motion")
	_make_toggle_row("notifications_enabled", "notifications", "notifications_desc")
	# Language row.
	var lang_card: PanelContainer = _card()
	content.add_child(lang_card)
	var lm := MarginContainer.new()
	lm.add_theme_constant_override("margin_left", 16)
	lm.add_theme_constant_override("margin_right", 16)
	lm.add_theme_constant_override("margin_top", 10)
	lm.add_theme_constant_override("margin_bottom", 10)
	lang_card.add_child(lm)
	var lang_col := VBoxContainer.new()
	lang_col.add_theme_constant_override("separation", 10)
	lm.add_child(lang_col)
	var lang_label: Label = UITheme.label(_t("language"), 22, Color(0.16, 0.18, 0.28)) as Label
	lang_label.name = "LangLabel"
	lang_col.add_child(lang_label)
	var lang_row := HBoxContainer.new()
	lang_row.add_theme_constant_override("separation", 8)
	lang_col.add_child(lang_row)
	for opt_v in [["ar", "عربي"], ["en", "EN"], ["es", "ES"], ["zh", "中文"], ["hi", "हि"]]:
		var opt: Array = opt_v as Array
		var code: String = str(opt[0])
		var b: Button = UITheme.chip_button(str(opt[1])) as Button
		b.custom_minimum_size = Vector2(0.0, 52.0)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(Callable(self, "_on_language_pressed").bind(code))
		lang_row.add_child(b)
		_lang_buttons[code] = b
	# Skin row.
	var skin_card: PanelContainer = _card()
	content.add_child(skin_card)
	var sm2 := MarginContainer.new()
	sm2.add_theme_constant_override("margin_left", 16)
	sm2.add_theme_constant_override("margin_right", 16)
	sm2.add_theme_constant_override("margin_top", 12)
	sm2.add_theme_constant_override("margin_bottom", 12)
	skin_card.add_child(sm2)
	_skin_label = UITheme.label("", 22, Color(0.16, 0.18, 0.28)) as Label
	sm2.add_child(_skin_label)
	_restore_button = UITheme.secondary_button(_t("restore")) as Button
	_restore_button.pressed.connect(_on_restore_pressed)
	content.add_child(_restore_button)
	var reset_spacer := Control.new()
	reset_spacer.custom_minimum_size = Vector2(1.0, 16.0)
	reset_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(reset_spacer)
	_reset_button = UITheme.danger_button(_t("reset_save")) as Button
	_reset_button.pressed.connect(_on_reset_pressed)
	content.add_child(_reset_button)
	_version_label = UITheme.label("v0.1.0", 16, Color(0.55, 0.58, 0.66)) as Label
	_version_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(_version_label)


func _on_toggle(value: bool, key: String) -> void:
	var cb: Button = _toggles.get(key) as Button
	if cb != null:
		cb.text = "✓" if value else "—"
	if key == "notifications_enabled":
		# NotificationsManager owns the side effects (permission request on
		# enable, topic unsubscribe + FCM auto-init off on disable) and saves
		# the setting itself.
		var nm: Node = get_node_or_null("/root/NotificationsManager")
		if nm != null and nm.has_method("set_enabled"):
			nm.call("set_enabled", value)
			return
	_set_setting(key, value)


func _on_language_pressed(l: String) -> void:
	var loc: Node = get_node_or_null("/root/LocalizationManager")
	if loc != null and loc.has_method("set_language"):
		loc.call("set_language", l)
	refresh()


func _on_restore_pressed() -> void:
	var iap: Node = get_node_or_null("/root/IAPManager")
	if iap != null and iap.has_method("restore_purchases"):
		iap.call("restore_purchases")


func _on_reset_pressed() -> void:
	if not _reset_armed:
		_reset_armed = true
		UITheme.paint_danger(_reset_button, true)
		_reset_button.text = _t("reset_confirm")
		if is_inside_tree():
			get_tree().create_timer(3.0).timeout.connect(_disarm_reset)
		return
	_reset_armed = false
	UITheme.paint_danger(_reset_button, false)
	_reset_button.text = _t("reset_save")
	var sm: Node = _save()
	if sm != null and sm.has_method("reset_save"):
		sm.call("reset_save")
	refresh()


func _disarm_reset() -> void:
	if _reset_armed:
		_reset_armed = false
		UITheme.paint_danger(_reset_button, false)
		_reset_button.text = _t("reset_save")


func refresh(_arg: String = "") -> void:
	if not _built:
		_build()
	_back_button.text = _t("back")
	_title_label.text = _t("settings")
	var keys: Array[String] = ["music", "sfx", "haptics", "reduced_motion", "notifications_enabled"]
	var label_keys: Dictionary = {
		"music": "music",
		"sfx": "sound",
		"haptics": "haptics",
		"reduced_motion": "reduced_motion",
		"notifications_enabled": "notifications",
	}
	for key in keys:
		var cb: Button = _toggles.get(key) as Button
		if cb != null:
			var on: bool = bool(_get_setting(key, true))
			cb.set_pressed_no_signal(on)
			cb.text = "✓" if on else "—"
		var card: PanelContainer = _toggle_rows.get(key) as PanelContainer
		if card != null:
			var lab: Label = card.find_child("RowLabel", true, false) as Label
			if lab != null:
				lab.text = _t(str(label_keys[key]))
			var desc_key: String = str(card.get_meta("desc_key", "")) if card.has_meta("desc_key") else ""
			if desc_key != "":
				var desc: Label = card.find_child("RowDesc", true, false) as Label
				if desc != null:
					desc.text = _t(desc_key)
	var lang_label: Label = find_child("LangLabel", true, false) as Label
	if lang_label != null:
		lang_label.text = _t("language")
	var cur_lang: String = "en"
	var loc: Node = get_node_or_null("/root/LocalizationManager")
	if loc != null and loc.has_method("lang"):
		cur_lang = str(loc.call("lang"))
	for code_v in _lang_buttons.keys():
		var lb: Button = _lang_buttons[code_v] as Button
		if lb != null:
			UITheme.paint_selected(lb, str(code_v) == cur_lang)
	var skin: String = str(_get_setting("skin", "default"))
	if skin == "":
		skin = "default"
	_skin_label.text = _t("skin") + ": " + _t("skin_" + skin)
	_restore_button.text = _t("restore")
	if not _reset_armed:
		UITheme.paint_danger(_reset_button, false)
		_reset_button.text = _t("reset_save")
