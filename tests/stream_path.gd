extends Node
## Measures where the pour stream goes: samples the drawn curve and reports how
## many other tubes' glass rects it crosses, for pours of every direction.

var _rows: Array = []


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
	for level_id: int in [19, 120]:
		game.call("start_level", level_id)
		await get_tree().create_timer(0.6).timeout
		for move: int in range(3):
			var pick: Array = _pick(game)
			if int(pick[0]) < 0:
				break
			await _play(game, int(pick[0]), int(pick[1]))
	for r: String in _rows:
		print(r)
	get_tree().quit(0)


func _pick(game: Node) -> Array:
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


func _play(game: Node, src: int, dst: int) -> void:
	game.call("_on_tube_tapped", src)
	await get_tree().create_timer(0.12).timeout
	game.call("_on_tube_tapped", dst)
	var guard: int = 0
	var reported: bool = false
	while bool(game.get("busy")) and guard < 400:
		await get_tree().process_frame
		guard += 1
		var stream: Variant = game.get("_stream")
		if reported or stream == null or not bool(stream.get("active")):
			continue
		reported = true
		var xf: Transform2D = (stream as Control).get_global_transform()
		var from_p: Vector2 = xf * (stream.get("from_pos") as Vector2)
		var to_p: Vector2 = xf * (stream.get("to_pos") as Vector2)
		var ctrl: Vector2 = stream.get("control")
		var ctrl_g: Vector2 = xf * ctrl if ctrl != Vector2.INF else (from_p + to_p) * 0.5
		var hits: Array = []
		var nodes: Array = game.get("_tube_nodes")
		for i: int in range(nodes.size()):
			if i == src or i == dst:
				continue
			var tube: Control = nodes[i] as Control
			var r: Rect2 = tube.get_global_rect()
			for s: int in range(25):
				var t: float = float(s) / 24.0
				var u: float = 1.0 - t
				var p: Vector2 = u * u * from_p + 2.0 * u * t * ctrl_g + t * t * to_p
				if r.has_point(p):
					hits.append(i)
					break
		var a: Control = nodes[src] as Control
		var b: Control = nodes[dst] as Control
		var dy: float = b.get_global_rect().position.y - a.get_global_rect().position.y
		_rows.append("src=%d dst=%d drow=%.0f (neg=target above) crossing tubes=%s" % [src, dst, dy, str(hits)])
	await get_tree().create_timer(0.2).timeout
