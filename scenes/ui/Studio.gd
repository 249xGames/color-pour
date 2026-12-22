extends Control
## About-the-studio screen: brand mark, short intro, external links.

signal back_pressed

const URL_249X: String = "https://249xgames.github.io/"
const URL_SMART: String = "https://www.smart.sd"

var _built: bool = false
var _title_label: Label
var _desc_label: Label
var _back_button: Button
var _visit_249x_button: Button
var _visit_smart_button: Button
var _version_label: Label


func _ready() -> void:
	_build()
	var loc: Node = get_node_or_null("/root/LocalizationManager")
	if loc != null and loc.has_signal("language_changed"):
		loc.connect("language_changed", Callable(self, "refresh"))
	refresh()


func _t(key: String) -> String:
	var loc: Node = get_node_or_null("/root/LocalizationManager")
	if loc != null and loc.has_method("t"):
		return str(loc.call("t", key))
	return key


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
	margin.add_theme_constant_override("margin_left", 20)
	margin.add_theme_constant_override("margin_right", 20)
	margin.add_theme_constant_override("margin_top", 16)
	margin.add_theme_constant_override("margin_bottom", 20)
	root.add_child(margin)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 14)
	margin.add_child(col)
	var header := HBoxContainer.new()
	col.add_child(header)
	_back_button = UITheme.small_button(_t("back")) as Button
	_back_button.pressed.connect(func() -> void: back_pressed.emit())
	header.add_child(_back_button)
	_title_label = UITheme.title_label(_t("studio_title")) as Label
	_title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	header.add_child(_title_label)
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(1.0, 24.0)
	col.add_child(spacer)
	var logo_center := CenterContainer.new()
	col.add_child(logo_center)
	var logo := TextureRect.new()
	logo.texture = load("res://assets/branding/logo.png") as Texture2D
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.custom_minimum_size = Vector2(260.0, 260.0)
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	logo_center.add_child(logo)
	var names := UITheme.label("249X GAMES  ×  SMART", 26, Color(0.16, 0.20, 0.28)) as Label
	names.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(names)
	_desc_label = UITheme.label(_t("studio_desc"), 19, Color(0.42, 0.47, 0.58)) as Label
	_desc_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_desc_label.custom_minimum_size = Vector2(300.0, 0.0)
	col.add_child(_desc_label)
	_visit_249x_button = UITheme.secondary_button("249xgames.github.io") as Button
	_visit_249x_button.pressed.connect(func() -> void: OS.shell_open(URL_249X))
	col.add_child(_visit_249x_button)
	_visit_smart_button = UITheme.secondary_button("www.smart.sd") as Button
	_visit_smart_button.pressed.connect(func() -> void: OS.shell_open(URL_SMART))
	col.add_child(_visit_smart_button)
	_version_label = UITheme.label("", 15, Color(0.55, 0.58, 0.65)) as Label
	_version_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_version_label)


func refresh(_lang: String = "") -> void:
	if not _built:
		_build()
	_back_button.text = _t("back")
	_title_label.text = _t("studio_title")
	_desc_label.text = _t("studio_desc")
	_version_label.text = _t("version") + " 0.1.0"
