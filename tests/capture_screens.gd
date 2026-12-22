extends Node
## Visual QA harness: captures menu / gameplay / selected-tube frames.
## Run (needs a real display, e.g. Xvfb — headless renders blank):
##   godot --path . --resolution 720x1280 res://tests/capture_screens.tscn -- /tmp/shots
## Output files: <out>/<W>x<H>_menu.png, _gameplay.png, _gameplay_selected.png

var _out_dir: String = "/tmp/colorpour-shots"
var _suffix: String = ""


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() > 0:
		_out_dir = args[0]
	if args.size() > 1 and args[1] == "reduced":
		_suffix = "_reduced"
		var smr: Node = get_node_or_null("/root/SaveManager")
		if smr != null and smr.has_method("set_setting"):
			smr.call("set_setting", "reduced_motion", true)
	if args.size() > 1 and args[1] == "onboarding":
		_suffix = "_onb"
	if args.size() > 1 and args[1] == "tour":
		_suffix = "_tour"
	DirAccess.make_dir_recursive_absolute(_out_dir)
	var sm0: Node = get_node_or_null("/root/SaveManager")
	if sm0 != null and sm0.has_method("set_setting"):
		if _suffix == "_onb":
			sm0.call("set_setting", "onboarding_done", false)
		else:
			sm0.call("set_setting", "onboarding_done", true)
			sm0.call("set_setting", "age", 25)
			sm0.call("set_setting", "tutorial_done", _suffix != "_tour")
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
	if _suffix == "_onb":
		_capture("onboarding_lang")
		var ob: Variant = main.call("_screen", "onboarding")
		if ob != null and ob.has_method("_select_language"):
			ob.call("_select_language", "ar")
			await get_tree().create_timer(0.4).timeout
			await RenderingServer.frame_post_draw
			_capture("onboarding_age")
			var age_edit: Variant = ob.get("_age_edit")
			if age_edit != null:
				age_edit.set("text", "27")
			if ob.has_method("_confirm_age"):
				ob.call("_confirm_age")
			await get_tree().create_timer(0.5).timeout
			await RenderingServer.frame_post_draw
			_capture("menu_after_onboarding")
		print("CAPTURE DONE -> ", _out_dir)
		get_tree().quit(0)
		return
	_capture("menu")
	main.call("_on_play_pressed")
	await get_tree().create_timer(0.9).timeout
	await RenderingServer.frame_post_draw
	_capture("gameplay")
	var game: Variant = main.call("_screen", "game")
	if _suffix == "_tour" and game != null:
		var tut: Variant = game.get("_tutorial")
		await get_tree().create_timer(0.6).timeout
		await RenderingServer.frame_post_draw
		_capture("tour_welcome")
		if tut != null and tut.has_method("_advance"):
			tut.call("_advance")
		await get_tree().create_timer(0.5).timeout
		await RenderingServer.frame_post_draw
		_capture("tour_select")
		game.call("_on_tube_tapped", 0)
		await get_tree().create_timer(0.5).timeout
		await RenderingServer.frame_post_draw
		_capture("tour_pour")
		var dest_i: int = 3
		if tut != null and tut.has_method("_find_pour_dest"):
			dest_i = int(tut.call("_find_pour_dest"))
		game.call("_on_tube_tapped", dest_i)
		await get_tree().create_timer(1.4).timeout
		await RenderingServer.frame_post_draw
		_capture("tour_rule")
		print("CAPTURE DONE -> ", _out_dir)
		get_tree().quit(0)
		return
	if game != null and game.has_method("_on_tube_tapped"):
		game.call("_on_tube_tapped", 0)
		await get_tree().create_timer(0.4).timeout
		await RenderingServer.frame_post_draw
		_capture("gameplay_selected")
	var game2: Variant = main.call("_screen", "game")
	if game2 != null and game2.has_method("_on_win"):
		game2.call("_on_win")
		await get_tree().create_timer(0.5).timeout
		await RenderingServer.frame_post_draw
		_capture("win_burst")
		await get_tree().create_timer(1.1).timeout
		await RenderingServer.frame_post_draw
		_capture("win_modal")
	main.call("_show", "gallery")
	await get_tree().create_timer(0.7).timeout
	await RenderingServer.frame_post_draw
	_capture("gallery")
	main.call("_show", "shop")
	await get_tree().create_timer(0.5).timeout
	await RenderingServer.frame_post_draw
	_capture("shop")
	main.call("_show", "settings")
	await get_tree().create_timer(0.5).timeout
	await RenderingServer.frame_post_draw
	_capture("settings")
	main.call("_show", "studio")
	await get_tree().create_timer(0.5).timeout
	await RenderingServer.frame_post_draw
	_capture("studio")
	if _suffix != "":
		var sm2: Node = get_node_or_null("/root/SaveManager")
		if sm2 != null and sm2.has_method("set_setting"):
			sm2.call("set_setting", "reduced_motion", false)
	print("CAPTURE DONE -> ", _out_dir)
	get_tree().quit(0)


func _capture(tag: String) -> void:
	var img: Image = get_viewport().get_texture().get_image()
	if img == null or img.is_empty():
		printerr("CAPTURE FAIL: empty image for ", tag)
		return
	var vp: Vector2 = get_viewport().get_visible_rect().size
	var prefix: String = "%dx%d%s" % [int(vp.x), int(vp.y), _suffix]
	var path: String = _out_dir.path_join(prefix + "_" + tag + ".png")
	if img.save_png(path) == OK:
		print("saved ", path)
	else:
		printerr("CAPTURE FAIL: save failed for ", path)
