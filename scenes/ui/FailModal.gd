extends Control
## Level-fail modal: reason text plus second-chance / retry / menu actions.

signal second_chance_pressed
signal retry_pressed
signal menu_pressed

var _built: bool = false
var _title_label: Label
var _reason_label: Label
var _second_button: Button
var _retry_button: Button
var _menu_button: Button
var _reason_key: String = "reason_overflow"
var _second_free: bool = false


func _ready() -> void:
	_build()
	var loc: Node = get_node_or_null("/root/LocalizationManager")
	if loc != null and loc.has_signal("language_changed"):
		loc.connect("language_changed", Callable(self, "_refresh_texts"))
	_refresh_texts()


func _t(key: String) -> String:
	var loc: Node = get_node_or_null("/root/LocalizationManager")
	if loc != null and loc.has_method("t"):
		return str(loc.call("t", key))
	return key


func _build() -> void:
	if _built:
		return
	_built = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0.0, 0.0, 0.0, 0.45)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UITheme.panel_style(Color(1.0, 1.0, 1.0, 0.97), 24))
	center.add_child(panel)
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 24)
	m.add_theme_constant_override("margin_right", 24)
	m.add_theme_constant_override("margin_top", 20)
	m.add_theme_constant_override("margin_bottom", 20)
	panel.add_child(m)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	m.add_child(v)
	_title_label = UITheme.title_label(_t("fail_title")) as Label
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_title_label)
	_reason_label = UITheme.label(_t("reason_overflow"), 22, Color(0.42, 0.47, 0.58)) as Label
	_reason_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_reason_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(_reason_label)
	_second_button = UITheme.primary_button(_t("second_chance")) as Button
	_second_button.pressed.connect(func() -> void: second_chance_pressed.emit())
	v.add_child(_second_button)
	_retry_button = UITheme.secondary_button(_t("retry")) as Button
	_retry_button.pressed.connect(func() -> void: retry_pressed.emit())
	v.add_child(_retry_button)
	_menu_button = UITheme.small_button(_t("menu")) as Button
	_menu_button.pressed.connect(func() -> void: menu_pressed.emit())
	v.add_child(_menu_button)


func _normalized_key() -> String:
	var k: String = _reason_key
	if not k.begins_with("reason_"):
		k = "reason_" + k
	return k


func _refresh_texts(_lang: String = "") -> void:
	if not _built:
		_build()
	_title_label.text = _t("fail_title")
	_reason_label.text = _t(_normalized_key())
	_second_button.text = _t("second_chance_free") if _second_free else _t("second_chance")
	_retry_button.text = _t("retry")
	_menu_button.text = _t("menu")


func setup(reason_key: String) -> void:
	_reason_key = reason_key
	if not _built:
		_build()
	_reason_label.text = _t(_normalized_key())


func set_second_chance_free(free: bool) -> void:
	_second_free = free
	if not _built:
		_build()
	_second_button.text = _t("second_chance_free") if free else _t("second_chance")


func show_modal() -> void:
	visible = true


func hide_modal() -> void:
	visible = false
