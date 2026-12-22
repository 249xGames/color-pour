class_name LevelLoader
extends RefCounted
## Loads level JSON from res://data/levels. Pure logic, file access only.

const LEVELS_DIR: String = "res://data/levels"


static func level_ids() -> Array[int]:
	var ids: Array[int] = []
	for path: String in _json_paths():
		var d: Dictionary = _load_dict(path)
		if d.has("level_id"):
			ids.append(int(d.get("level_id", -1)))
	ids.sort()
	return ids


static func load_level(id: int) -> Dictionary:
	var preferred: String = "%s/level_%02d.json" % [LEVELS_DIR, id]
	if FileAccess.file_exists(preferred):
		var d: Dictionary = _load_dict(preferred)
		if not d.is_empty():
			return d
	for path: String in _json_paths():
		var d2: Dictionary = _load_dict(path)
		if int(d2.get("level_id", -1)) == id:
			return d2
	return {}


static func list_levels() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for id: int in level_ids():
		var d: Dictionary = load_level(id)
		if not d.is_empty():
			out.append(d)
	return out


static func _json_paths() -> Array[String]:
	var paths: Array[String] = []
	var dir: DirAccess = DirAccess.open(LEVELS_DIR)
	if dir == null:
		return paths
	dir.list_dir_begin()
	var file_name: String = dir.get_next()
	while file_name != "":
		if not dir.current_is_dir() and file_name.ends_with(".json"):
			paths.append(LEVELS_DIR + "/" + file_name)
		file_name = dir.get_next()
	dir.list_dir_end()
	paths.sort()
	return paths


static func _load_dict(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var text: String = FileAccess.get_file_as_string(path)
	if text == "":
		return {}
	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) == TYPE_DICTIONARY:
		return parsed
	return {}
