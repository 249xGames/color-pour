extends Node
## Visual QA harness: captures menu / gameplay / selected-tube frames.
## Run (needs a real display, e.g. Xvfb — headless renders blank):
##   godot --path . --resolution 720x1280 res://tests/capture_screens.tscn -- /tmp/shots
## Output files: <out>/<W>x<H>_menu.png, _gameplay.png, _gameplay_selected.png

var _out_dir: String = "/tmp/colorpour-shots"


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() > 0:
		_out_dir = args[0]
	DirAccess.make_dir_recursive_absolute(_out_dir)
	var packed: PackedScene = load("res://scenes/main/main.tscn") as PackedScene
	if packed == null:
		printerr("CAPTURE FAIL: cannot load main.tscn")
		get_tree().quit(1)
		return
	var main: Node = packed.instantiate()
	add_child(main)
	if main is Control:
		(main as Control).set_anchors_preset(Control.PRESET_FULL_RECT)
	await get_tree().create_timer(0.6).timeout
	await RenderingServer.frame_post_draw
	_capture("menu")
	main.call("_on_play_pressed")
	await get_tree().create_timer(0.9).timeout
	await RenderingServer.frame_post_draw
	_capture("gameplay")
	var game: Variant = main.call("_screen", "game")
	if game != null and game.has_method("_on_tube_tapped"):
		game.call("_on_tube_tapped", 0)
		await get_tree().create_timer(0.4).timeout
		await RenderingServer.frame_post_draw
		_capture("gameplay_selected")
	print("CAPTURE DONE -> ", _out_dir)
	get_tree().quit(0)


func _capture(tag: String) -> void:
	var img: Image = get_viewport().get_texture().get_image()
	if img == null or img.is_empty():
		printerr("CAPTURE FAIL: empty image for ", tag)
		return
	var vp: Vector2 = get_viewport().get_visible_rect().size
	var prefix: String = "%dx%d" % [int(vp.x), int(vp.y)]
	var path: String = _out_dir.path_join(prefix + "_" + tag + ".png")
	if img.save_png(path) == OK:
		print("saved ", path)
	else:
		printerr("CAPTURE FAIL: save failed for ", path)
