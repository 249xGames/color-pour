extends Control
## About SmartTeam + 249X Games: brand marks, professional bio, game links.

signal back_pressed

const URL_249X: String = "https://249xgames.github.io/"
const URL_SMART: String = "https://www.smart.sd"
const URL_ASTRO: String = "https://www.youtube.com/watch?v=46oMwMhx75Y"
const GAMES: Array = [
	["Bazaar Stories", "https://play.google.com/store/apps/details?id=sd.smart.bazaarstories"],
	["MathBrain: Logic & IQ Puzzles", "https://play.google.com/store/apps/details?id=sd.x249game.mathbrain"],
	["XO DASH - Glow XO Game", "https://play.google.com/store/apps/details?id=sd.x249game.tic"],
	["Chess: Puzzles & Tactics", "https://play.google.com/store/apps/details?id=sd.smart.chesspuzzel"],
	["Chess Master: Classic Board", "https://play.google.com/store/apps/details?id=com.detatech.chess"],
	["PULSE - Tap Tap Tap Reflex", "https://play.google.com/store/apps/details?id=com.smart.qrmenu"],
]

var _built: bool = false
var _title_label: Label
var _bio_label: Label
var _since_label: Label
var _games_label: Label
var _team_label: Label
var _desc_label: Label
var _games_title_label: Label
var _back_button: Button
var _visit_249x_button: Button
var _visit_smart_button: Button
var _contact_button: Button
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


func _open_url(url: String) -> void:
	OS.shell_open(url)


func _chip(text: String) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.93, 0.94, 0.99)
	sb.set_corner_radius_all(14)
	sb.set_border_width_all(1)
	sb.border_color = Color(0.80, 0.83, 0.92)
	sb.content_margin_left = 14.0
	sb.content_margin_right = 14.0
	sb.content_margin_top = 7.0
	sb.content_margin_bottom = 7.0
	p.add_theme_stylebox_override("panel", sb)
	var l: Label = UITheme.label(text, 15, Color(0.16, 0.20, 0.38)) as Label
	p.add_child(l)
	return p


func _logo_rect(path: String, min_size: Vector2) -> TextureRect:
	var rect := TextureRect.new()
	if ResourceLoader.exists(path):
		rect.texture = load(path) as Texture2D
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	rect.custom_minimum_size = min_size
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return rect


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
	col.add_theme_constant_override("separation", 10)
	margin.add_child(col)
	var parts: Dictionary = UITheme.screen_header(_t("back"), _t("studio_title"))
	col.add_child(parts["header"] as Control)
	_back_button = parts["back"] as Button
	_back_button.pressed.connect(func() -> void: back_pressed.emit())
	_title_label = parts["title"] as Label
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_child(scroll)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 12)
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(content)
	var smart_center := CenterContainer.new()
	content.add_child(smart_center)
	smart_center.add_child(_logo_rect("res://assets/branding/studio/smart_logo.png", Vector2(150.0, 150.0)))
	var smart_name := UITheme.label("SmartTeam", 28, Color(0.16, 0.20, 0.38)) as Label
	smart_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(smart_name)
	_bio_label = UITheme.label(_t("studio_bio"), 17, Color(0.30, 0.34, 0.45)) as Label
	_bio_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_bio_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_bio_label.custom_minimum_size = Vector2(300.0, 0.0)
	content.add_child(_bio_label)
	var facts := HBoxContainer.new()
	facts.alignment = BoxContainer.ALIGNMENT_CENTER
	facts.add_theme_constant_override("separation", 8)
	content.add_child(facts)
	var since_chip: PanelContainer = _chip(_t("studio_since"))
	_since_label = since_chip.get_child(0) as Label
	facts.add_child(since_chip)
	var games_chip: PanelContainer = _chip(_t("studio_games"))
	_games_label = games_chip.get_child(0) as Label
	facts.add_child(games_chip)
	_team_label = UITheme.label(_t("studio_team_line"), 20, Color(0.16, 0.20, 0.28)) as Label
	_team_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(_team_label)
	var games_center := CenterContainer.new()
	content.add_child(games_center)
	games_center.add_child(_logo_rect("res://assets/branding/studio/logo_249x.svg", Vector2(120.0, 120.0)))
	_desc_label = UITheme.label(_t("studio_desc"), 17, Color(0.42, 0.47, 0.58)) as Label
	_desc_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_desc_label.custom_minimum_size = Vector2(300.0, 0.0)
	content.add_child(_desc_label)
	_games_title_label = UITheme.label(_t("studio_games_title"), 20, Color(0.16, 0.20, 0.28)) as Label
	_games_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(_games_title_label)
	for g_v in GAMES:
		var g: Array = g_v as Array
		var b: Button = UITheme.secondary_button(str(g[0])) as Button
		b.custom_minimum_size = Vector2(0.0, 54.0)
		b.add_theme_font_size_override("font_size", 20)
		b.pressed.connect(Callable(self, "_open_url").bind(str(g[1])))
		content.add_child(b)
	var astro_spacer := Control.new()
	astro_spacer.custom_minimum_size = Vector2(1.0, 6.0)
	astro_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(astro_spacer)
	var astro_btn: Button = UITheme.gold_button("Astro Blast: Neon Shooter") as Button
	astro_btn.custom_minimum_size = Vector2(0.0, 58.0)
	astro_btn.pressed.connect(Callable(self, "_open_url").bind(URL_ASTRO))
	content.add_child(astro_btn)
	var sites := HBoxContainer.new()
	sites.add_theme_constant_override("separation", 12)
	content.add_child(sites)
	_visit_249x_button = UITheme.small_button("249xgames.github.io") as Button
	_visit_249x_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_visit_249x_button.pressed.connect(Callable(self, "_open_url").bind(URL_249X))
	sites.add_child(_visit_249x_button)
	_visit_smart_button = UITheme.small_button("www.smart.sd") as Button
	_visit_smart_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_visit_smart_button.pressed.connect(Callable(self, "_open_url").bind(URL_SMART))
	sites.add_child(_visit_smart_button)
	_contact_button = UITheme.ghost_button("info@smart.sd") as Button
	_contact_button.custom_minimum_size = Vector2(240.0, 48.0)
	_contact_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_contact_button.pressed.connect(Callable(self, "_open_url").bind("mailto:info@smart.sd"))
	content.add_child(_contact_button)
	_version_label = UITheme.label("", 15, Color(0.55, 0.58, 0.65)) as Label
	_version_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(_version_label)


func refresh(_lang: String = "") -> void:
	if not _built:
		_build()
	_back_button.text = _t("back")
	_title_label.text = _t("studio_title")
	_bio_label.text = _t("studio_bio")
	_since_label.text = _t("studio_since")
	_games_label.text = _t("studio_games")
	_team_label.text = _t("studio_team_line")
	_desc_label.text = _t("studio_desc")
	_games_title_label.text = _t("studio_games_title")
	_version_label.text = _t("version") + " 0.1.0"
