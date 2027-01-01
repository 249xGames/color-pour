extends Node
## Visual QA for endless levels: renders generated boards in a given language
## and saves PNGs. Needs a real display (Xvfb); headless renders blank.
##   godot --path . --resolution 720x1280 res://tests/capture_endless.tscn -- /tmp/shots ar

var _out: String = "/tmp/colorpour-endless"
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
		sm.call("set_setting", "reduced_motion", true)
		sm.call("set_setting", "language", _lang)
	var packed: PackedScene = load("res://scenes/game/gameplay.tscn") as PackedScene
	if packed == null:
		printerr("CAPTURE FAIL: cannot load gameplay.tscn")
		get_tree().quit(1)
		return
	var game: Node = packed.instantiate()
	add_child(game)
	if game is Control:
		(game as Control).set_anchors_preset(Control.PRESET_FULL_RECT)
	await get_tree().process_frame
	for level_id: int in [19, 60, 120]:
		game.call("start_level", level_id)
		await get_tree().create_timer(0.9).timeout
		await RenderingServer.frame_post_draw
		_capture("%s_level%d" % [_lang, level_id])
		# Select a tube so the selected state is visible too.
		var board: Variant = game.get("board")
		if board != null:
			var tubes: Array = board.get("tubes")
			for i: int in range(tubes.size()):
				if not (tubes[i] as TubeState).is_empty():
					game.call("_on_tube_tapped", i)
					break
			await get_tree().create_timer(0.4).timeout
			await RenderingServer.frame_post_draw
			_capture("%s_level%d_selected" % [_lang, level_id])
	print("CAPTURE DONE -> ", _out)
	get_tree().quit(0)


func _capture(name: String) -> void:
	var img: Image = get_viewport().get_texture().get_image()
	if img == null:
		printerr("CAPTURE FAIL: no image for ", name)
		return
	img.save_png("%s/%s.png" % [_out, name])
