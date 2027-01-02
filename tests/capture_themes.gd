extends Node
## Screenshots for the tube themes and the shop selector.
##   xvfb-run -a -s "-screen 0 720x1280x24" godot --path . --resolution 720x1280 \
##     res://tests/capture_themes.tscn -- /tmp/themes en

var _out: String = "/tmp/colorpour-themes"
var _lang: String = "en"


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() > 0:
		_out = args[0]
	if args.size() > 1:
		_lang = args[1]
	DirAccess.make_dir_recursive_absolute(_out)
	var loc: Node = get_node_or_null("/root/LocalizationManager")
	if loc != null and loc.has_method("set_language"):
		loc.call("set_language", _lang)
	var sm: Node = get_node_or_null("/root/SaveManager")
	if sm != null and sm.has_method("set_setting"):
		sm.call("set_setting", "tutorial_done", true)
		sm.call("set_setting", "reduced_motion", false)
		sm.call("set_setting", "owned_themes", ["classic", "lab", "round"])

	for key: String in TubeTheme.keys():
		if sm != null and sm.has_method("set_setting"):
			sm.call("set_setting", "tube_theme", key)
		var packed: PackedScene = load("res://scenes/game/gameplay.tscn") as PackedScene
		var game: Node = packed.instantiate()
		add_child(game)
		if game is Control:
			(game as Control).set_anchors_preset(Control.PRESET_FULL_RECT)
		await get_tree().process_frame
		game.call("start_level", 120)
		await get_tree().create_timer(0.9).timeout
		await RenderingServer.frame_post_draw
		_capture("%s_board_%s" % [_lang, key])
		if key == "lab":
			# One pour with the lab tube, caught mid-stream, so the motion and the
			# new outline are seen together.
			var pick: Array = _pick_pour(game)
			if int(pick[0]) >= 0:
				game.call("_on_tube_tapped", int(pick[0]))
				await get_tree().create_timer(0.4).timeout
				game.call("_on_tube_tapped", int(pick[1]))
				await get_tree().create_timer(0.55).timeout
				await RenderingServer.frame_post_draw
				_capture("%s_pour_lab" % _lang)
		game.queue_free()
		await get_tree().process_frame

	# Shoot the shop on a fresh account: only the default owned, so the coin
	# price path for the other two themes is what the frame actually shows.
	if sm != null and sm.has_method("set_setting"):
		sm.call("set_setting", "owned_themes", ["classic"])
		sm.call("set_setting", "tube_theme", "classic")
	var shop_packed: PackedScene = load("res://scenes/ui/shop.tscn") as PackedScene
	if shop_packed != null:
		var shop: Node = shop_packed.instantiate()
		add_child(shop)
		if shop is Control:
			(shop as Control).set_anchors_preset(Control.PRESET_FULL_RECT)
		await get_tree().process_frame
		await get_tree().create_timer(0.8).timeout
		await RenderingServer.frame_post_draw
		_capture("%s_shop_themes" % _lang)
	print("CAPTURE DONE: %s" % _out)
	get_tree().quit(0)


func _pick_pour(game: Node) -> Array:
	var board: Variant = game.get("board")
	var tubes: Array = board.get("tubes")
	var cap: int = int(board.get("capacity"))
	var nodes: Array = game.get("_tube_nodes")
	var best: Array = [-1, -1]
	var best_low: float = -1.0
	for i: int in range(tubes.size()):
		for j: int in range(tubes.size()):
			if i == j:
				continue
			var ev: Dictionary = PourRules.evaluate(tubes, cap, i, j)
			if not bool(ev.get("valid", false)) or bool(ev.get("overflow", false)):
				continue
			var b: Control = nodes[j] as Control
			if b.position.y > best_low:
				best_low = b.position.y
				best = [i, j]
	return best


func _capture(name: String) -> void:
	var img: Image = get_viewport().get_texture().get_image()
	if img == null:
		return
	img.save_png("%s/%s.png" % [_out, name])
