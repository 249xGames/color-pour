extends Control
## Root screen host: stacks menu/game/gallery/shop/settings and routes signals.

const PATHS: Dictionary = {
	"menu": "res://scenes/ui/main_menu.tscn",
	"game": "res://scenes/game/gameplay.tscn",
	"gallery": "res://scenes/ui/gallery.tscn",
	"shop": "res://scenes/ui/shop.tscn",
	"settings": "res://scenes/ui/settings.tscn",
	"studio": "res://scenes/ui/studio.tscn",
	"onboarding": "res://scenes/ui/onboarding.tscn",
}

var _screens: Dictionary = {}
var _current: String = "menu"
var _host: Control
var _safe_margin: MarginContainer


func _ready() -> void:
	var bg: ColorRect = get_node_or_null("Background") as ColorRect
	if bg == null:
		bg = ColorRect.new()
		bg.name = "Background"
		bg.color = Color(0.937, 0.957, 0.976)
		bg.set_anchors_preset(Control.PRESET_FULL_RECT)
		add_child(bg)
	_safe_margin = MarginContainer.new()
	_safe_margin.name = "SafeMargin"
	_safe_margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	_safe_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_safe_margin)
	_host = Control.new()
	_host.name = "Host"
	_host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_safe_margin.add_child(_host)
	_apply_safe_area()
	for key in PATHS.keys():
		_add_screen(str(key), str(PATHS[key]))
	_connect_screens()
	var loc: Node = get_node_or_null("/root/LocalizationManager")
	if loc != null and loc.has_signal("language_changed"):
		loc.connect("language_changed", Callable(self, "_on_language_changed"))
	var sm: Node = get_node_or_null("/root/SaveManager")
	if sm != null and sm.has_signal("save_changed"):
		sm.connect("save_changed", Callable(self, "_on_save_changed"))
	var onboarded: bool = false
	if sm != null and sm.has_method("get_setting"):
		onboarded = bool(sm.call("get_setting", "onboarding_done", false))
	_show("menu" if onboarded else "onboarding")
	if loc != null and loc.has_method("apply_direction"):
		loc.call("apply_direction", self)
	call_deferred("_apply_safe_area")


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_apply_safe_area()


## Insets the screen host by the display safe area (notch / gesture bar).
## Safe-area rects arrive in screen pixels; convert into viewport pixels
## and clamp negative desktop-windowed results to zero.
func _apply_safe_area() -> void:
	if _safe_margin == null:
		return
	var safe: Rect2i = DisplayServer.get_display_safe_area()
	var win_size: Vector2i = DisplayServer.window_get_size()
	var win_pos: Vector2i = DisplayServer.window_get_position()
	var vp_size: Vector2 = get_viewport_rect().size
	if safe.size.x <= 0 or win_size.x <= 0 or win_size.y <= 0 or vp_size.x <= 0.0 or vp_size.y <= 0.0:
		return
	var scale_v := Vector2(vp_size.x / float(win_size.x), vp_size.y / float(win_size.y))
	var rel := Vector2(safe.position - win_pos)
	var left: float = clampf(maxf(0.0, rel.x * scale_v.x), 0.0, vp_size.x * 0.25)
	var top: float = clampf(maxf(0.0, rel.y * scale_v.y), 0.0, vp_size.y * 0.25)
	var right: float = clampf(maxf(0.0, (float(win_size.x) - (rel.x + float(safe.size.x))) * scale_v.x), 0.0, vp_size.x * 0.25)
	var bottom: float = clampf(maxf(0.0, (float(win_size.y) - (rel.y + float(safe.size.y))) * scale_v.y), 0.0, vp_size.y * 0.25)
	_safe_margin.add_theme_constant_override("margin_left", int(roundf(left)))
	_safe_margin.add_theme_constant_override("margin_top", int(roundf(top)))
	_safe_margin.add_theme_constant_override("margin_right", int(roundf(right)))
	_safe_margin.add_theme_constant_override("margin_bottom", int(roundf(bottom)))


func _add_screen(key: String, path: String) -> void:
	var ps: PackedScene = load(path) as PackedScene
	if ps == null:
		return
	var inst: Node = ps.instantiate()
	if inst is Control:
		var c: Control = inst as Control
		c.set_anchors_preset(Control.PRESET_FULL_RECT)
		c.visible = false
		_host.add_child(c)
		_screens[key] = c


func _screen(key: String) -> Control:
	return _screens.get(key) as Control


func _connect_screens() -> void:
	var menu: Control = _screen("menu")
	if menu != null:
		if menu.has_signal("play_pressed"):
			menu.connect("play_pressed", Callable(self, "_on_play_pressed"))
		if menu.has_signal("gallery_pressed"):
			menu.connect("gallery_pressed", Callable(self, "_on_gallery_pressed"))
		if menu.has_signal("shop_pressed"):
			menu.connect("shop_pressed", Callable(self, "_on_shop_pressed"))
		if menu.has_signal("settings_pressed"):
			menu.connect("settings_pressed", Callable(self, "_on_settings_pressed"))
		if menu.has_signal("no_ads_pressed"):
			menu.connect("no_ads_pressed", Callable(self, "_on_shop_pressed"))
		if menu.has_signal("studio_pressed"):
			menu.connect("studio_pressed", Callable(self, "_on_studio_pressed"))
	var game: Control = _screen("game")
	if game != null and game.has_signal("exit_requested"):
		game.connect("exit_requested", Callable(self, "_on_game_exit"))
	var onboarding: Control = _screen("onboarding")
	if onboarding != null and onboarding.has_signal("completed"):
		onboarding.connect("completed", Callable(self, "_on_onboarding_completed"))
	for key in ["gallery", "shop", "settings", "studio"]:
		var s: Control = _screen(key)
		if s != null and s.has_signal("back_pressed"):
			s.connect("back_pressed", Callable(self, "_show_menu"))


func _show(key: String) -> void:
	_current = key
	for k in _screens.keys():
		var c: Control = _screens[k] as Control
		if c != null:
			c.visible = str(k) == key
	var cur: Control = _screen(key)
	if cur != null and cur.has_method("refresh"):
		cur.call("refresh")


func _show_menu() -> void:
	_show("menu")


func _on_gallery_pressed() -> void:
	_show("gallery")


func _on_shop_pressed() -> void:
	_show("shop")


func _on_settings_pressed() -> void:
	_show("settings")


func _on_game_exit() -> void:
	_show("menu")


func _on_studio_pressed() -> void:
	_show("studio")


func _on_onboarding_completed() -> void:
	_show("menu")
	var loc2: Node = get_node_or_null("/root/LocalizationManager")
	if loc2 != null and loc2.has_method("apply_direction"):
		loc2.call("apply_direction", self)


func _on_play_pressed() -> void:
	# Next unfinished level; past the hand-authored run this keeps counting
	# into the generated endless levels instead of replaying the last one.
	var level_id: int = 1
	var sm: Node = get_node_or_null("/root/SaveManager")
	if sm != null and sm.has_method("completed_levels"):
		level_id = LevelLoader.next_level_id(sm.call("completed_levels"))
	_show("game")
	var game: Control = _screen("game")
	if game != null and game.has_method("start_level"):
		game.call("start_level", level_id)


func _on_language_changed(_lang: String = "") -> void:
	var loc: Node = get_node_or_null("/root/LocalizationManager")
	if loc != null and loc.has_method("apply_direction"):
		loc.call("apply_direction", self)
	var cur: Control = _screen(_current)
	if cur != null and cur.has_method("refresh"):
		cur.call("refresh")


func _on_save_changed() -> void:
	if _current == "menu":
		var menu: Control = _screen("menu")
		if menu != null and menu.has_method("refresh"):
			menu.call("refresh")
