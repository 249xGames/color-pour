extends Node
## Endless playthrough: deals a generated level in the real gameplay scene,
## plays the generator's verified solution through the tap path, and checks the
## game actually wins it and moves on to the next generated level.
## Run: godot --headless --path . res://tests/endless_run.tscn

var _fails: int = 0


func _ready() -> void:
	var sm: Node = get_node_or_null("/root/SaveManager")
	var prev_tut: bool = false
	var prev_reduced: bool = false
	if sm != null and sm.has_method("get_setting"):
		prev_tut = bool(sm.call("get_setting", "tutorial_done", false))
		prev_reduced = bool(sm.call("get_setting", "reduced_motion", false))
		sm.call("set_setting", "tutorial_done", true)
		sm.call("set_setting", "reduced_motion", true)

	var packed: PackedScene = load("res://scenes/game/gameplay.tscn") as PackedScene
	if packed == null:
		printerr("ENDLESS FAIL: cannot load gameplay.tscn")
		get_tree().quit(1)
		return
	var game: Node = packed.instantiate()
	add_child(game)
	await get_tree().process_frame
	await get_tree().process_frame

	for level_id: int in [19, 24]:
		var spec: Dictionary = LevelGenerator.generate(level_id, LevelLoader.last_authored_id() + 1, true)
		if spec.is_empty():
			_fail("level %d did not generate" % level_id)
			continue
		game.call("start_level", level_id)
		await get_tree().create_timer(0.3).timeout
		var board: Variant = game.get("board")
		if board == null:
			_fail("level %d board is null" % level_id)
			continue
		if String(board.call("encode")) != _encode(spec):
			_fail("level %d in-game board does not match the generator's board" % level_id)
			continue
		var solution: Array = spec.get("solution", [])
		var played: int = 0
		for mv_v: Variant in solution:
			var mv: Array = mv_v
			game.call("_on_tube_tapped", int(mv[0]))
			await get_tree().create_timer(0.02).timeout
			game.call("_on_tube_tapped", int(mv[1]))
			await get_tree().create_timer(0.35).timeout
			played += 1
			if bool(board.get("failed")):
				break
		if bool(board.get("failed")):
			_fail("level %d failed during its own solution" % level_id)
			continue
		if not bool(board.call("is_won")):
			_fail("level %d not won after all %d moves" % [level_id, played])
			continue
		if int(board.get("moves")) > solution.size():
			_fail("level %d took %d moves, more than the %d it was given" % [level_id, int(board.get("moves")), solution.size()])
			continue
		if not bool(game.get("win_handled")):
			_fail("level %d won but the win flow never ran" % level_id)
			continue
		print("PASS: level %d played through %d moves to a win" % [level_id, played])

	# The win flow must lead into the next generated level, not back to the menu.
	game.call("_on_win_next_pressed")
	await get_tree().create_timer(0.6).timeout
	if int(game.get("current_level_id")) != 25:
		_fail("next after level 24 went to %d, expected 25" % int(game.get("current_level_id")))
	else:
		print("PASS: next after level 24 starts generated level 25")

	if sm != null and sm.has_method("set_setting"):
		sm.call("set_setting", "tutorial_done", prev_tut)
		sm.call("set_setting", "reduced_motion", prev_reduced)
	print("ENDLESS RUN SUMMARY fails=", _fails)
	get_tree().quit(0 if _fails == 0 else 1)


func _encode(level: Dictionary) -> String:
	var parts: Array[String] = []
	for t_v: Variant in (level.get("tubes", []) as Array):
		var layers: Array = (t_v as Dictionary)["layers"]
		var strs: Array[String] = []
		for v: Variant in layers:
			strs.append(String(v))
		parts.append(",".join(PackedStringArray(strs)))
	return "|".join(PackedStringArray(parts))


func _fail(msg: String) -> void:
	_fails += 1
	printerr("FAIL: ", msg)
