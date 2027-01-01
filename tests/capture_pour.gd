extends Node
## Frames of one pour: before, while the tube travels, while it streams, after.
##   xvfb-run -a -s "-screen 0 720x1280x24" godot --path . --resolution 720x1280 \
##     res://tests/capture_pour.tscn -- /tmp/pour en 120

var _out: String = "/tmp/colorpour-pour"
var _lang: String = "en"
var _level: int = 19


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() > 0:
		_out = args[0]
	if args.size() > 1:
		_lang = args[1]
	if args.size() > 2:
		_level = int(args[2])
	DirAccess.make_dir_recursive_absolute(_out)
	var loc: Node = get_node_or_null("/root/LocalizationManager")
	if loc != null and loc.has_method("set_language"):
		loc.call("set_language", _lang)
	var sm: Node = get_node_or_null("/root/SaveManager")
	if sm != null and sm.has_method("set_setting"):
		sm.call("set_setting", "tutorial_done", true)
		sm.call("set_setting", "reduced_motion", false)
	var packed: PackedScene = load("res://scenes/game/gameplay.tscn") as PackedScene
	var game: Node = packed.instantiate()
	add_child(game)
	if game is Control:
		(game as Control).set_anchors_preset(Control.PRESET_FULL_RECT)
	await get_tree().process_frame
	game.call("start_level", _level)
	await get_tree().create_timer(0.9).timeout

	var board: Variant = game.get("board")
	var tubes: Array = board.get("tubes")
	var cap: int = int(board.get("capacity"))
	var best_src: int = -1
	var best_dst: int = -1
	var best_span: float = -1.0
	var nodes: Array = game.get("_tube_nodes")
	for i: int in range(tubes.size()):
		for j: int in range(tubes.size()):
			if i == j:
				continue
			var ev: Dictionary = PourRules.evaluate(tubes, cap, i, j)
			if not bool(ev.get("valid", false)) or bool(ev.get("overflow", false)):
				continue
			var a: Control = nodes[i] as Control
			var b: Control = nodes[j] as Control
			var span: float = absf(a.position.x - b.position.x) + absf(a.position.y - b.position.y)
			if span > best_span:
				best_span = span
				best_src = i
				best_dst = j
	if best_src < 0:
		printerr("CAPTURE FAIL: no pour available on level ", _level)
		get_tree().quit(1)
		return
	game.call("_on_tube_tapped", best_src)
	await get_tree().create_timer(0.35).timeout
	await RenderingServer.frame_post_draw
	_capture("%s_L%d_1_before" % [_lang, _level])

	var t0: int = Time.get_ticks_msec()
	game.call("_on_tube_tapped", best_dst)
	await get_tree().create_timer(0.16).timeout
	await RenderingServer.frame_post_draw
	_capture("%s_L%d_2_travel" % [_lang, _level])
	await get_tree().create_timer(0.26).timeout
	await RenderingServer.frame_post_draw
	_capture("%s_L%d_3_tilt" % [_lang, _level])
	await get_tree().create_timer(0.20).timeout
	await RenderingServer.frame_post_draw
	_capture("%s_L%d_4_stream" % [_lang, _level])
	var sn: Variant = nodes[best_src]
	var dn: Variant = nodes[best_dst]
	print("  at stream frame: busy=%s src_layers=%d dst_layers=%d rot=%.2f pos=%s stream_active=%s" % [
		str(game.get("busy")), (sn.get("display_layers") as Array).size(), (dn.get("display_layers") as Array).size(),
		float(sn.get("rotation")), str(sn.get("position")), str((game.get("_stream") as Object).get("active"))])
	var waited: int = 0
	while bool(game.get("busy")) and waited < 3000:
		await get_tree().create_timer(0.05).timeout
		waited += 50
	var total: int = Time.get_ticks_msec() - t0
	await RenderingServer.frame_post_draw
	_capture("%s_L%d_5_after" % [_lang, _level])
	print("POUR TIMING level=%d src=%d dst=%d span=%.0fpx total=%dms" % [_level, best_src, best_dst, best_span, total])
	print("CAPTURE DONE -> ", _out)
	get_tree().quit(0)


func _capture(name: String) -> void:
	var img: Image = get_viewport().get_texture().get_image()
	if img != null:
		img.save_png("%s/%s.png" % [_out, name])
