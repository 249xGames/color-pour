extends Node
## Layout regression check: +Tube and Undo must never overlap tubes,
## spill outside the board host, or lose positions after undo.
## Covers the reported bugs: extra tube overlapping in levels >4 when
## the grid is full, and undo (of the extra tube) leaving one small tube.
## Run: godot --headless --path . res://tests/layout_check.tscn

var _fails: int = 0


func _ready() -> void:
	var sm_s: Node = get_node_or_null("/root/SaveManager")
	if sm_s != null and sm_s.has_method("set_setting"):
		sm_s.call("set_setting", "tutorial_done", true)
	var packed: PackedScene = load("res://scenes/game/gameplay.tscn") as PackedScene
	if packed == null:
		printerr("LAYOUT CHECK FAIL: cannot load gameplay.tscn")
		get_tree().quit(1)
		return
	var game: Node = packed.instantiate()
	add_child(game)
	await get_tree().process_frame
	await get_tree().process_frame
	for h in [1280, 800]:
		get_window().content_scale_size = Vector2i(720, h)
		await get_tree().create_timer(0.3).timeout
		# 19 and 120 are generated endless levels: 6 and 10 tubes.
		for level in [1, 5, 8, 16, 18, 19, 120]:
			await _scenario(game, level, h)
	print("LAYOUT CHECK SUMMARY fails=", _fails)
	get_tree().quit(0 if _fails == 0 else 1)


func _scenario(game: Node, level: int, h: int) -> void:
	var tag: String = "h=%d L%d" % [h, level]
	game.call("start_level", level)
	await get_tree().create_timer(0.8).timeout
	var initial: Array[Rect2] = _rects(game)
	_check(game, tag + " initial")
	# Add via the real booster button path (free charge), settled and
	# also forced second add past the one-per-level guard.
	game.call("_on_tube_booster_pressed")
	await get_tree().create_timer(0.3).timeout
	_check(game, tag + " after add")
	game.set("temp_tubes_used", 0)
	game.call("_apply_extra_tube")
	await get_tree().create_timer(0.3).timeout
	_check(game, tag + " after 2nd add")
	# Undo once (removes 2nd tube), then undo again (removes 1st tube):
	# rects must return exactly to the initial layout.
	game.call("_do_undo")
	await get_tree().create_timer(0.3).timeout
	_check(game, tag + " after undo#1")
	game.call("_do_undo")
	await get_tree().create_timer(0.3).timeout
	_check(game, tag + " after undo#2")
	var restored: Array[Rect2] = _rects(game)
	var same: bool = restored.size() == initial.size()
	if same:
		for i in initial.size():
			if not initial[i].is_equal_approx(restored[i]):
				same = false
	if not same:
		_fail(tag + " undo did not restore initial rects (initial=%d restored=%d)" % [initial.size(), restored.size()])
		print("  initial=", initial)
		print("  restored=", restored)
	else:
		print("PASS: ", tag, " undo restores initial layout")


func _rects(game: Node) -> Array[Rect2]:
	var out: Array[Rect2] = []
	var nodes: Array = game.get("_tube_nodes")
	for n_v in nodes:
		var c: Control = n_v as Control
		out.append(c.get_rect() if c != null and is_instance_valid(c) else Rect2())
	return out


func _check(game: Node, label: String) -> void:
	var board: Variant = game.get("board")
	var nodes: Array = game.get("_tube_nodes")
	var host: Control = game.get("_board_host") as Control
	var board_n: int = (board.get("tubes") as Array).size() if board != null else -1
	if nodes.size() != board_n:
		_fail("%s node/board count mismatch nodes=%d board=%d" % [label, nodes.size(), board_n])
		return
	for i in nodes.size():
		var a: Control = nodes[i] as Control
		if a == null or not is_instance_valid(a):
			_fail("%s node %d invalid" % [label, i])
			continue
		var r: Rect2 = a.get_rect()
		if r.position.x < -0.5 or r.position.y < -0.5 or r.position.x + r.size.x > host.size.x + 0.5 or r.position.y + r.size.y > host.size.y + 0.5:
			_fail("%s node %d outside host rect=%s host=%s" % [label, i, str(r), str(host.size)])
		for j in range(i + 1, nodes.size()):
			var b: Control = nodes[j] as Control
			if b != null and is_instance_valid(b) and r.intersects(b.get_rect()):
				_fail("%s tubes %d<->%d overlap a=%s b=%s" % [label, i, j, str(r), str(b.get_rect())])
	print("PASS: ", label)


func _fail(msg: String) -> void:
	_fails += 1
	printerr("FAIL: ", msg)
