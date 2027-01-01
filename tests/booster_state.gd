extends Node
## Booster governance: every booster must be either usable (free charge, coin
## price, or the rewarded-ad route) or clearly not usable with a reason. Checks
## the button state the player actually sees, then saves a PNG of the bar.
##   xvfb-run -a -s "-screen 0 720x1280x24" godot --path . --resolution 720x1280 \
##     res://tests/booster_state.tscn -- /tmp/boosters en

var _out: String = "/tmp/colorpour-boosters"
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
	var packed: PackedScene = load("res://scenes/game/gameplay.tscn") as PackedScene
	var game: Node = packed.instantiate()
	add_child(game)
	if game is Control:
		(game as Control).set_anchors_preset(Control.PRESET_FULL_RECT)
	await get_tree().process_frame
	game.call("start_level", 19)
	await get_tree().create_timer(0.5).timeout

	# 1. Fresh level, no coins: free charges are shown, Clean has nothing to do.
	_set_coins(0)
	game.call("_refresh_booster_texts")
	_check_disabled(game, "undo", true, "Undo is not tappable before the first move")
	_check(game, "tube", true, "Add Tube \u00b71", "fresh level keeps the free tube")
	_check_disabled(game, "clean", true, "Clean is not tappable when nothing spilled")

	# 2. After a move, undo is still free and enabled.
	var board: Variant = game.get("board")
	var tubes: Array = board.get("tubes")
	var cap: int = int(board.get("capacity"))
	var src: int = -1
	var dst: int = -1
	for i: int in range(tubes.size()):
		for j: int in range(tubes.size()):
			if i == j:
				continue
			var ev: Dictionary = PourRules.evaluate(tubes, cap, i, j)
			if bool(ev.get("valid", false)) and not bool(ev.get("overflow", false)):
				src = i
				dst = j
				break
		if src >= 0:
			break
	game.call("_on_tube_tapped", src)
	await get_tree().create_timer(0.05).timeout
	game.call("_on_tube_tapped", dst)
	await get_tree().create_timer(0.5).timeout
	_check(game, "undo", true, "Undo \u00b73", "undo is free and tappable after a move")

	# 3. Charges spent and no coins: the ad route is offered, not a dead tap.
	game.set("charges", {"undo": 0, "tube": 0, "clean": 0})
	game.call("_refresh_booster_texts")
	_check(game, "undo", true, "Undo \u25b6", "spent charges with no coins offer the ad route")
	_check(game, "tube", true, "Add Tube \u25b6", "spent tube charge with no coins offers the ad route")

	# 4. Coins enough for the price: the price is shown on the button.
	_set_coins(600)
	game.call("_refresh_booster_texts")
	_check(game, "undo", true, "Undo \u25cf150", "affordable refill shows its coin price")
	_check(game, "tube", true, "Add Tube \u25cf500", "affordable tube refill shows its coin price")

	# 5. One added tube per level: after the real booster path the button dies.
	_set_coins(0)
	game.set("charges", {"undo": 0, "tube": 1, "clean": 0})
	game.call("_on_tube_booster_pressed")
	await get_tree().create_timer(0.4).timeout
	_check_disabled(game, "tube", true, "Add Tube is not tappable once this level used it")
	var tooltip: String = String((game.get("_tube_btn") as Button).tooltip_text)
	_check_text(tooltip != "", "disabled Add Tube explains why (tooltip=%s)" % tooltip)

	# 6. Clean turns on exactly when a tube is over capacity.
	var spilled: BoardState = BoardState.new([
		TubeState.new("t1", ["berry", "berry", "berry", "berry", "berry"]),
		TubeState.new("t2", ["mango"]),
		TubeState.new("t3", []),
	], 4, 1)
	game.set("board", spilled)
	game.call("_refresh_booster_texts")
	_check_disabled(game, "clean", false, "Clean turns on when a tube spilled")
	spilled.call("clear_spill", 0)
	game.call("_refresh_booster_texts")
	_check_disabled(game, "clean", true, "Clean turns off again once the spill is gone")
	game.set("board", board)

	# 7. A finished level locks every booster.
	game.set("win_handled", true)
	game.call("_refresh_booster_texts")
	_check_disabled(game, "undo", true, "no boosters after the level is won")
	game.set("win_handled", false)

	# Screenshot of the spent state, both routes visible.
	game.set("charges", {"undo": 0, "tube": 0, "clean": 0})
	_set_coins(600)
	game.call("_refresh_booster_texts")
	await get_tree().create_timer(0.2).timeout
	await RenderingServer.frame_post_draw
	_capture("%s_boosters_spent" % _lang)
	print("BOOSTER SUMMARY fails=", _fails)
	get_tree().quit(0 if _fails == 0 else 1)


func _set_coins(n: int) -> void:
	var sm: Node = get_node_or_null("/root/SaveManager")
	if sm == null:
		return
	sm.call("add_coins", -int(sm.call("coins")))
	if n > 0:
		sm.call("add_coins", n)


func _btn(game: Node, kind: String) -> Button:
	match kind:
		"undo":
			return game.get("_undo_btn") as Button
		"tube":
			return game.get("_tube_btn") as Button
	return game.get("_clean_btn") as Button


func _check(game: Node, kind: String, enabled: bool, text: String, label: String) -> void:
	var b: Button = _btn(game, kind)
	if b == null:
		_fail(label + " (button missing)")
		return
	if b.disabled == enabled:
		_fail("%s (disabled=%s)" % [label, str(b.disabled)])
		return
	if _lang == "en" and b.text != text:
		_fail("%s (text=%s want %s)" % [label, b.text, text])
		return
	print("PASS: ", label)


func _check_disabled(game: Node, kind: String, disabled: bool, label: String) -> void:
	var b: Button = _btn(game, kind)
	if b == null:
		_fail(label + " (button missing)")
		return
	if b.disabled != disabled:
		_fail("%s (disabled=%s want %s)" % [label, str(b.disabled), str(disabled)])
		return
	print("PASS: ", label)


func _check_text(cond: bool, label: String) -> void:
	if cond:
		print("PASS: ", label)
	else:
		_fail(label)


func _capture(name: String) -> void:
	var img: Image = get_viewport().get_texture().get_image()
	if img != null:
		img.save_png("%s/%s.png" % [_out, name])


func _fail(msg: String) -> void:
	_fails += 1
	printerr("FAIL: ", msg)
