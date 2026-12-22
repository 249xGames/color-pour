extends SceneTree
## Headless logic tests: godot --headless --script tests/run_tests.gd
## Uses only core classes (autoloads are unavailable in --script mode).

var _passed: int = 0
var _failed: int = 0
var _failed_names: Array[String] = []


func _init() -> void:
	_test_palette()
	_test_tube_state()
	_test_pour_basics()
	_test_win_detection()
	_test_overflow_and_spill()
	_test_undo_and_temp_tube()
	_test_locks()
	_test_validator()
	_test_solver_tiny()
	_test_levels()
	_test_notifications()
	print("SUMMARY: %d passed, %d failed" % [_passed, _failed])
	for n: String in _failed_names:
		print("FAILED: " + n)
	quit(0 if _failed == 0 else 1)


func check(cond: bool, test_name: String) -> void:
	if cond:
		_passed += 1
		print("PASS: " + test_name)
	else:
		_failed += 1
		_failed_names.append(test_name)
		print("FAIL: " + test_name)


func _tube(tid: String, layers: Array, lock: Dictionary = {}) -> TubeState:
	return TubeState.new(tid, layers, lock)


func _board(tubes: Array, cap: int = 4, tol: int = 1) -> BoardState:
	return BoardState.new(tubes, cap, tol)


func _err_has(errors: Array, code: String) -> bool:
	for e: Variant in errors:
		if String(e) == code:
			return true
	return false


func _td(tid: String, layers: Array, lock: Variant = null) -> Dictionary:
	return {"id": tid, "layers": layers, "lock": lock}


func _level_with(tubes: Array, cap: int = 4) -> Dictionary:
	return {
		"schema_version": 1,
		"level_id": 99,
		"capacity": cap,
		"overflow_tolerance": 1,
		"par_moves": 3,
		"sculpt_target": {"id": "mug_01", "add_progress": 0.25},
		"tubes": tubes,
	}


func _test_palette() -> void:
	check(PourColorPalette.is_known("berry"), "palette known berry")
	check(not PourColorPalette.is_known("nope"), "palette unknown rejected")
	check(PourColorPalette.color_of("berry") == Color(0.91, 0.25, 0.42), "palette berry base color")
	check(PourColorPalette.color_of("nope") == Color(0.55, 0.55, 0.58), "palette unknown is gray")
	check(PourColorPalette.color_of("nope", "neon") == Color(0.55, 0.55, 0.58), "palette unknown gray under any skin")
	check(PourColorPalette.index_of("mango") == 1, "palette index_of mango")
	check(PourColorPalette.index_of("nope") == -1, "palette index_of unknown -1")
	var base: Color = PourColorPalette.color_of("berry")
	check(PourColorPalette.color_of("berry", "pastel") != base, "palette pastel differs")
	check(PourColorPalette.color_of("berry", "pastel").r > base.r, "palette pastel lightens toward white")
	check(is_equal_approx(PourColorPalette.color_of("mango", "neon").s, 1.0), "palette neon fully saturated")
	check(PourColorPalette.color_of("sky", "crystal") != PourColorPalette.color_of("sky"), "palette crystal differs")
	check(PourColorPalette.color_of("sky", "other") == PourColorPalette.color_of("sky"), "palette unknown skin falls back to base")


func _test_tube_state() -> void:
	var t: TubeState = _tube("t1", ["berry", "berry", "mango", "mango"])
	check(t.top_color() == "mango", "tube top_color")
	check(t.top_segment() == 2, "tube top_segment 2")
	check(not t.is_pure(), "tube mixed not pure")
	check(not t.is_empty(), "tube not empty")
	check(t.size() == 4 and t.free_space(4) == 0, "tube size and free_space")
	var pure: TubeState = _tube("t2", ["mint", "mint"])
	check(pure.is_pure() and pure.top_segment() == 2, "tube pure segment")
	check(pure.free_space(4) == 2, "tube free_space partial")
	var empty: TubeState = _tube("t3", [])
	check(empty.top_color() == "" and empty.top_segment() == 0, "tube empty top")
	check(empty.is_empty() and not empty.is_pure(), "tube empty not pure")
	var c: TubeState = t.clone()
	c.layers.append("mint")
	check(t.size() == 4 and c.size() == 5, "tube clone is deep")
	var locked: TubeState = _tube("t4", ["berry"], {"type": "color_clear", "color": "berry", "role": "both"})
	var lc: TubeState = locked.clone()
	lc.lock["role"] = "source"
	check(String(locked.lock.get("role", "")) == "both", "tube clone lock is deep")
	var rt: TubeState = TubeState.from_dict(t.to_dict())
	check(rt.id == "t1" and rt.layers == t.layers, "tube dict roundtrip")
	check(rt.lock.is_empty(), "tube dict roundtrip empty lock")
	var null_lock: TubeState = TubeState.from_dict({"id": "x", "layers": ["sky"], "lock": null})
	check(null_lock.lock.is_empty() and null_lock.top_color() == "sky", "tube from_dict null lock becomes {}")


func _test_pour_basics() -> void:
	# Capping: segment of 3 into free space of 2 moves exactly 2.
	var b: BoardState = _board([
		_tube("t1", ["berry", "mango", "mango", "mango"]),
		_tube("t2", ["mint", "mango"]),
	])
	var r: Dictionary = b.pour(0, 1)
	check(bool(r.get("ok", false)) and int(r.get("amount", -1)) == 2, "pour capped by destination free space")
	check(b.encode() == "berry,mango|mint,mango,mango,mango", "pour capped result layers")
	check(b.moves == 1, "pour increments moves")
	# Mismatch rejected, board untouched.
	var b2: BoardState = _board([_tube("t1", ["berry", "mango"]), _tube("t2", ["mint", "mint"])])
	var r2: Dictionary = b2.pour(0, 1)
	check(not bool(r2.get("ok", true)) and String(r2.get("reason", "")) == "color_mismatch", "pour mismatch rejected")
	check(b2.moves == 0 and b2.encode() == "berry,mango|mint,mint", "pour mismatch leaves board untouched")
	# Empty source, same tube, out of range.
	var b3: BoardState = _board([_tube("t1", []), _tube("t2", ["mint"])])
	check(String(b3.pour(0, 1).get("reason", "")) == "source_empty", "pour empty source rejected")
	check(String(b3.pour(1, 1).get("reason", "")) == "same_tube", "pour same tube rejected")
	check(String(b3.pour(1, 9).get("reason", "")) == "out_of_range", "pour out of range rejected")


func _test_win_detection() -> void:
	var won: BoardState = _board([_tube("t1", ["berry", "berry"]), _tube("t2", ["mango"]), _tube("t3", [])])
	check(won.is_won(), "win: pure partial tubes win")
	var mixed: BoardState = _board([_tube("t1", ["berry", "mango"]), _tube("t2", []), _tube("t3", ["mango"])])
	check(not mixed.is_won(), "win: mixed tube does not win")
	var over: BoardState = _board([_tube("t1", ["berry", "berry", "berry", "berry", "berry"]), _tube("t2", [])])
	check(not over.is_won(), "win: overfull pure tube does not win")


func _test_overflow_and_spill() -> void:
	var b: BoardState = _board([
		_tube("t1", ["mango", "mango"]),
		_tube("t2", ["mint", "mango", "mango", "mango"]),
		_tube("t3", ["mango"]),
		_tube("t4", []),
	], 4, 1)
	var r1: Dictionary = b.pour(0, 1)
	check(bool(r1.get("ok", false)) and bool(r1.get("overflow", false)), "overflow pour accepted")
	check(int(r1.get("amount", -1)) == 1, "overflow pour moves exactly 1")
	check(b.overflow_used_count() == 1 and not b.failed, "first overflow within tolerance")
	var r2: Dictionary = b.pour(2, 1)
	check(bool(r2.get("ok", false)) and bool(r2.get("failed", false)), "second overflow sets failed")
	check(b.failed and b.overflow_used_count() == 2, "second overflow exceeds tolerance")
	check(b.second_chance(), "second_chance clears an overflow state")
	check(not b.failed and b.overflow_used_count() == 1, "second_chance pops one overflow unit")
	var clean: BoardState = _board([_tube("t1", ["berry", "mango"]), _tube("t2", [])])
	check(not clean.second_chance(), "second_chance false when nothing overfull")
	# clear_spill only removes a top unit when over capacity.
	var b2: BoardState = _board([
		_tube("t1", ["mango", "mango"]),
		_tube("t2", ["mint", "mango", "mango", "mango"]),
	], 4, 1)
	b2.pour(0, 1)
	check(not b2.clear_spill(0), "clear_spill rejects non-overfull tube")
	check(b2.clear_spill(1), "clear_spill removes overflow top")
	check((b2.tubes[1] as TubeState).size() == 4, "clear_spill restores capacity")
	check(not b2.clear_spill(1), "clear_spill false once at capacity")
	check(not b2.clear_spill(9), "clear_spill false out of range")


func _test_undo_and_temp_tube() -> void:
	var b: BoardState = _board([_tube("t1", ["berry", "mango"]), _tube("t2", ["mint"]), _tube("t3", [])])
	check(not b.can_undo() and not b.undo(), "undo false with empty history")
	b.pour(0, 2)
	check(b.can_undo() and b.moves == 1, "undo available after pour")
	check(b.undo(), "undo succeeds")
	check(b.moves == 0 and b.encode() == "berry,mango|mint|", "undo restores layers and moves")
	check(not b.can_undo(), "undo drains history")
	var idx: int = b.add_temp_tube()
	check(idx == 3 and b.tubes.size() == 4, "add_temp_tube appends and returns index")
	check((b.tubes[idx] as TubeState).is_empty(), "add_temp_tube creates empty tube")
	check(String((b.tubes[idx] as TubeState).id) == "extra", "add_temp_tube id is extra")
	check(b.undo() and b.tubes.size() == 3, "undo removes temp tube")


func _test_locks() -> void:
	var lock_both: Dictionary = {"type": "color_clear", "color": "berry", "role": "both"}
	# Satisfied: berry lives in exactly one external tube.
	var sat_tubes: Array = [
		_tube("tlock", [], lock_both),
		_tube("t1", ["berry", "mango"]),
		_tube("t2", ["mint"]),
	]
	check(PourRules.lock_satisfied(sat_tubes, 0), "lock satisfied with color in one external tube")
	check(PourRules.can_use_as_target(sat_tubes, 0), "satisfied lock allows target")
	# Unsatisfied: berry split across two external tubes.
	var split_tubes: Array = [
		_tube("tlock", [], lock_both),
		_tube("t1", ["berry"]),
		_tube("t2", ["mint", "berry"]),
	]
	check(not PourRules.lock_satisfied(split_tubes, 0), "lock unsatisfied when color split")
	check(not PourRules.can_use_as_target(split_tubes, 0), "unsatisfied both-lock blocks target")
	check(not PourRules.can_use_as_source(split_tubes, 0), "unsatisfied both-lock blocks source")
	var ev: Dictionary = PourRules.evaluate(split_tubes, 4, 1, 0)
	check(String(ev.get("reason", "")) == "target_locked", "evaluate reports target_locked")
	# Role "source": locked against being a source only.
	var role_src: Array = [
		_tube("tlock", ["lemon"], {"type": "color_clear", "color": "berry", "role": "source"}),
		_tube("t1", ["berry"]),
		_tube("t2", ["berry", "mint"]),
		_tube("t3", []),
	]
	check(not PourRules.can_use_as_source(role_src, 0), "role source blocks source when unsatisfied")
	check(PourRules.can_use_as_target(role_src, 0), "role source allows target when unsatisfied")
	check(String(PourRules.evaluate(role_src, 4, 0, 3).get("reason", "")) == "source_locked", "evaluate reports source_locked")
	check(String(PourRules.evaluate(role_src, 4, 1, 0).get("reason", "")) == "color_mismatch", "role source target falls through to color check")
	# Role "target": locked against being a target only.
	var role_tgt: Array = [
		_tube("tlock", ["lemon"], {"type": "color_clear", "color": "berry", "role": "target"}),
		_tube("t1", ["berry"]),
		_tube("t2", ["berry", "mint"]),
		_tube("t3", []),
	]
	check(PourRules.can_use_as_source(role_tgt, 0), "role target allows source when unsatisfied")
	check(not PourRules.can_use_as_target(role_tgt, 0), "role target blocks target when unsatisfied")
	check(bool(PourRules.evaluate(role_tgt, 4, 0, 3).get("valid", false)), "role target source pour is valid")
	check(String(PourRules.evaluate(role_tgt, 4, 1, 0).get("reason", "")) == "target_locked", "evaluate reports target_locked for role target")
	# Unknown lock type never satisfies.
	var weird: Array = [
		_tube("tlock", ["lemon"], {"type": "other", "color": "berry", "role": "both"}),
		_tube("t1", ["berry"]),
	]
	check(not PourRules.lock_satisfied(weird, 0), "unknown lock type is unsatisfied")


func _test_validator() -> void:
	var base_tubes: Array = [_td("t1", ["berry", "mango"]), _td("t2", ["mango", "berry"]), _td("t3", [])]
	var ok_res: Dictionary = LevelValidator.validate(_level_with(base_tubes))
	check(bool(ok_res.get("ok", false)), "validator accepts valid level")

	var cap_res: Dictionary = LevelValidator.validate(_level_with(base_tubes, 7))
	check(not bool(cap_res.get("ok", true)) and _err_has(cap_res.get("errors", []), "bad_capacity"), "validator rejects bad capacity")

	var unk: Dictionary = LevelValidator.validate(_level_with([
		_td("t1", ["berry", "zzz"]), _td("t2", ["mango", "berry"]), _td("t3", []),
	]))
	check(not bool(unk.get("ok", true)) and _err_has(unk.get("errors", []), "unknown_color:zzz"), "validator rejects unknown color")

	var no_empty: Dictionary = LevelValidator.validate(_level_with([
		_td("t1", ["berry", "mango"]), _td("t2", ["mango", "berry"]), _td("t3", ["mint", "mint"]),
	]))
	check(not bool(no_empty.get("ok", true)) and _err_has(no_empty.get("errors", []), "no_empty_tube"), "validator rejects level without empty tube")

	var won: Dictionary = LevelValidator.validate(_level_with([
		_td("t1", ["berry", "berry"]), _td("t2", ["mango", "mango"]), _td("t3", []),
	]))
	check(not bool(won.get("ok", true)) and _err_has(won.get("errors", []), "already_won"), "validator rejects already-won board")

	var bad_lock: Dictionary = LevelValidator.validate(_level_with([
		_td("t1", ["berry", "mango"]), _td("t2", ["mango", "berry"]),
		_td("t3", [], {"type": "color_clear", "color": "berry", "role": "sideways"}),
	]))
	check(not bool(bad_lock.get("ok", true)) and _err_has(bad_lock.get("errors", []), "bad_lock_role:t3"), "validator rejects bad lock role")

	var bad_lock_color: Dictionary = LevelValidator.validate(_level_with([
		_td("t1", ["berry", "mango"]), _td("t2", ["mango", "berry"]),
		_td("t3", [], {"type": "color_clear", "color": "zzz", "role": "both"}),
	]))
	check(_err_has(bad_lock_color.get("errors", []), "unknown_lock_color:zzz"), "validator rejects unknown lock color")

	var sparse: Dictionary = LevelValidator.validate(_level_with([
		_td("t1", ["berry", "mango"]), _td("t2", ["mango", "mango"]), _td("t3", []),
	]))
	check(_err_has(sparse.get("errors", []), "color_count_too_low:berry"), "validator rejects color appearing once")


func _test_solver_tiny() -> void:
	var tiny: Dictionary = _level_with([
		_td("t1", ["berry", "mango"]), _td("t2", ["mango", "berry"]), _td("t3", []),
	])
	var res: Dictionary = LevelValidator.solve(tiny)
	check(bool(res.get("solvable", false)), "solver solves tiny level")
	check(not bool(res.get("truncated", true)), "solver tiny level not truncated")
	var moves_arr: Array = res.get("moves", [])
	check(moves_arr.size() == 2, "solver tiny level shortest par is 2")
	var b: BoardState = BoardState.from_level(tiny)
	var replay_ok: bool = true
	for mv_v: Variant in moves_arr:
		var mv: Array = mv_v
		if not bool(b.pour(int(mv[0]), int(mv[1])).get("ok", false)):
			replay_ok = false
	check(replay_ok and b.is_won() and not b.failed, "solver tiny solution replays to a win")


func _test_levels() -> void:
	var levels: Array[Dictionary] = LevelLoader.list_levels()
	check(levels.size() >= 8, "at least 8 levels load (got %d)" % levels.size())
	for d: Dictionary in levels:
		var lid: int = int(d.get("level_id", -1))
		var v: Dictionary = LevelValidator.validate(d)
		var vok: bool = bool(v.get("ok", false))
		var suffix: String = "" if vok else " errors=" + str(v.get("errors", []))
		check(vok, "level %d validates%s" % [lid, suffix])
		var s: Dictionary = LevelValidator.solve(d)
		var moves_arr: Array = s.get("moves", [])
		var sok: bool = bool(s.get("solvable", false)) and not bool(s.get("truncated", true))
		check(sok, "level %d solvable (states=%d)" % [lid, int(s.get("states", -1))])
		if bool(s.get("solvable", false)):
			check(moves_arr.size() == int(d.get("par_moves", -1)), "level %d solver par matches file par (%d)" % [lid, int(d.get("par_moves", -1))])
			var b: BoardState = BoardState.from_level(d)
			var replay_ok: bool = true
			for mv_v: Variant in moves_arr:
				var mv: Array = mv_v
				if not bool(b.pour(int(mv[0]), int(mv[1])).get("ok", false)):
					replay_ok = false
			check(replay_ok and b.is_won() and not b.failed, "level %d solution replays to a win" % lid)


const _NM_SCRIPT := preload("res://autoload/NotificationsManager.gd")


func _nm_with_mock(grant_on_request: bool, already_granted: bool = false) -> Array:
	var mock: Variant = _NM_SCRIPT.MockProvider.new()
	mock.mock_grant_on_request = grant_on_request
	mock.mock_permission_granted = already_granted
	var nm: Variant = _NM_SCRIPT.new()
	nm.configure(mock)
	return [nm, mock]


func _test_notifications() -> void:
	# Topic contract: 3 fixed topics + 1 language topic.
	var probe: Variant = _NM_SCRIPT.new()
	probe.configure(_NM_SCRIPT.MockProvider.new())
	var topics: Array = probe.all_topics()
	check(topics.size() == 4, "notifications: exactly 4 auto topics")
	check(topics.has("colorpour_all"), "notifications: topic colorpour_all")
	check(topics.has("colorpour_new_levels"), "notifications: topic colorpour_new_levels")
	check(topics.has("colorpour_events"), "notifications: topic colorpour_events")
	check(topics.has("colorpour_lang_en"), "notifications: default lang topic en")
	check(_NM_SCRIPT.lang_topic("ar") == "colorpour_lang_ar", "notifications: lang_topic ar")
	check(_NM_SCRIPT.lang_topic("xx") == "colorpour_lang_en", "notifications: lang_topic fallback en")
	var topic_re := RegEx.new()
	topic_re.compile("^[a-zA-Z0-9\\-_.~%]{1,900}$")
	var all_valid: bool = true
	for t: String in topics:
		if topic_re.search(t) == null:
			all_valid = false
	check(all_valid, "notifications: all topics match FCM topic regex")

	# First launch, user grants: permission asked once, 4 topics subscribed,
	# token fetched and stored.
	var pair: Array = _nm_with_mock(true)
	var nm: Variant = pair[0]
	var mock: Variant = pair[1]
	nm.ensure_permission_and_subscribe(false)
	check(mock.permission_requests == 1, "notifications: grant flow asks permission once")
	check(nm.was_asked(), "notifications: grant flow records asked")
	check(nm.permission_state() == "granted", "notifications: grant flow records granted")
	check(nm.subscribed_topics().size() == 4, "notifications: grant flow subscribes 4 topics")
	check(nm.is_subscribed_to("colorpour_new_levels"), "notifications: subscribed to new_levels topic")
	check(mock.subscribed_topics.size() == 4, "notifications: mock saw 4 subscriptions")
	check(nm.fcm_token == "mock-fcm-token-0001", "notifications: token fetched after grant")
	nm.ensure_permission_and_subscribe(false)
	check(mock.permission_requests == 1, "notifications: granted flow does not re-ask")

	# Denial: asked once, nothing subscribed, no nagging on later launches.
	var pair2: Array = _nm_with_mock(false)
	var nm2: Variant = pair2[0]
	var mock2: Variant = pair2[1]
	nm2.ensure_permission_and_subscribe(false)
	check(mock2.permission_requests == 1, "notifications: deny flow asks once")
	check(nm2.permission_state() == "denied", "notifications: deny flow records denied")
	check(nm2.subscribed_topics().is_empty(), "notifications: deny flow subscribes nothing")
	nm2.ensure_permission_and_subscribe(false)
	check(mock2.permission_requests == 1, "notifications: deny flow does not re-ask unforced")
	nm2.ensure_permission_and_subscribe(true)
	check(mock2.permission_requests == 2, "notifications: forced ensure re-asks after denial")

	# Permission already held (e.g. Android < 13 or granted before): subscribe
	# immediately without a permission request.
	var pair3: Array = _nm_with_mock(true, true)
	var nm3: Variant = pair3[0]
	var mock3: Variant = pair3[1]
	nm3.ensure_permission_and_subscribe(false)
	check(mock3.permission_requests == 0, "notifications: pre-granted flow skips request")
	check(nm3.subscribed_topics().size() == 4, "notifications: pre-granted flow subscribes 4")
	check(nm3.permission_state() == "granted", "notifications: pre-granted flow records granted")
	check(nm3.was_asked(), "notifications: pre-granted flow records asked")

	# Settings toggle off: unsubscribe everything + auto-init off; on again
	# (permission still held) resubscribes.
	nm.set_enabled(false)
	check(not nm.is_enabled(), "notifications: toggle off disables")
	check(nm.subscribed_topics().is_empty(), "notifications: toggle off clears saved topics")
	check(mock.subscribed_topics.is_empty(), "notifications: toggle off unsubscribes provider")
	check(not mock.auto_init_enabled, "notifications: toggle off disables FCM auto-init")
	nm.set_enabled(true)
	check(nm.subscribed_topics().size() == 4, "notifications: toggle on resubscribes")
	check(mock.auto_init_enabled, "notifications: toggle on re-enables FCM auto-init")

	# Opted-out users are never subscribed even when permission is forced.
	var pair4: Array = _nm_with_mock(true)
	var nm4: Variant = pair4[0]
	nm4.set_enabled(false)
	nm4.ensure_permission_and_subscribe(true)
	check(nm4.subscribed_topics().is_empty(), "notifications: disabled blocks forced subscribe")

	# Language change swaps only the lang topic.
	nm._on_language_changed("ar")
	check(nm.is_subscribed_to("colorpour_lang_ar"), "notifications: lang change subscribes ar topic")
	check(not nm.is_subscribed_to("colorpour_lang_en"), "notifications: lang change drops en topic")
	check(nm.is_subscribed_to("colorpour_all"), "notifications: lang change keeps fixed topics")
