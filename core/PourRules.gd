class_name PourRules
extends RefCounted
## Stateless pour legality. Lock role semantics:
## role "source" locks the tube against being a source, role "target" against
## being a target, "both" against either. A satisfied lock opens both ways.
## color_clear is satisfied iff the locked color outside this tube lives in
## at most ONE other tube.


static func lock_satisfied(tubes: Array, tube_idx: int) -> bool:
	if tube_idx < 0 or tube_idx >= tubes.size():
		return false
	var tube: TubeState = tubes[tube_idx] as TubeState
	if tube == null:
		return false
	if tube.lock.is_empty():
		return true
	if String(tube.lock.get("type", "")) != "color_clear":
		return false
	var color: String = String(tube.lock.get("color", ""))
	var containing: int = 0
	for j: int in range(tubes.size()):
		if j == tube_idx:
			continue
		var other: TubeState = tubes[j] as TubeState
		if other == null:
			continue
		if other.layers.has(color):
			containing += 1
	return containing <= 1


static func can_use_as_source(tubes: Array, idx: int) -> bool:
	if idx < 0 or idx >= tubes.size():
		return false
	var tube: TubeState = tubes[idx] as TubeState
	if tube == null or tube.is_empty():
		return false
	if tube.lock.is_empty() or lock_satisfied(tubes, idx):
		return true
	return String(tube.lock.get("role", "")) == "target"


static func can_use_as_target(tubes: Array, idx: int) -> bool:
	if idx < 0 or idx >= tubes.size():
		return false
	var tube: TubeState = tubes[idx] as TubeState
	if tube == null:
		return false
	if tube.lock.is_empty() or lock_satisfied(tubes, idx):
		return true
	return String(tube.lock.get("role", "")) == "source"


static func evaluate(tubes: Array, cap: int, src: int, dest: int) -> Dictionary:
	if src < 0 or src >= tubes.size() or dest < 0 or dest >= tubes.size():
		return {"valid": false, "reason": "out_of_range", "amount": 0, "overflow": false}
	if src == dest:
		return {"valid": false, "reason": "same_tube", "amount": 0, "overflow": false}
	var s: TubeState = tubes[src] as TubeState
	var d: TubeState = tubes[dest] as TubeState
	if s == null or d == null:
		return {"valid": false, "reason": "out_of_range", "amount": 0, "overflow": false}
	if s.is_empty():
		return {"valid": false, "reason": "source_empty", "amount": 0, "overflow": false}
	if not can_use_as_source(tubes, src):
		return {"valid": false, "reason": "source_locked", "amount": 0, "overflow": false}
	if not can_use_as_target(tubes, dest):
		return {"valid": false, "reason": "target_locked", "amount": 0, "overflow": false}
	var seg: int = s.top_segment()
	var free: int = d.free_space(cap)
	if d.is_empty():
		if free <= 0:
			return {"valid": false, "reason": "target_full", "amount": 0, "overflow": false}
		return {"valid": true, "reason": "ok", "amount": mini(seg, free), "overflow": false}
	if d.top_color() == s.top_color():
		if free > 0:
			return {"valid": true, "reason": "ok", "amount": mini(seg, free), "overflow": false}
		# Full but matching top: overflow pour moves exactly 1 unit.
		return {"valid": true, "reason": "overflow", "amount": 1, "overflow": true}
	return {"valid": false, "reason": "color_mismatch", "amount": 0, "overflow": false}
