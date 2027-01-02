extends Control
## Shop: remove-ads card, purchasable skins, restore purchases.

signal back_pressed

const SKU_NO_ADS := "colorpour.no_ads"
const SKU_PASTEL := "colorpour.skin_pastel"
const SKU_NEON := "colorpour.skin_neon"
const SKU_CRYSTAL := "colorpour.skin_crystal"
const COIN_PRICES: Dictionary = {"pastel": 1500, "neon": 4000, "crystal": 8000}

var _built: bool = false
var _back_button: Button
var _title_label: Label
var _no_ads_title: Label
var _no_ads_desc: Label
var _no_ads_state: Label
var _no_ads_buy: Button
var _restore_button: Button
var _restore_label: Label
var _themes_header: Label
var _themes_box: VBoxContainer
var _skins_header: Label
var _coins_pill: PanelContainer
var _skins_box: VBoxContainer
var _restore_requested: bool = false


func _ready() -> void:
	_build()
	var loc: Node = get_node_or_null("/root/LocalizationManager")
	if loc != null and loc.has_signal("language_changed"):
		loc.connect("language_changed", Callable(self, "refresh"))
	_connect_iap_signals()
	refresh()
	# Prices/ownership come from Play at runtime; re-query now that the
	# shop is open in case the startup query raced ahead of this screen.
	var iap: Node = _iap()
	if iap != null and iap.has_method("refresh_store"):
		iap.call("refresh_store")


func _connect_iap_signals() -> void:
	var iap: Node = _iap()
	if iap == null:
		return
	var pairs: Array = [
		["purchase_completed", Callable(self, "_on_iap_completed")],
		["purchase_failed", Callable(self, "_on_iap_failed")],
		["purchases_restored", Callable(self, "_on_iap_restored")],
		["products_updated", Callable(self, "_on_iap_products_updated")],
	]
	for pair_v in pairs:
		var pair: Array = pair_v as Array
		var sig := StringName(str(pair[0]))
		var cb: Callable = pair[1] as Callable
		if iap.has_signal(sig) and not iap.is_connected(sig, cb):
			iap.connect(sig, cb)


func _show_status(text: String) -> void:
	_restore_label.text = text
	_restore_label.visible = true


func _skin_key_for_sku(sku: String) -> String:
	match sku:
		SKU_PASTEL:
			return "pastel"
		SKU_NEON:
			return "neon"
		SKU_CRYSTAL:
			return "crystal"
	return ""


## The ONLY grant path for store purchases: Play reported PURCHASED and
## IAPManager acknowledged it. Selecting the bought skin happens here,
## never on the Buy button press.
func _on_iap_completed(sku: String) -> void:
	var key: String = _skin_key_for_sku(sku)
	if not key.is_empty():
		var sm: Node = _save()
		if sm != null and sm.has_method("set_setting"):
			sm.call("set_setting", "skin", key)
	_play_coin()
	_restore_label.visible = false
	refresh()


func _on_iap_failed(_sku: String, _reason: String) -> void:
	_show_status(_t("purchase_failed"))


func _on_iap_restored(_owned: Array) -> void:
	var was_requested: bool = _restore_requested
	_restore_requested = false
	refresh()
	if was_requested:
		_show_status(_t("purchases_restored"))


func _on_iap_products_updated() -> void:
	refresh()


func _save() -> Node:
	return get_node_or_null("/root/SaveManager")


func _iap() -> Node:
	return get_node_or_null("/root/IAPManager")


func _t(key: String) -> String:
	var loc: Node = get_node_or_null("/root/LocalizationManager")
	if loc != null and loc.has_method("t"):
		return str(loc.call("t", key))
	return key


func _price(sku: String) -> String:
	var iap: Node = _iap()
	if iap != null and iap.has_method("price_text"):
		return str(iap.call("price_text", sku))
	return ""


func _play_coin() -> void:
	var audio: Node = get_node_or_null("/root/AudioManager")
	if audio != null and audio.has_method("play_coin"):
		audio.call("play_coin")


func _card() -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UITheme.panel_style(Color(1.0, 1.0, 1.0, 0.95), 20))
	return p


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
	_coins_pill = UITheme.coins_pill("● 0")
	var parts: Dictionary = UITheme.screen_header(_t("back"), _t("shop"), _coins_pill)
	col.add_child(parts["header"] as Control)
	_back_button = parts["back"] as Button
	_back_button.pressed.connect(func() -> void: back_pressed.emit())
	_title_label = parts["title"] as Label
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(scroll)
	var content := VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 12)
	scroll.add_child(content)
	# Remove-ads card.
	var ad_card: PanelContainer = _card()
	content.add_child(ad_card)
	var ad_margin := MarginContainer.new()
	ad_margin.add_theme_constant_override("margin_left", 18)
	ad_margin.add_theme_constant_override("margin_right", 18)
	ad_margin.add_theme_constant_override("margin_top", 16)
	ad_margin.add_theme_constant_override("margin_bottom", 16)
	ad_card.add_child(ad_margin)
	var ad_v := VBoxContainer.new()
	ad_v.add_theme_constant_override("separation", 8)
	ad_margin.add_child(ad_v)
	_no_ads_title = UITheme.label(_t("no_ads"), 26, Color(0.16, 0.18, 0.28)) as Label
	ad_v.add_child(_no_ads_title)
	_no_ads_desc = UITheme.label(_t("no_ads_desc"), 18, Color(0.42, 0.47, 0.58)) as Label
	_no_ads_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ad_v.add_child(_no_ads_desc)
	_no_ads_state = UITheme.label("", 20, Color(0.3, 0.35, 0.5)) as Label
	ad_v.add_child(_no_ads_state)
	_no_ads_buy = UITheme.primary_button(_t("buy")) as Button
	_no_ads_buy.pressed.connect(_on_buy_no_ads)
	ad_v.add_child(_no_ads_buy)
	_restore_button = UITheme.ghost_button(_t("restore")) as Button
	_restore_button.pressed.connect(_on_restore_pressed)
	content.add_child(_restore_button)
	_restore_label = UITheme.label("", 18, Color(0.3, 0.35, 0.5)) as Label
	_restore_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_restore_label.visible = false
	content.add_child(_restore_label)
	_themes_header = UITheme.label(_t("tube_theme"), 28, Color(0.16, 0.18, 0.28)) as Label
	content.add_child(_themes_header)
	_themes_box = VBoxContainer.new()
	_themes_box.add_theme_constant_override("separation", 8)
	content.add_child(_themes_box)
	_skins_header = UITheme.label(_t("skin"), 28, Color(0.16, 0.18, 0.28)) as Label
	content.add_child(_skins_header)
	_skins_box = VBoxContainer.new()
	_skins_box.add_theme_constant_override("separation", 8)
	content.add_child(_skins_box)


func _clear_box(box: Container) -> void:
	while box.get_child_count() > 0:
		var c: Node = box.get_child(0)
		box.remove_child(c)
		c.free()


func refresh(_lang: String = "") -> void:
	if not _built:
		_build()
	_back_button.text = _t("back")
	_title_label.text = _t("shop")
	_no_ads_title.text = _t("no_ads")
	_no_ads_desc.text = _t("no_ads_desc")
	_restore_button.text = _t("restore")
	_themes_header.text = _t("tube_theme")
	_clear_box(_themes_box)
	for theme_key: String in TubeTheme.keys():
		_add_theme_row(theme_key)
	_skins_header.text = _t("skin")
	UITheme.set_coins_pill(_coins_pill, "● " + str(_coins()))
	var sm: Node = _save()
	var no_ads: bool = false
	var skin: String = "default"
	if sm != null:
		if sm.has_method("has_no_ads"):
			no_ads = bool(sm.call("has_no_ads"))
		if sm.has_method("get_setting"):
			skin = str(sm.call("get_setting", "skin", "default"))
	if skin == "":
		skin = "default"
	if no_ads:
		_no_ads_state.text = _t("owned")
		_no_ads_buy.visible = false
	else:
		_no_ads_state.text = ""
		_no_ads_buy.visible = true
		_no_ads_buy.text = _t("buy") + " " + _price(SKU_NO_ADS)
	_clear_box(_skins_box)
	_add_skin_row("default", "", skin)
	_add_skin_row("pastel", SKU_PASTEL, skin)
	_add_skin_row("neon", SKU_NEON, skin)
	_add_skin_row("crystal", SKU_CRYSTAL, skin)


## One row per tube theme: a live preview drawn by TubeNode itself, so what the
## player sees here is the shape they get on the board.
func _add_theme_row(key: String) -> void:
	var card: PanelContainer = _card()
	_themes_box.add_child(card)
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 16)
	m.add_theme_constant_override("margin_right", 16)
	m.add_theme_constant_override("margin_top", 14)
	m.add_theme_constant_override("margin_bottom", 14)
	card.add_child(m)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	m.add_child(col)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	col.add_child(row)
	var preview := TubeNode.new()
	preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	preview.custom_minimum_size = Vector2(58.0, 108.0)
	preview.size = Vector2(58.0, 108.0)
	preview.capacity = 4
	preview.skin = _current_skin()
	preview.tube_theme = key
	preview.display_layers = ["berry", "mango", "mint", "sky"]
	row.add_child(preview)
	var name_label: Label = UITheme.label(_t("theme_" + key), 24, Color(0.16, 0.18, 0.28)) as Label
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(name_label)
	if key == _current_theme():
		var active_chip := PanelContainer.new()
		active_chip.add_theme_stylebox_override("panel", UITheme.flat_style(Color(0.85, 0.96, 0.88), 14, 2, Color(0.14, 0.55, 0.28, 0.55)))
		var active: Label = UITheme.label(_t("selected"), 18, Color(0.10, 0.42, 0.20)) as Label
		active.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		active.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		active_chip.add_child(active)
		row.add_child(active_chip)
		return
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 10)
	col.add_child(actions)
	if _owns_theme(key):
		var b: Button = UITheme.secondary_button(_t("select")) as Button
		b.custom_minimum_size = Vector2(0.0, 56.0)
		b.add_theme_font_size_override("font_size", 22)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(_on_select_theme.bind(key))
		actions.add_child(b)
	else:
		var price: int = TubeTheme.coin_price(key)
		var b2: Button = UITheme.gold_button(_coin_price_text(price)) as Button
		b2.custom_minimum_size = Vector2(0.0, 56.0)
		b2.add_theme_font_size_override("font_size", 21)
		b2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b2.disabled = _coins() < price
		b2.pressed.connect(_on_buy_theme_coins.bind(key, price))
		actions.add_child(b2)


func _current_skin() -> String:
	var sm: Node = _save()
	if sm != null and sm.has_method("get_setting"):
		return str(sm.call("get_setting", "skin", "default"))
	return "default"


func _current_theme() -> String:
	var sm: Node = _save()
	if sm != null and sm.has_method("get_setting"):
		return TubeTheme.normalize(str(sm.call("get_setting", "tube_theme", TubeTheme.DEFAULT_KEY)))
	return TubeTheme.DEFAULT_KEY


func _owns_theme(key: String) -> bool:
	if key == TubeTheme.DEFAULT_KEY:
		return true
	var sm: Node = _save()
	if sm == null or not sm.has_method("get_setting"):
		return false
	var owned: Array = sm.call("get_setting", "owned_themes", [TubeTheme.DEFAULT_KEY])
	return owned.has(key)


func _on_select_theme(key: String) -> void:
	var sm: Node = _save()
	if sm != null and sm.has_method("set_setting"):
		sm.call("set_setting", "tube_theme", key)
	_play_coin()
	refresh()


func _on_buy_theme_coins(key: String, price: int) -> void:
	var sm: Node = _save()
	if sm == null or not sm.has_method("spend_coins"):
		return
	if not bool(sm.call("spend_coins", price)):
		refresh()
		return
	if sm.has_method("get_setting") and sm.has_method("set_setting"):
		var owned: Array = sm.call("get_setting", "owned_themes", [TubeTheme.DEFAULT_KEY])
		if not owned.has(key):
			owned.append(key)
		sm.call("set_setting", "owned_themes", owned)
		sm.call("set_setting", "tube_theme", key)
	_play_coin()
	refresh()


func _add_skin_row(key: String, sku: String, active_skin: String) -> void:
	var card: PanelContainer = _card()
	_skins_box.add_child(card)
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 16)
	m.add_theme_constant_override("margin_right", 16)
	m.add_theme_constant_override("margin_top", 14)
	m.add_theme_constant_override("margin_bottom", 14)
	card.add_child(m)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	m.add_child(col)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	col.add_child(row)
	var name_label: Label = UITheme.label(_t("skin_" + key), 24, Color(0.16, 0.18, 0.28)) as Label
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(name_label)
	var chips := HBoxContainer.new()
	chips.add_theme_constant_override("separation", 5)
	for cid_v in ["berry", "mango", "mint", "sky"]:
		var chip := PanelContainer.new()
		var cs := StyleBoxFlat.new()
		cs.bg_color = PourColorPalette.color_of(str(cid_v), key)
		cs.set_corner_radius_all(7)
		chip.add_theme_stylebox_override("panel", cs)
		chip.custom_minimum_size = Vector2(22.0, 22.0)
		chips.add_child(chip)
	row.add_child(chips)
	if key == active_skin:
		var active_chip := PanelContainer.new()
		active_chip.add_theme_stylebox_override("panel", UITheme.flat_style(Color(0.85, 0.96, 0.88), 14, 2, Color(0.14, 0.55, 0.28, 0.55)))
		var active: Label = UITheme.label(_t("selected"), 18, Color(0.10, 0.42, 0.20)) as Label
		active.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		active.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		active_chip.add_child(active)
		row.add_child(active_chip)
		return
	var owned: bool = key == "default"
	if not owned and sku != "":
		var iap: Node = _iap()
		if iap != null and iap.has_method("is_owned"):
			owned = bool(iap.call("is_owned", sku))
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 10)
	col.add_child(actions)
	if owned:
		var b: Button = UITheme.secondary_button(_t("select")) as Button
		b.custom_minimum_size = Vector2(0.0, 56.0)
		b.add_theme_font_size_override("font_size", 22)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(_on_select_skin.bind(key))
		actions.add_child(b)
	else:
		var b2: Button = UITheme.secondary_button(_t("buy") + " " + _price(sku)) as Button
		b2.custom_minimum_size = Vector2(0.0, 56.0)
		b2.add_theme_font_size_override("font_size", 21)
		b2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b2.pressed.connect(_on_buy_skin.bind(sku, key))
		actions.add_child(b2)
		var price: int = int(COIN_PRICES.get(key, 0))
		if price > 0:
			var b3: Button = UITheme.gold_button(_coin_price_text(price)) as Button
			b3.custom_minimum_size = Vector2(0.0, 56.0)
			b3.add_theme_font_size_override("font_size", 21)
			b3.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b3.pressed.connect(_on_buy_skin_coins.bind(sku, key, price))
			b3.disabled = _coins() < price
			actions.add_child(b3)


func _coins() -> int:
	var sm: Node = _save()
	if sm != null and sm.has_method("coins"):
		return int(sm.call("coins"))
	return 0


func _coin_price_text(price: int) -> String:
	var fmt: String = _t("buy_coins")
	return fmt % price if fmt.contains("%d") else _t("buy") + " " + str(price)


func _on_buy_skin_coins(sku: String, key: String, price: int) -> void:
	var sm: Node = _save()
	if sm == null or not sm.has_method("spend_coins"):
		return
	if not bool(sm.call("spend_coins", price)):
		refresh()
		return
	if sm.has_method("grant_sku"):
		sm.call("grant_sku", sku)
	if sm.has_method("set_setting"):
		sm.call("set_setting", "skin", key)
	_play_coin()
	refresh()


func _on_select_skin(key: String) -> void:
	var sm: Node = _save()
	if sm != null and sm.has_method("set_setting"):
		sm.call("set_setting", "skin", key)
	_play_coin()
	refresh()


## Pressing Buy only launches the Google Play flow. The skin is
## selected (and the entitlement shown owned) exclusively from
## _on_iap_completed; failure/cancel surfaces via _on_iap_failed.
func _on_buy_skin(sku: String, _key: String) -> void:
	var iap: Node = _iap()
	if iap == null or not iap.has_method("purchase"):
		_show_status(_t("purchase_failed"))
		return
	iap.call("purchase", sku)


func _on_buy_no_ads() -> void:
	var iap: Node = _iap()
	if iap == null or not iap.has_method("purchase"):
		_show_status(_t("purchase_failed"))
		return
	iap.call("purchase", SKU_NO_ADS)


func _on_restore_pressed() -> void:
	var iap: Node = _iap()
	_restore_requested = true
	var started: bool = false
	if iap != null and iap.has_method("restore_purchases"):
		started = bool(iap.call("restore_purchases"))
	if not started:
		_restore_requested = false
		_show_status(_t("purchase_failed"))
		return
	# purchases_restored (_on_iap_restored) refreshes + shows the label.
