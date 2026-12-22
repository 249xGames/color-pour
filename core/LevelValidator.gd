class_name LevelValidator
extends RefCounted
## Level schema checks and a classic-rules BFS solver (no overflow pours).
## Solver prunes symmetric moves only: pouring a pure tube into an empty
## unlocked tube, and pouring into a second unlocked empty tube, are skipped
## because an equivalent state is reachable by relabeling identical tubes.


static func validate(data: Dictionary) -> Dictionary:
	var errors: Array[String] = []
	var warnings: Array[String] = []

	if int(data.get("schema_version", -1)) != 1:
		errors.append("bad_schema_version")

	var cap: int = int(data.get("capacity", 0))
	var cap_ok: bool = cap >= 2 and cap <= 6
	if not cap_ok:
		errors.append("bad_capacity")

	var raw_tubes: Variant = data.get("tubes", null)
	var tubes_arr: Array = []
	if typeof(raw_tubes) == TYPE_ARRAY:
		tubes_arr = raw_tubes
	else:
		errors.append("bad_tubes")
	if tubes_arr.size() < 2:
		errors.append("bad_tubes")

	var seen_ids: Dictionary = {}
	var color_counts: Dictionary = {}
	var empty_count: int = 0
	for e: Variant in tubes_arr:
		if typeof(e) != TYPE_DICTIONARY:
			errors.append("bad_tubes")
			continue
		var td: Dictionary = e
		var tid: String = String(td.get("id", ""))
		if tid == "":
			errors.append("bad_tube_id")
		elif seen_ids.has(tid):
			errors.append("duplicate_tube_id:" + tid)
		else:
			seen_ids[tid] = true
		var raw_layers: Variant = td.get("layers", null)
		var layers_arr: Array = []
		if typeof(raw_layers) == TYPE_ARRAY:
			layers_arr = raw_layers
		else:
			errors.append("bad_layers:" + tid)
		if cap_ok and layers_arr.size() > cap:
			errors.append("tube_over_capacity:" + tid)
		if layers_arr.is_empty():
			empty_count += 1
		for v: Variant in layers_arr:
			var color: String = String(v)
			if not PourColorPalette.is_known(color):
				errors.append("unknown_color:" + color)
			else:
				color_counts[color] = int(color_counts.get(color, 0)) + 1
		var raw_lock: Variant = td.get("lock", null)
		if raw_lock != null:
			if typeof(raw_lock) != TYPE_DICTIONARY:
				errors.append("bad_lock:" + tid)
			else:
				var lock: Dictionary = raw_lock
				if String(lock.get("type", "")) != "color_clear":
					errors.append("bad_lock_type:" + tid)
				var lock_color: String = String(lock.get("color", ""))
				if not PourColorPalette.is_known(lock_color):
					errors.append("unknown_lock_color:" + lock_color)
				var role: String = String(lock.get("role", ""))
				if role != "source" and role != "target" and role != "both":
					errors.append("bad_lock_role:" + tid)

	for color: Variant in color_counts.keys():
		if int(color_counts[color]) < 2:
			errors.append("color_count_too_low:" + String(color))

	if empty_count == 0 and tubes_arr.size() >= 2:
		errors.append("no_empty_tube")

	var raw_sculpt: Variant = data.get("sculpt_target", null)
	var sculpt_ok: bool = false
	if typeof(raw_sculpt) == TYPE_DICTIONARY:
		var sculpt: Dictionary = raw_sculpt
		var progress: float = float(sculpt.get("add_progress", 0.0))
		sculpt_ok = String(sculpt.get("id", "")) != "" and progress > 0.0 and progress <= 1.0
	if not sculpt_ok:
		errors.append("bad_sculpt_target")

	if cap_ok and tubes_arr.size() >= 2:
		var board: BoardState = BoardState.from_level(data)
		if board.is_won():
			errors.append("already_won")

	return {"ok": errors.is_empty(), "errors": errors, "warnings": warnings}


static func solve(data: Dictionary, max_states: int = 250000) -> Dictionary:
	var start: BoardState = BoardState.from_level(data)
	var start_code: String = start.encode()
	var parent: Dictionary = {start_code: {"prev": "", "move": []}}
	if start.is_won():
		return {"solvable": true, "moves": [], "states": 1, "truncated": false}
	var queue: Array[BoardState] = [start]
	var head: int = 0
	var truncated: bool = false
	var goal_code: String = ""

	while head < queue.size() and not truncated and goal_code == "":
		var cur: BoardState = queue[head]
		head += 1
		var cur_code: String = cur.encode()
		for src: int in range(cur.tubes.size()):
			if truncated or goal_code != "":
				break
			var s_tube: TubeState = cur.tubes[src] as TubeState
			if s_tube == null or s_tube.is_empty():
				continue
			if not PourRules.can_use_as_source(cur.tubes, src):
				continue
			# Matching targets first, then empties, then the rest.
			var matching: Array[int] = []
			var empties: Array[int] = []
			var others: Array[int] = []
			for d: int in range(cur.tubes.size()):
				if d == src:
					continue
				var d_tube: TubeState = cur.tubes[d] as TubeState
				if d_tube == null:
					continue
				if d_tube.is_empty():
					empties.append(d)
				elif d_tube.top_color() == s_tube.top_color():
					matching.append(d)
				else:
					others.append(d)
			var ordered: Array[int] = []
			ordered.append_array(matching)
			ordered.append_array(empties)
			ordered.append_array(others)
			var seen_empty_unlocked: bool = false
			for dest: int in ordered:
				var d_tube2: TubeState = cur.tubes[dest] as TubeState
				if d_tube2.is_empty() and d_tube2.lock.is_empty():
					if seen_empty_unlocked:
						continue
					seen_empty_unlocked = true
					# Relocating a pure tube into an empty tube changes nothing
					# (only when both tubes are unlocked, so they are identical).
					if s_tube.is_pure() and s_tube.lock.is_empty():
						continue
				var ev: Dictionary = PourRules.evaluate(cur.tubes, cur.capacity, src, dest)
				if not bool(ev.get("valid", false)) or bool(ev.get("overflow", false)):
					continue
				var nxt: BoardState = cur.clone()
				var res: Dictionary = nxt.pour(src, dest)
				if not bool(res.get("ok", false)):
					continue
				var code: String = nxt.encode()
				if parent.has(code):
					continue
				parent[code] = {"prev": cur_code, "move": [src, dest]}
				if nxt.is_won():
					goal_code = code
					break
				if parent.size() >= max_states:
					truncated = true
					break
				queue.append(nxt)

	var result_moves: Array = []
	var solved: bool = goal_code != ""
	if solved:
		var code2: String = goal_code
		while code2 != start_code:
			var rec: Dictionary = parent[code2]
			var mv: Array = rec.get("move", [])
			result_moves.push_front(mv)
			code2 = String(rec.get("prev", ""))
	return {
		"solvable": solved,
		"moves": result_moves,
		"states": parent.size(),
		"truncated": truncated,
	}
