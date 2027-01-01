extends Node
## Records one real pour for a video: plays the built game, selects a source in
## the bottom row and pours into a top-row target, and holds long enough for
## the clip to be judged. Record with Godot's movie writer:
##   xvfb-run -a -s "-screen 0 720x1280x24" godot --path . --resolution 720x1280 \
##     --write-movie /tmp/pour.avi --fixed-fps 60 res://tests/record_pour.tscn

func _ready() -> void:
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
	game.call("start_level", 120)
	await get_tree().create_timer(1.4).timeout

	var board: Variant = game.get("board")
	var tubes: Array = board.get("tubes")
	var cap: int = int(board.get("capacity"))
	var nodes: Array = game.get("_tube_nodes")
	# Longest legal pour: a source low on the board into a target high up.
	var best: Array = [-1, -1]
	var best_low: float = -1.0
	for i: int in range(tubes.size()):
		for j: int in range(tubes.size()):
			if i == j:
				continue
			var ev: Dictionary = PourRules.evaluate(tubes, cap, i, j)
			if not bool(ev.get("valid", false)) or bool(ev.get("overflow", false)):
				continue
			var a: Control = nodes[i] as Control
			var b: Control = nodes[j] as Control
			# Prefer a target low on the board: the pouring tube then has room
			# above it to be seen, the way the genre holds it.
			var low: float = b.position.y
			if low > best_low:
				best_low = low
				best = [i, j]
	if int(best[0]) < 0:
		printerr("RECORD FAIL: no pour available")
		get_tree().quit(1)
		return
	game.call("_on_tube_tapped", int(best[0]))
	await get_tree().create_timer(0.8).timeout
	game.call("_on_tube_tapped", int(best[1]))
	await get_tree().create_timer(3.2).timeout
	print("RECORD DONE src=%d dst=%d target_y=%.0f" % [int(best[0]), int(best[1]), best_low])
	get_tree().quit(0)
