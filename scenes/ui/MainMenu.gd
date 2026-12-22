extends Control
## Main menu: coins bar, sculpt preview, big Play button, gallery/shop/settings row.

signal play_pressed
signal gallery_pressed
signal shop_pressed
signal settings_pressed
signal no_ads_pressed
signal studio_pressed

var _coins_label: Label
var _coins_pill: PanelContainer
var _level_label: Label
var _title_label: Label
var _subtitle_label: Label
var _play_button: Button
var _gallery_button: Button
var _shop_button: Button
var _settings_button: Button
var _no_ads_button: Button
var _studio_button: Button
var _logo_rect: TextureRect
var _preview: SculptPreview
var _built: bool = false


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


func _spacer(min_h: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(1.0, min_h)
	c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


func _build() -> void:
	if _built:
		return
	_built = true
	var bg := ColorRect.new()
	bg.color = Color(0.153, 0.153, 0.427)  # sampled from logo artwork corner (#27276D)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	var vbox := VBoxContainer.new()
	vbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	vbox.add_theme_constant_override("separation", 12)
	add_child(vbox)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 20)
	margin.add_theme_constant_override("margin_right", 20)
	margin.add_theme_constant_override("margin_top", 16)
	margin.add_theme_constant_override("margin_bottom", 20)
	vbox.add_child(margin)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	margin.add_child(col)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 12)
	col.add_child(top)
	_coins_pill = UITheme.coins_pill(_t("coins") + " 100", true)
	_coins_label = _coins_pill.find_child("CoinsText", true, false) as Label
	top.add_child(_coins_pill)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(sp)
	_no_ads_button = UITheme.gold_button(_t("no_ads")) as Button
	_no_ads_button.custom_minimum_size = Vector2(190.0, 52.0)
	_no_ads_button.add_theme_font_size_override("font_size", 20)
	_no_ads_button.pressed.connect(func() -> void: no_ads_pressed.emit())
	top.add_child(_no_ads_button)
	col.add_child(_spacer(8.0))
	var logo_center := CenterContainer.new()
	col.add_child(logo_center)
	_logo_rect = TextureRect.new()
	_logo_rect.texture = load("res://assets/branding/logo.png") as Texture2D
	_logo_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_logo_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_logo_rect.custom_minimum_size = Vector2(360.0, 320.0)
	_logo_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	logo_center.add_child(_logo_rect)
	var center := CenterContainer.new()
	col.add_child(center)
	_preview = SculptPreview.new()
	_preview.custom_minimum_size = Vector2(400.0, 400.0)
	center.add_child(_preview)
	_level_label = UITheme.label("", 22, Color(0.85, 0.87, 1.0)) as Label
	_level_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_level_label)
	_title_label = UITheme.title_label("Color Pour") as Label
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_label.visible = false  # logo artwork carries the title; label kept hidden for refresh safety
	_subtitle_label = UITheme.label(_t("app_subtitle"), 20, Color(0.78, 0.80, 0.97)) as Label
	_subtitle_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_subtitle_label)
	col.add_child(_spacer(4.0))
	_play_button = UITheme.primary_button(_t("play")) as Button
	_play_button.custom_minimum_size = Vector2(0.0, 80.0)
	_play_button.pressed.connect(func() -> void: play_pressed.emit())
	col.add_child(_play_button)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	col.add_child(row)
	_gallery_button = UITheme.secondary_button(_t("gallery")) as Button
	_gallery_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_gallery_button.pressed.connect(func() -> void: gallery_pressed.emit())
	row.add_child(_gallery_button)
	_shop_button = UITheme.secondary_button(_t("shop")) as Button
	_shop_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_shop_button.pressed.connect(func() -> void: shop_pressed.emit())
	row.add_child(_shop_button)
	_settings_button = UITheme.secondary_button(_t("settings")) as Button
	_settings_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_settings_button.pressed.connect(func() -> void: settings_pressed.emit())
	row.add_child(_settings_button)
	_studio_button = UITheme.ghost_button(_t("studio_title"), true) as Button
	_studio_button.custom_minimum_size = Vector2(240.0, 48.0)
	_studio_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_studio_button.pressed.connect(func() -> void: studio_pressed.emit())
	col.add_child(_studio_button)
	col.add_child(_spacer(4.0))


func refresh(_lang: String = "") -> void:
	if not _built:
		_build()
	var sm: Node = _save()
	var coin_count: int = 100
	var sculpt_id: String = "mug_01"
	var progress: float = 0.0
	var no_ads: bool = false
	if sm != null:
		if sm.has_method("coins"):
			coin_count = int(sm.call("coins"))
		if sm.has_method("current_sculpt_id"):
			sculpt_id = str(sm.call("current_sculpt_id"))
		if sm.has_method("sculpt_progress"):
			progress = float(sm.call("sculpt_progress", sculpt_id))
		if sm.has_method("has_no_ads"):
			no_ads = bool(sm.call("has_no_ads"))
	UITheme.set_coins_pill(_coins_pill, _t("coins") + " " + str(coin_count))
	_no_ads_button.visible = not no_ads
	_no_ads_button.text = _t("no_ads")
	if _preview != null and _preview.has_method("set_skin") and sm != null and sm.has_method("get_setting"):
		_preview.call("set_skin", str(sm.call("get_setting", "skin", "default")))
	if _preview != null and _preview.has_method("set_sculpt"):
		_preview.set_sculpt(sculpt_id, progress)
	var next_level: int = 1
	var ids = LevelLoader.level_ids()
	if ids != null and ids.size() > 0:
		next_level = int(ids[0])
		if sm != null and sm.has_method("is_level_completed"):
			for id_v in ids:
				var lid: int = int(id_v)
				if not bool(sm.call("is_level_completed", lid)):
					next_level = lid
					break
				next_level = lid
	var fmt: String = _t("level_num")
	_level_label.text = fmt % next_level if fmt.contains("%d") else _t("level") + " " + str(next_level)
	_subtitle_label.text = _t("app_subtitle")
	_play_button.text = _t("play")
	_gallery_button.text = _t("gallery")
	_shop_button.text = _t("shop")
	_settings_button.text = _t("settings")
	_studio_button.text = _t("studio_title")
