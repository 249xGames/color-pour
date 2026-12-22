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
var _skins_header: Label
var _coins_label: Label
var _skins_box: VBoxContainer


func _ready() -> void:
	_build()
	var loc: Node = get_node_or_null("/root/LocalizationManager")
	if loc != null and loc.has_signal("language_changed"):
		loc.connect("language_changed", Callable(self, "refresh"))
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
	var header := HBoxContainer.new()
	col.add_child(header)
	_back_button = UITheme.small_button(_t("back")) as Button
	_back_button.pressed.connect(func() -> void: back_pressed.emit())
	header.add_child(_back_button)
	_title_label = UITheme.title_label(_t("shop")) as Label
	_title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	header.add_child(_title_label)
	_coins_label = UITheme.label("", 20, Color(0.85, 0.62, 0.10)) as Label
	_coins_label.custom_minimum_size = Vector2(90.0, 0.0)
	_coins_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	header.add_child(_coins_label)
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
	_restore_button = UITheme.secondary_button(_t("restore")) as Button
	_restore_button.pressed.connect(_on_restore_pressed)
	content.add_child(_restore_button)
	_restore_label = UITheme.label("", 18, Color(0.3, 0.35, 0.5)) as Label
	_restore_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(_restore_label)
	_skins_header = UITheme.title_label(_t("skin")) as Label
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
	_skins_header.text = _t("skin")
	_coins_label.text = "● " + str(_coins())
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


func _add_skin_row(key: String, sku: String, active_skin: String) -> void:
	var card: PanelContainer = _card()
	_skins_box.add_child(card)
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 14)
	m.add_theme_constant_override("margin_right", 14)
	m.add_theme_constant_override("margin_top", 10)
	m.add_theme_constant_override("margin_bottom", 10)
	card.add_child(m)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	m.add_child(row)
	var name_label: Label = UITheme.label(_t("skin_" + key), 22, Color(0.16, 0.18, 0.28)) as Label
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(name_label)
	var chips := HBoxContainer.new()
	chips.add_theme_constant_override("separation", 4)
	for cid_v in ["berry", "mango", "mint", "sky"]:
		var chip := PanelContainer.new()
		var cs := StyleBoxFlat.new()
		cs.bg_color = PourColorPalette.color_of(str(cid_v), key)
		cs.set_corner_radius_all(6)
		chip.add_theme_stylebox_override("panel", cs)
		chip.custom_minimum_size = Vector2(20.0, 20.0)
		chips.add_child(chip)
	row.add_child(chips)
	if key == active_skin:
		var active: Label = UITheme.label(_t("selected"), 20, Color(0.2, 0.65, 0.35)) as Label
		row.add_child(active)
		return
	var owned: bool = key == "default"
	if not owned and sku != "":
		var iap: Node = _iap()
		if iap != null and iap.has_method("is_owned"):
			owned = bool(iap.call("is_owned", sku))
	if owned:
		var b: Button = UITheme.primary_button(_t("select")) as Button
		b.pressed.connect(_on_select_skin.bind(key))
		row.add_child(b)
	else:
		var b2: Button = UITheme.secondary_button(_t("buy") + " " + _price(sku)) as Button
		b2.pressed.connect(_on_buy_skin.bind(sku, key))
		row.add_child(b2)
		var price: int = int(COIN_PRICES.get(key, 0))
		if price > 0:
			var b3: Button = UITheme.primary_button(_coin_price_text(price)) as Button
			b3.pressed.connect(_on_buy_skin_coins.bind(sku, key, price))
			b3.disabled = _coins() < price
			row.add_child(b3)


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


func _on_buy_skin(sku: String, key: String) -> void:
	var iap: Node = _iap()
	if iap == null or not iap.has_method("purchase"):
		return
	var res: Variant = await iap.call("purchase", sku)
	if bool(res):
		var sm: Node = _save()
		if sm != null and sm.has_method("set_setting"):
			sm.call("set_setting", "skin", key)
		_play_coin()
		refresh()


func _on_buy_no_ads() -> void:
	var iap: Node = _iap()
	if iap == null or not iap.has_method("purchase"):
		return
	var res: Variant = await iap.call("purchase", SKU_NO_ADS)
	if bool(res):
		_play_coin()
		refresh()


func _on_restore_pressed() -> void:
	var iap: Node = _iap()
	if iap != null and iap.has_method("restore_purchases"):
		iap.call("restore_purchases")
	_restore_label.text = _t("purchases_restored")
	refresh()
	# refresh() rebuilds rows but keeps the restore label node; re-assert text.
	_restore_label.text = _t("purchases_restored")
