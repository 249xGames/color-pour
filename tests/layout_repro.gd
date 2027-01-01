extends Node
## Repro for "Add Tube on a full screen makes the tubes overlap".
## Drives the real booster path at several screen heights and reports the
## geometry, then saves PNGs for the before/after comparison.
##   xvfb-run -a -s "-screen 0 720x1280x24" godot --path . --resolution 720x1280 \
##     res://tests/layout_repro.tscn -- /tmp/repro en

var _out: String = "/tmp/colorpour-repro"
var _lang: String = "en"
var _fails: int = 0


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
		sm.call("set_setting", "reduced_motion", true)
		sm.call("set_setting", "language", _lang)
	var packed: PackedScene = load("res://scenes/game/gameplay.tscn") as PackedScene
	var game: Node = packed.instantiate()
	add_child(game)
	if game is Control:
		(game as Control).set_anchors_preset(Control.PRESET_FULL_RECT)
	await get_tree().process_frame

	for h: int in [1280, 1600, 900, 800]:
		get_window().content_scale_size = Vector2i(720, h)
		await get_tree().create_timer(0.3).timeout
		for level_id: int in [19, 120]:
			game.call("start_level", level_id)
			await get_tree().create_timer(0.5).timeout
			_report(game, "h=%d L%d base" % [h, level_id])
			game.call("_on_tube_booster_pressed")
			await get_tree().create_timer(0.4).timeout
			_report(game, "h=%d L%d +tube" % [h, level_id])
			game.set("temp_tubes_used", 0)
			game.call("_apply_extra_tube")
			await get_tree().create_timer(0.4).timeout
			_report(game, "h=%d L%d +2tube" % [h, level_id])
			if h == 1280:
				await RenderingServer.frame_post_draw
				_capture("%s_L%d_after_two_adds" % [_lang, level_id])
	print("REPRO SUMMARY fails=", _fails)
	get_tree().quit(0 if _fails == 0 else 1)


func _report(game: Node, tag: String) -> void:
	var board: Variant = game.get("board")
	var nodes: Array = game.get("_tube_nodes")
	var host: Control = game.get("_board_host") as Control
	var board_n: int = (board.get("tubes") as Array).size() if board != null else -1
	var rects: Array = []
	for n_v: Variant in nodes:
		var c: Control = n_v as Control
		rects.append(c.get_rect() if c != null and is_instance_valid(c) else Rect2())
	var overlaps: Array = []
	for i: int in range(rects.size()):
		for j: int in range(i + 1, rects.size()):
			if (rects[i] as Rect2).intersects(rects[j] as Rect2):
				overlaps.append("%d<->%d" % [i, j])
	var outside: int = 0
	for r_v: Variant in rects:
		var r: Rect2 = r_v
		if r.position.x < -0.5 or r.position.y < -0.5 or r.position.x + r.size.x > host.size.x + 0.5 or r.position.y + r.size.y > host.size.y + 0.5:
			outside += 1
	var first: Rect2 = rects[0] if rects.size() > 0 else Rect2()
	print("%s nodes=%d board=%d host=%.0fx%.0f tube=%.0fx%.0f overlaps=%s outside=%d" % [
		tag, nodes.size(), board_n, host.size.x, host.size.y, first.size.x, first.size.y,
		("none" if overlaps.is_empty() else str(overlaps)), outside])
	if not overlaps.is_empty() or outside > 0 or nodes.size() != board_n:
		_fails += 1


func _capture(name: String) -> void:
	var img: Image = get_viewport().get_texture().get_image()
	if img != null:
		img.save_png("%s/%s.png" % [_out, name])
