extends Control
## Level-win modal: sculpt preview, coin reward, double / next / menu actions.

signal next_pressed
signal menu_pressed
signal double_pressed

var _built: bool = false
var _panel: PanelContainer
var _buttons: Array = []
var _preview: SculptPreview
var _title_label: Label
var _reward_label: Label
var _double_button: Button
var _next_button: Button
var _menu_button: Button
var _reward: int = 0
var _sculpt_id: String = ""
var _progress: float = 0.0
var _double_enabled: bool = true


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
	_title_label = UITheme.title_label(_t("win_title")) as Label
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_title_label)
	var preview_center := CenterContainer.new()
	v.add_child(preview_center)
	_preview = SculptPreview.new()
	_preview.custom_minimum_size = Vector2(220.0, 220.0)
	preview_center.add_child(_preview)
	_reward_label = UITheme.label("", 26, Color(0.92, 0.62, 0.12)) as Label
	_reward_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_reward_label)
	_next_button = UITheme.primary_button(_t("next")) as Button
	_next_button.pressed.connect(func() -> void: next_pressed.emit())
	v.add_child(_next_button)
	_double_button = UITheme.gold_button(_t("double_reward")) as Button
	_double_button.pressed.connect(func() -> void: double_pressed.emit())
	v.add_child(_double_button)
	_menu_button = UITheme.ghost_button(_t("menu")) as Button
	_menu_button.pressed.connect(func() -> void: menu_pressed.emit())
	v.add_child(_menu_button)
	_buttons = [_next_button, _double_button, _menu_button]


func _refresh_texts(_lang: String = "") -> void:
	if not _built:
		_build()
	_title_label.text = _t("win_title")
	_double_button.text = _t("double_reward")
	_next_button.text = _t("next")
	_menu_button.text = _t("menu")
	_update_reward_label()


func _update_reward_label() -> void:
	if _reward_label != null:
		_reward_label.text = "+" + str(_reward) + " " + _t("coins")


func setup(reward: int, sculpt_id: String, progress: float) -> void:
	_reward = reward
	_sculpt_id = sculpt_id
	_progress = progress
	if not _built:
		_build()
	var sm: Node = get_node_or_null("/root/SaveManager")
	if _preview != null and sm != null and sm.has_method("get_setting"):
		_preview.set_skin(str(sm.call("get_setting", "skin", "default")))
	if _preview != null and _preview.has_method("set_sculpt"):
		_preview.set_sculpt(sculpt_id, progress)
	_update_reward_label()


func set_reward_amount(n: int) -> void:
	_reward = n
	_update_reward_label()


func set_double_enabled(enabled: bool) -> void:
	_double_enabled = enabled
	if _double_button != null:
		_double_button.disabled = not enabled


func show_modal() -> void:
	visible = true
	if _preview != null and _preview.has_method("burst"):
		_preview.burst()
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
