extends Node
## The pour must carry the source tube out of its cell, above the board and over
## to the target, then land it back on its exact cell. Samples every frame of
## real pours and checks: the tube leaves its cell and comes home to it exactly,
## and reports how many other tubes' glass its box covers while it is in the air.
##   godot --headless --path . res://tests/pour_path.tscn

var _fails: int = 0
var _pours: int = 0
var _frames: int = 0
var _worst: int = 0
var _rose: int = 0
var _touched_target: bool = false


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

	for level_id: int in [19, 60, 120]:
		game.call("start_level", level_id)
		await get_tree().create_timer(0.6).timeout
		for move: int in range(4):
			var board: Variant = game.get("board")
			if board == null or bool(board.get("failed")) or bool(board.call("is_won")):
				break
			var pick: Array = _pick_move(game)
			if int(pick[0]) < 0:
				break
			await _play_and_watch(game, int(pick[0]), int(pick[1]))
	var ok: bool = _fails == 0
	print("POUR PATH: %d pours, %d frames sampled, %d carried the tube out of its cell, worst glass-overlap pairs=%d, fails=%d, tube returns to its cell=%s" % [_pours, _frames, _rose, _worst, _fails, str(ok)])
	get_tree().quit(0 if ok else 1)


## Prefers the longest move: a source low on the board into a target high up.
func _pick_move(game: Node) -> Array:
	var board: Variant = game.get("board")
	var tubes: Array = board.get("tubes")
	var cap: int = int(board.get("capacity"))
	var nodes: Array = game.get("_tube_nodes")
	var best: Array = [-1, -1]
	var best_span: float = -1.0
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
				best = [i, j]
	return best


func _top_row_y(nodes: Array) -> float:
	var top: float = INF
	for n: Variant in nodes:
		var c: Control = n as Control
		if c != null and is_instance_valid(c):
			top = minf(top, c.position.y)
	return top


func _play_and_watch(game: Node, src: int, dst: int) -> void:
	var dest: Control = (game.get("_tube_nodes") as Array)[dst] as Control
	_touched_target = false
	var nodes: Array = game.get("_tube_nodes")
	var watched: Control = nodes[src] as Control
	var start_pos: Vector2 = watched.position

	game.call("_on_tube_tapped", src)
	await get_tree().create_timer(0.15).timeout
	game.call("_on_tube_tapped", dst)
	_pours += 1
	var guard: int = 0
	var rose: bool = false
	while bool(game.get("busy")) and guard < 900:
		await get_tree().process_frame
		guard += 1
		_frames += 1
		if not is_instance_valid(watched):
			break
		if watched.position.distance_to(start_pos) >= 40.0:
			rose = true
		var r: Rect2 = watched.get_rect()
		var hits: int = 0
		for i: int in range(nodes.size()):
			var other: Control = nodes[i] as Control
			if i == src or other == null or not is_instance_valid(other):
				continue
			if r.intersects(other.get_rect()):
				hits += 1
		_worst = maxi(_worst, hits)
	if rose:
		_rose += 1
	else:
		_fails += 1
		printerr("FAIL: tube %d never left its cell for the pour" % src)
	await get_tree().create_timer(0.2).timeout
	if not is_instance_valid(watched):
		return
	if not watched.position.is_equal_approx(start_pos):
		_fails += 1
		printerr("FAIL: tube %d did not come back to its cell (%s -> %s)" % [src, str(start_pos), str(watched.position)])
