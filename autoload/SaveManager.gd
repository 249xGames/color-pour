extends Node
## Persistent save data (user://save.json), written atomically via a temp file.

signal save_changed
signal settings_changed

const SAVE_PATH := "user://save.json"
const TMP_PATH := "user://save.tmp"
const SCULPTS_PATH := "res://data/sculpts.json"

var data: Dictionary = {}
var _sculpt_ids_cache: Array = []


func _ready() -> void:
	data = _load()


func default_data() -> Dictionary:
	return {
		"version": 1,
		"coins": 100,
		"completed_levels": [],
		"sculpt_progress": {},
		"completed_sculpts": [],
		"current_sculpt_id": "mug_01",
		"owned_skus": [],
		"store_owned_skus": [],
		"settings": {
			"music": true,
			"sfx": true,
			"haptics": true,
			"reduced_motion": false,
			"language": "en",
			"skin": "default",
			"tube_theme": "classic",
			"owned_themes": ["classic"],
			"notifications_enabled": true,
			"notifications_asked": false,
			"notifications_permission": "unknown",
			"notification_topics": [],
			"fcm_token": "",
		},
		"stats": {"wins": 0, "fails": 0, "pours": 0, "bursts": 0, "play_seconds": 0},
	}


func _load() -> Dictionary:
	var defaults: Dictionary = default_data()
	if not FileAccess.file_exists(SAVE_PATH):
		return defaults
	var f: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return defaults
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	if parsed is Dictionary:
		return _merge(defaults, parsed)
	return defaults


func _merge(base: Dictionary, over: Dictionary) -> Dictionary:
	var out: Dictionary = base.duplicate(true)
	for k in over.keys():
		var v: Variant = over[k]
		if v is Dictionary and out.get(k) is Dictionary:
			out[k] = _merge(out[k], v)
		else:
			out[k] = v
	return out


func persist() -> void:
	var text: String = JSON.stringify(data)
	var ok: bool = false
	var f: FileAccess = FileAccess.open(TMP_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(text)
		f.close()
		var err: Error = DirAccess.rename_absolute(TMP_PATH, SAVE_PATH)
		ok = err == OK
	if not ok:
		var g: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
		if g != null:
			g.store_string(text)
			g.close()
	save_changed.emit()
	var bus: Node = get_node_or_null("/root/EventBus")
	if bus != null and bus.has_signal("save_changed"):
		bus.emit_signal("save_changed")


func reset_save() -> void:
	data = default_data()
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(SAVE_PATH)
	persist()
	settings_changed.emit()


func _dict_of(v: Variant) -> Dictionary:
	if v is Dictionary:
		return (v as Dictionary).duplicate(true)
	return {}


func _array_of(v: Variant) -> Array:
	if v is Array:
		return (v as Array).duplicate()
	return []


func coins() -> int:
	return maxi(0, int(data.get("coins", 100)))


func add_coins(n: int) -> void:
	data["coins"] = maxi(0, coins() + n)
	persist()


func spend_coins(n: int) -> bool:
	if n <= 0:
		return true
	if coins() < n:
		return false
	data["coins"] = coins() - n
	persist()
	return true


func get_setting(key: String, default_value: Variant) -> Variant:
	var s: Dictionary = _dict_of(data.get("settings", {}))
	if s.has(key):
		return s[key]
	return default_value


func set_setting(key: String, value: Variant) -> void:
	var s: Dictionary = _dict_of(data.get("settings", {}))
	s[key] = value
	data["settings"] = s
	persist()
	settings_changed.emit()


func has_no_ads() -> bool:
	return owns_sku("colorpour.no_ads")


func owns_sku(sku: String) -> bool:
	return _array_of(data.get("owned_skus", [])).has(sku)


func grant_sku(sku: String) -> void:
	var owned: Array = _array_of(data.get("owned_skus", []))
	if not owned.has(sku):
		owned.append(sku)
		data["owned_skus"] = owned
		persist()


func owned_sku_list() -> Array:
	return _array_of(data.get("owned_skus", [])).duplicate()


func revoke_sku(sku: String) -> void:
	var owned: Array = _array_of(data.get("owned_skus", []))
	if owned.has(sku):
		owned.erase(sku)
		data["owned_skus"] = owned
		persist()


## SKUs known to be owned via the store (Play query), tracked separately
## from coin-granted entitlements in owned_skus: reconciliation may
## revoke a refunded store purchase without touching a coin purchase.
func store_owned_sku_list() -> Array:
	return _array_of(data.get("store_owned_skus", [])).duplicate()


func owns_store_sku(sku: String) -> bool:
	return _array_of(data.get("store_owned_skus", [])).has(sku)


func grant_store_sku(sku: String) -> void:
	var owned: Array = _array_of(data.get("store_owned_skus", []))
	if not owned.has(sku):
		owned.append(sku)
		data["store_owned_skus"] = owned
		persist()


func revoke_store_sku(sku: String) -> void:
	var owned: Array = _array_of(data.get("store_owned_skus", []))
	if owned.has(sku):
		owned.erase(sku)
		data["store_owned_skus"] = owned
		persist()


func completed_levels() -> Array:
	return _array_of(data.get("completed_levels", [])).duplicate()


func is_level_completed(level_id: int) -> bool:
	return completed_levels().has(level_id)


func completed_sculpts_list() -> Array:
	return _array_of(data.get("completed_sculpts", [])).duplicate()


func sculpt_progress(sculpt_id: String) -> float:
	var sp: Dictionary = _dict_of(data.get("sculpt_progress", {}))
	return clampf(float(sp.get(sculpt_id, 0.0)), 0.0, 1.0)


func _sculpt_ids_from_dir() -> Array:
	var metas: Array = []
	var dir: DirAccess = DirAccess.open("res://data/sculpts")
	if dir == null:
		return metas
	dir.list_dir_begin()
	var fname: String = dir.get_next()
	while fname != "":
		if fname.ends_with(".json"):
			var f: FileAccess = FileAccess.open("res://data/sculpts/" + fname, FileAccess.READ)
			if f != null:
				var parsed: Variant = JSON.parse_string(f.get_as_text())
				if parsed is Dictionary:
					var d: Dictionary = parsed as Dictionary
					var sid: String = str(d.get("id", ""))
					if sid != "":
						metas.append({"id": sid, "chapter": int(d.get("chapter", 99))})
		fname = dir.get_next()
	dir.list_dir_end()
	metas.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.get("chapter", 99)) < int(b.get("chapter", 99)))
	var ids: Array = []
	for m in metas:
		ids.append(str((m as Dictionary).get("id", "")))
	return ids


func sculpt_ids() -> Array:
	if not _sculpt_ids_cache.is_empty():
		return _sculpt_ids_cache.duplicate()
	var ids: Array = _sculpt_ids_from_dir()
	if ids.is_empty() and FileAccess.file_exists(SCULPTS_PATH):
		var f: FileAccess = FileAccess.open(SCULPTS_PATH, FileAccess.READ)
		if f != null:
			var parsed: Variant = JSON.parse_string(f.get_as_text())
			if parsed is Dictionary:
				for e in _array_of((parsed as Dictionary).get("sculpts", [])):
					if e is Dictionary:
						var id_v: String = str((e as Dictionary).get("id", ""))
						if id_v != "":
							ids.append(id_v)
	if ids.is_empty():
		ids = ["mug_01", "rocket_01", "flower_01", "cat_01"]
	_sculpt_ids_cache = ids.duplicate()
	return ids.duplicate()


func current_sculpt_id() -> String:
	var v: String = str(data.get("current_sculpt_id", ""))
	if v == "":
		var ids: Array = sculpt_ids()
		return str(ids[0]) if not ids.is_empty() else "mug_01"
	return v


func _next_sculpt_after(sculpt_id: String) -> String:
	var ids: Array = sculpt_ids()
	var idx: int = ids.find(sculpt_id)
	if idx >= 0 and idx + 1 < ids.size():
		return str(ids[idx + 1])
	if idx >= 0:
		return sculpt_id
	return str(ids[0]) if not ids.is_empty() else sculpt_id


func _bump_stat(key: String) -> void:
	var stats: Dictionary = _dict_of(data.get("stats", {}))
	stats[key] = int(stats.get(key, 0)) + 1
	data["stats"] = stats
	persist()


func record_pour() -> void:
	_bump_stat("pours")


func record_fail() -> void:
	_bump_stat("fails")


func record_burst() -> void:
	_bump_stat("bursts")


func current_level_id(max_id: int) -> int:
	if max_id <= 0:
		return 1
	var done: Array = completed_levels()
	for i in range(1, max_id + 1):
		if not done.has(i):
			return i
	return max_id


func mark_level_completed(level_id: int, sculpt_id: String, add: float) -> Dictionary:
	var done: Array = completed_levels()
	var newly: bool = not done.has(level_id)
	if newly:
		done.append(level_id)
		data["completed_levels"] = done
		var stats: Dictionary = _dict_of(data.get("stats", {}))
		stats["wins"] = int(stats.get("wins", 0)) + 1
		data["stats"] = stats
	var new_progress: float = minf(1.0, sculpt_progress(sculpt_id) + add)
	var sp: Dictionary = _dict_of(data.get("sculpt_progress", {}))
	sp[sculpt_id] = new_progress
	data["sculpt_progress"] = sp
	var sculpt_done: bool = false
	var next_id: String = current_sculpt_id()
	if new_progress >= 1.0:
		var cs: Array = completed_sculpts_list()
		if not cs.has(sculpt_id):
			cs.append(sculpt_id)
			data["completed_sculpts"] = cs
			sculpt_done = true
			next_id = _next_sculpt_after(sculpt_id)
			data["current_sculpt_id"] = next_id
	persist()
	return {
		"sculpt_completed": sculpt_done,
		"next_sculpt": next_id,
		"progress": new_progress,
		"coins_reward": 0,
	}
