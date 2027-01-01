extends Node
## Visual QA for the win and fail modals in a given language.
##   xvfb-run -a -s "-screen 0 720x1280x24" godot --path . --resolution 720x1280 \
##     res://tests/capture_modals.tscn -- /tmp/modals ar

var _out: String = "/tmp/colorpour-modals"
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
	var packed: PackedScene = load("res://scenes/game/gameplay.tscn") as PackedScene
	var game: Node = packed.instantiate()
	add_child(game)
	if game is Control:
		(game as Control).set_anchors_preset(Control.PRESET_FULL_RECT)
	await get_tree().process_frame
	game.call("start_level", 19)
	await get_tree().create_timer(0.8).timeout
	await RenderingServer.frame_post_draw

	game.call("_show_win", 240, "crown_01", 0.75)
	await get_tree().create_timer(0.8).timeout
	await RenderingServer.frame_post_draw
	_capture("%s_win" % _lang)
	game.call("_hide_modals")

	game.call("_show_fail", "overflow")
	await get_tree().create_timer(0.6).timeout
	await RenderingServer.frame_post_draw
	_capture("%s_fail_ad" % _lang)
	var modal: Variant = game.get("_fail_modal")
	if modal != null and modal.has_method("set_second_chance_free"):
		modal.call("set_second_chance_free", true)
		await get_tree().create_timer(0.3).timeout
		await RenderingServer.frame_post_draw
		_capture("%s_fail_free" % _lang)
	print("CAPTURE DONE -> ", _out)
	get_tree().quit(0)


func _capture(name: String) -> void:
	var img: Image = get_viewport().get_texture().get_image()
	if img == null:
		printerr("CAPTURE FAIL: no image for ", name)
		return
	img.save_png("%s/%s.png" % [_out, name])
