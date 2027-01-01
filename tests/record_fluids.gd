extends Node
## Records the two fluids back to back for a video: first a pour of the house gel
## colour, then a pour of the watery colour, both into a low target so the stream
## has room to be seen.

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
	await get_tree().create_timer(1.2).timeout

	for want in ["gel", "sky"]:
		var pick: Array = _pick(game, want, false)
		if int(pick[0]) < 0:
			printerr("RECORD FAIL: no %s pour into a low target" % want)
			continue
		game.call("_on_tube_tapped", int(pick[0]))
		await get_tree().create_timer(0.55).timeout
		print("TAP %s src=%d dst=%d at %.2fs" % [want, int(pick[0]), int(pick[1]), float(Time.get_ticks_msec()) / 1000.0])
		game.call("_on_tube_tapped", int(pick[1]))
		var guard: int = 0
		while bool(game.get("busy")) and guard < 400:
			await get_tree().process_frame
			guard += 1
		await get_tree().create_timer(0.5).timeout
	print("RECORD DONE")
	get_tree().quit(0)


func _pick(game: Node, want: String, strict: bool = true) -> Array:
	var board: Variant = game.get("board")
	var tubes: Array = board.get("tubes")
	var cap: int = int(board.get("capacity"))
	var nodes: Array = game.get("_tube_nodes")
	var best: Array = [-1, -1]
	var best_low: float = -1.0
	var lowest: float = -1.0
	for n: Variant in nodes:
		var c: Control = n as Control
		if c != null and is_instance_valid(c):
			lowest = maxf(lowest, c.position.y)
	for i: int in range(tubes.size()):
		var t: Variant = tubes[i]
		var top: String = str(t.call("top_color"))
		if top.is_empty():
			continue
		var is_water: bool = top == "sky"
		if want == "sky" and not is_water:
			continue
		if want == "gel" and is_water:
			continue
		for j: int in range(tubes.size()):
			if i == j:
				continue
			var ev: Dictionary = PourRules.evaluate(tubes, cap, i, j)
			if not bool(ev.get("valid", false)) or bool(ev.get("overflow", false)):
				continue
			var b: Control = nodes[j] as Control
			if strict and b.position.y < lowest - 1.0:
				continue
			if b.position.y > best_low:
				best_low = b.position.y
				best = [i, j]
	return best
