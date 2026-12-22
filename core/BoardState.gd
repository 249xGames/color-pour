class_name BoardState
extends RefCounted
## Mutable board with undo history and overflow tracking. Pure logic.
## is_won() deliberately ignores `failed`; callers must check both.

var tubes: Array = []
var capacity: int = 4
var overflow_tolerance: int = 1
var failed: bool = false
var moves: int = 0
var level_id: int = 0

var _history: Array[Dictionary] = []


func _init(p_tubes: Array = [], p_capacity: int = 4, p_tolerance: int = 1) -> void:
	tubes = p_tubes.duplicate()
	capacity = p_capacity
	overflow_tolerance = p_tolerance


func tube_arrays() -> Array:
	var out: Array = []
	for t: Variant in tubes:
		var tube: TubeState = t as TubeState
		var copy: Array[String] = []
		if tube != null:
			for v: String in tube.layers:
				copy.append(v)
		out.append(copy)
	return out


func _push_snapshot() -> void:
	_history.append({
		"layers": tube_arrays(),
		"overflow_used": overflow_used_count(),
		"failed": failed,
		"moves": moves,
	})


func pour(src: int, dest: int) -> Dictionary:
	var ev: Dictionary = PourRules.evaluate(tubes, capacity, src, dest)
	var valid: bool = bool(ev.get("valid", false))
	var reason: String = String(ev.get("reason", ""))
	var amount: int = int(ev.get("amount", 0))
	var overflow: bool = bool(ev.get("overflow", false))
	if not valid:
		return {"ok": false, "reason": reason, "amount": 0, "overflow": false, "failed": failed}
	_push_snapshot()
	var s: TubeState = tubes[src] as TubeState
	var d: TubeState = tubes[dest] as TubeState
	for i: int in range(amount):
		var c: String = s.layers.pop_back()
		d.layers.append(c)
	moves += 1
	if overflow and overflow_used_count() > overflow_tolerance:
		failed = true
	return {"ok": true, "reason": reason, "amount": amount, "overflow": overflow, "failed": failed}


func overflow_used_count() -> int:
	var total: int = 0
	for t: Variant in tubes:
		var tube: TubeState = t as TubeState
		if tube != null:
			total += maxi(0, tube.size() - capacity)
	return total


func can_undo() -> bool:
	return not _history.is_empty()


func undo() -> bool:
	if _history.is_empty():
		return false
	var snap: Dictionary = _history.pop_back()
	var snap_layers: Array = snap.get("layers", [])
	# Drop tubes added after the snapshot was taken (e.g. temp tube).
	while tubes.size() > snap_layers.size():
		tubes.pop_back()
	for i: int in range(snap_layers.size()):
		if i >= tubes.size():
			tubes.append(TubeState.new("", [], {}))
		var tube: TubeState = tubes[i] as TubeState
		var saved: Array = snap_layers[i]
		tube.layers.clear()
		for v: Variant in saved:
			tube.layers.append(String(v))
	failed = bool(snap.get("failed", false))
	moves = int(snap.get("moves", 0))
	return true


func clear_spill(tube_idx: int) -> bool:
	if tube_idx < 0 or tube_idx >= tubes.size():
		return false
	var tube: TubeState = tubes[tube_idx] as TubeState
	if tube == null or tube.size() <= capacity:
		return false
	_push_snapshot()
	tube.layers.pop_back()
	failed = false
	return true


func second_chance() -> bool:
	for i: int in range(tubes.size() - 1, -1, -1):
		var tube: TubeState = tubes[i] as TubeState
		if tube != null and tube.size() > capacity:
			_push_snapshot()
			tube.layers.pop_back()
			failed = false
			return true
	return false


func add_temp_tube() -> int:
	_push_snapshot()
	tubes.append(TubeState.new("extra", [], {}))
	return tubes.size() - 1


func is_won() -> bool:
	for t: Variant in tubes:
		var tube: TubeState = t as TubeState
		if tube == null or tube.is_empty():
			continue
		if tube.is_pure() and tube.size() <= capacity:
			continue
		return false
	return true


func encode() -> String:
	var parts: Array[String] = []
	for t: Variant in tubes:
		var tube: TubeState = t as TubeState
		if tube == null:
			parts.append("")
		else:
			parts.append(",".join(PackedStringArray(tube.layers)))
	return "|".join(PackedStringArray(parts))


func clone() -> BoardState:
	# Deep copy of board state; undo history is intentionally not copied.
	var b: BoardState = BoardState.new([], capacity, overflow_tolerance)
	b.level_id = level_id
	b.failed = failed
	b.moves = moves
	for t: Variant in tubes:
		var tube: TubeState = t as TubeState
		if tube != null:
			b.tubes.append(tube.clone())
	return b


static func from_level(data: Dictionary) -> BoardState:
	var b: BoardState = BoardState.new(
		[], int(data.get("capacity", 4)), int(data.get("overflow_tolerance", 1)))
	b.level_id = int(data.get("level_id", 0))
	var raw: Variant = data.get("tubes", [])
	if typeof(raw) == TYPE_ARRAY:
		var arr: Array = raw
		for e: Variant in arr:
			if typeof(e) == TYPE_DICTIONARY:
				b.tubes.append(TubeState.from_dict(e))
	return b
