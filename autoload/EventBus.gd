extends Node
## Global event bus: analytics fan-out plus typed gameplay signals.

signal analytics_event(kind: StringName, data: Dictionary)
signal poured(src: int, dest: int, amount: int)
signal pour_started(src: int, dest: int)
signal spill_warning(tube: int)
signal spilled(level_id: int, tube: int)
signal level_won(level_id: int)
signal level_failed(level_id: int)
signal sculpt_burst(sculpt_id: String)
signal booster_used(kind: String)
signal save_changed
signal settings_changed


func track(kind: String, data: Dictionary = {}) -> void:
	analytics_event.emit(StringName(kind), data)
	if kind == "pour_started":
		pour_started.emit(int(data.get("src", 0)), int(data.get("dest", 0)))
	elif kind == "spill_warning":
		spill_warning.emit(int(data.get("tube", 0)))
	elif kind == "pour_executed":
		poured.emit(int(data.get("src", 0)), int(data.get("dest", 0)), int(data.get("amount", 0)))
	elif kind == "spill_triggered":
		spilled.emit(int(data.get("level", data.get("level_id", 0))), int(data.get("tube", 0)))
	elif kind == "level_win":
		level_won.emit(int(data.get("level", data.get("level_id", 0))))
	elif kind == "level_fail":
		level_failed.emit(int(data.get("level", data.get("level_id", 0))))
	elif kind == "sculpt_burst":
		sculpt_burst.emit(str(data.get("sculpt", data.get("sculpt_id", ""))))
	elif kind == "booster_used":
		booster_used.emit(str(data.get("kind", "")))
	if OS.is_debug_build():
		print("[analytics] ", kind, " ", data)
