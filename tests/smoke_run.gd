extends Node
## Smoke runner: opens gameplay for a real level, performs one animated
## legal pour through the tap path, then undoes it via the booster logic.
## Run: godot --headless --path . res://tests/smoke_run.tscn
## (autoloads are loaded because a scene is run, unlike --script mode.)


func _ready() -> void:
	var sm_s: Node = get_node_or_null("/root/SaveManager")
	var prev_tut: bool = false
	if sm_s != null and sm_s.has_method("get_setting"):
		prev_tut = bool(sm_s.call("get_setting", "tutorial_done", false))
		sm_s.call("set_setting", "tutorial_done", true)
	var packed: PackedScene = load("res://scenes/game/gameplay.tscn") as PackedScene
	if packed == null:
		printerr("SMOKE FAIL: cannot load gameplay.tscn")
		get_tree().quit(1)
		return
	var game: Node = packed.instantiate()
	add_child(game)
	await get_tree().process_frame
	await get_tree().process_frame
	game.call("start_level", 1)
	await get_tree().create_timer(0.4).timeout
	var board: Variant = game.get("board")
	if board == null:
		printerr("SMOKE FAIL: board is null after start_level")
		get_tree().quit(1)
		return
	var before: String = String(board.call("encode"))
	# Find the first legal classic move.
	var src: int = -1
	var dst: int = -1
	var tubes: Array = board.get("tubes")
	var cap: int = int(board.get("capacity"))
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
	if src < 0:
		printerr("SMOKE FAIL: no legal move found on level 1 board: ", before)
		get_tree().quit(1)
		return
	game.call("_on_tube_tapped", src)
	await get_tree().create_timer(0.15).timeout
	game.call("_on_tube_tapped", dst)
	# The carry animation runs for a couple of seconds; wait for it to finish.
	var guard: int = 0
	while bool(game.get("busy")) and guard < 400:
		await get_tree().process_frame
		guard += 1
	await get_tree().create_timer(0.2).timeout
	var after: String = String(board.call("encode"))
	var moves: int = int(board.get("moves"))
	if moves != 1 or after == before:
		printerr("SMOKE FAIL: animated pour did not apply (moves=", moves, " before=", before, " after=", after, ")")
		get_tree().quit(1)
		return
	print("SMOKE OK: pour ", src, "->", dst, " applied; board=", after)
	# Undo through the booster handler (free charge path).
	game.call("_on_undo_pressed")
	await get_tree().create_timer(0.3).timeout
	var undone: String = String(board.call("encode"))
	if undone != before:
		printerr("SMOKE FAIL: undo did not restore board (got ", undone, " want ", before, ")")
		get_tree().quit(1)
		return
	print("SMOKE OK: undo restored board")
	if sm_s != null and sm_s.has_method("set_setting"):
		sm_s.call("set_setting", "tutorial_done", prev_tut)
	get_tree().quit(0)
