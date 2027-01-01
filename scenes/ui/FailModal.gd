extends Control
## Level-fail modal: reason text plus second-chance / retry / menu actions.

signal second_chance_pressed
signal retry_pressed
signal menu_pressed

var _built: bool = false
var _panel: PanelContainer
var _buttons: Array = []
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
	panel.custom_minimum_size = Vector2(540.0, 0.0)
	panel.add_theme_stylebox_override("panel", UITheme.panel_style(Color(1.0, 1.0, 1.0, 0.97), 28))
	center.add_child(panel)
	_panel = panel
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
	_reason_label.custom_minimum_size = Vector2(260.0, 0.0)
	v.add_child(_reason_label)
	_second_button = UITheme.primary_button(_t("second_chance")) as Button
	_second_button.pressed.connect(func() -> void: second_chance_pressed.emit())
	v.add_child(_second_button)
	_retry_button = UITheme.secondary_button(_t("retry")) as Button
	_retry_button.pressed.connect(func() -> void: retry_pressed.emit())
	v.add_child(_retry_button)
	_menu_button = UITheme.ghost_button(_t("menu")) as Button
	_menu_button.pressed.connect(func() -> void: menu_pressed.emit())
	v.add_child(_menu_button)
	_buttons = [_second_button, _retry_button, _menu_button]


## A paid second chance is a rewarded ad; say so, the same way the boosters and
## the fallback modal do, instead of offering it as if it were free.
func _second_text() -> String:
	if _second_free:
		return _t("second_chance_free")
	return _t("second_chance") + " \u25b6"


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
	_second_button.text = _second_text()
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
	_second_button.text = _second_text()


func show_modal() -> void:
	visible = true
	_animate_in()

func _reduced() -> bool:
	var sm: Node = get_node_or_null("/root/SaveManager")
	if sm != null and sm.has_method("get_setting"):
		return bool(sm.call("get_setting", "reduced_motion", false))
	return false


func _animate_in() -> void:
	if _panel == null or _reduced():
		return
	await get_tree().process_frame
	if not is_instance_valid(_panel) or not visible:
		return
	_panel.pivot_offset = _panel.size * 0.5
	_panel.scale = Vector2(0.92, 0.92)
	_panel.modulate.a = 0.0
	for b_v in _buttons:
		var b: Button = b_v as Button
		if b != null:
			b.modulate.a = 0.0
	var tw: Tween = create_tween()
	tw.set_parallel(true)
	tw.tween_property(_panel, "scale", Vector2.ONE, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_panel, "modulate:a", 1.0, 0.18)
	for i in _buttons.size():
		var btn: Button = _buttons[i] as Button
		if btn != null:
			tw.tween_property(btn, "modulate:a", 1.0, 0.16).set_delay(0.06 + float(i) * 0.06)



func hide_modal() -> void:
	visible = false
