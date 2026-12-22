class_name SculptPreview
extends Control
## Tile mosaic preview of the sculpt being filled; reveals tiles by progress.

const SCULPTS_PATH: String = "res://data/sculpts.json"

var _sculpt_id: String = ""
var _progress: float = 0.0
var _skin: String = "default"
var _pattern: Array[String] = []
var _cols: int = 0
var _rows: int = 0
var _total_tiles: int = 0
var _burst_t: float = 1.0
var _burst_active: bool = false
var _pulse_active: bool = false
var _pulse_t: float = 0.0
var _fake_rotation: bool = false
var _rot_time: float = 0.0
var _tile_styles: Dictionary = {}


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	resized.connect(_on_resized)
	_update_pivot()


func set_sculpt(sculpt_id: String, progress: float) -> void:
	_sculpt_id = sculpt_id
	_progress = clampf(progress, 0.0, 1.0)
	_pattern = _load_pattern(sculpt_id)
	_rows = _pattern.size()
	_cols = 0
	_total_tiles = 0
	for r in _pattern:
		_cols = maxi(_cols, r.length())
		for i in r.length():
			if r[i] != "." and r[i] != " ":
				_total_tiles += 1
	queue_redraw()


func set_progress(p: float) -> void:
	_progress = clampf(p, 0.0, 1.0)
	queue_redraw()


func set_skin(s: String) -> void:
	_skin = s
	queue_redraw()


func set_fake_rotation(on: bool) -> void:
	_fake_rotation = on
	if on:
		_rot_time = 0.0
		_update_pivot()
	else:
		scale = Vector2.ONE


func _reduced_motion() -> bool:
	var sm: Node = get_node_or_null("/root/SaveManager")
	if sm != null and sm.has_method("get_setting"):
		return bool(sm.call("get_setting", "reduced_motion", false))
	return false


func burst() -> void:
	if _reduced_motion():
		_burst_t = 1.0
		_burst_active = false
		queue_redraw()
		return
	_burst_t = 0.0
	_burst_active = true
	_pulse_t = 0.0
	_pulse_active = _progress >= 1.0
	if not is_inside_tree():
		return
	var center: Vector2 = size * 0.5
	if size.x < 10.0:
		center = Vector2(130.0, 130.0)
	var colors: Array[Color] = [
		PourColorPalette.color_of("berry", _skin),
		PourColorPalette.color_of("mango", _skin),
		PourColorPalette.color_of("mint", _skin),
	]
	var offsets: Array[Vector2] = [Vector2(-50.0, -20.0), Vector2.ZERO, Vector2(50.0, -20.0)]
	for i in offsets.size():
		DropParticle.burst(self, center + offsets[i], colors[i], 9)
	queue_redraw()


func _process(delta: float) -> void:
	var dirty: bool = false
	if _burst_active:
		_burst_t += delta / 0.6
		if _burst_t >= 1.0:
			_burst_t = 1.0
			_burst_active = false
		dirty = true
	if _fake_rotation and not _reduced_motion():
		_rot_time += delta
		var sx: float = 0.15 + 0.85 * absf(cos(_rot_time * 1.4))
		scale = Vector2(sx, 1.0)
	elif _fake_rotation:
		scale = Vector2.ONE
	if _pulse_active:
		_pulse_t += delta / 0.5
		if _pulse_t >= 1.0:
			_pulse_t = 1.0
			_pulse_active = false
		dirty = true
	if dirty:
		queue_redraw()


func _draw() -> void:
	if _rows == 0 or _cols == 0 or _total_tiles == 0:
		return
	var avail: Vector2 = size if size.x > 10.0 and size.y > 10.0 else Vector2(200.0, 200.0)
	var cell_w: float = (avail.x - 16.0) / float(_cols)
	var cell_h: float = (avail.y - 16.0) / float(_rows)
	var cell: float = minf(cell_w, cell_h)
	if cell <= 1.0:
		return
	var origin: Vector2 = (avail - Vector2(cell * float(_cols), cell * float(_rows))) * 0.5
	var revealed: int = int(roundf(_progress * float(_total_tiles)))
	var idx: int = 0
	for y in _rows:
		var row: String = _pattern[y]
		for x in _cols:
			var ch: String = "."
			if x < row.length():
				ch = row[x]
			if ch == "." or ch == " ":
				continue
			var order: int = idx
			idx += 1
			var center: Vector2 = origin + Vector2((float(x) + 0.5) * cell, (float(y) + 0.5) * cell)
			var f: float = 1.0
			if _burst_active:
				var start: float = float(order) / float(maxi(1, _total_tiles)) * 0.45
				var t: float = clampf((_burst_t - start) / 0.25, 0.0, 1.0)
				f = lerpf(0.3, 1.0, t) + sin(t * PI) * 0.18
			if _pulse_active:
				f *= 1.0 + 0.07 * sin(clampf(_pulse_t, 0.0, 1.0) * PI)
			var tile_size: float = cell * 0.88 * f
			var rect: Rect2 = Rect2(center - Vector2(tile_size, tile_size) * 0.5, Vector2(tile_size, tile_size))
			var col: Color = _color_for_char(ch)
			if order >= revealed:
				var ghost: Color = col.lerp(Color(0.45, 0.52, 0.68), 0.45)
				ghost.a = 0.35
				draw_style_box(_style_for(ghost, cell), rect)
				continue
			draw_style_box(_style_for(col, cell), rect)
			var hi: Color = col.lightened(0.35)
			hi.a = 0.5
			draw_line(
				rect.position + Vector2(3.0, 3.0),
				rect.position + Vector2(rect.size.x - 3.0, 3.0),
				hi,
				2.0,
				true
			)


func _color_for_char(ch: String) -> Color:
	match ch:
		"B":
			return PourColorPalette.color_of("berry", _skin)
		"M":
			return PourColorPalette.color_of("mango", _skin)
		"m":
			return PourColorPalette.color_of("mint", _skin)
		"C":
			return PourColorPalette.color_of("caramel", _skin)
		"G":
			return PourColorPalette.color_of("grape", _skin)
		"L":
			return PourColorPalette.color_of("lemon", _skin)
		"S":
			return PourColorPalette.color_of("sky", _skin)
		"O":
			return PourColorPalette.color_of("coral", _skin)
		"W":
			return Color(0.97, 0.95, 0.9)
		"K":
			return Color(0.25, 0.22, 0.3)
		_:
			return Color(0.8, 0.8, 0.85)


func _style_for(col: Color, cell: float) -> StyleBoxFlat:
	var key: int = col.to_rgba32()
	if _tile_styles.has(key):
		return _tile_styles[key] as StyleBoxFlat
	var s: StyleBoxFlat = StyleBoxFlat.new()
	s.bg_color = col
	s.set_corner_radius_all(int(clampf(cell * 0.25, 2.0, 8.0)))
	_tile_styles[key] = s
	return s


## All sculpt metadata dicts (id/chapter/name_key/story_key/pattern...),
## preferring per-chapter files in res://data/sculpts/, sorted by chapter.
static func all_sculpt_metas() -> Array:
	var out: Array = []
	var dir: DirAccess = DirAccess.open("res://data/sculpts")
	if dir != null:
		dir.list_dir_begin()
		var fname: String = dir.get_next()
		while fname != "":
			if fname.ends_with(".json"):
				var f: FileAccess = FileAccess.open("res://data/sculpts/" + fname, FileAccess.READ)
				if f != null:
					var parsed: Variant = JSON.parse_string(f.get_as_text())
					if parsed is Dictionary and str((parsed as Dictionary).get("id", "")) != "":
						out.append(parsed)
			fname = dir.get_next()
		dir.list_dir_end()
	if not out.is_empty():
		out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.get("chapter", 99)) < int(b.get("chapter", 99)))
		return out
	if FileAccess.file_exists(SCULPTS_PATH):
		var lf: FileAccess = FileAccess.open(SCULPTS_PATH, FileAccess.READ)
		if lf != null:
			var lparsed: Variant = JSON.parse_string(lf.get_as_text())
			if lparsed is Dictionary:
				var arr: Variant = (lparsed as Dictionary).get("sculpts", [])
				if arr is Array:
					for e_v in (arr as Array):
						if e_v is Dictionary:
							out.append(e_v)
	return out


func _load_pattern(sculpt_id: String) -> Array[String]:
	var from_file: Array[String] = _pattern_from_file(sculpt_id)
	if not from_file.is_empty():
		return from_file
	var fb: Dictionary = _fallback_patterns()
	if fb.has(sculpt_id):
		return _to_string_array(fb[sculpt_id])
	if fb.has("mug_01"):
		return _to_string_array(fb["mug_01"])
	return []


func _pattern_from_file(sculpt_id: String) -> Array[String]:
	var out: Array[String] = []
	var per_file: String = "res://data/sculpts/%s.json" % sculpt_id
	if FileAccess.file_exists(per_file):
		var pf: FileAccess = FileAccess.open(per_file, FileAccess.READ)
		if pf != null:
			var pparsed: Variant = JSON.parse_string(pf.get_as_text())
			if pparsed is Dictionary:
				var parr: Variant = (pparsed as Dictionary).get("pattern", [])
				if parr is Array and not (parr as Array).is_empty():
					for row_v in (parr as Array):
						out.append(str(row_v))
					return out
	if not FileAccess.file_exists(SCULPTS_PATH):
		return out
	var f: FileAccess = FileAccess.open(SCULPTS_PATH, FileAccess.READ)
	if f == null:
		return out
	var text: String = f.get_as_text()
	f.close()
	var parsed: Variant = JSON.parse_string(text)
	if not (parsed is Dictionary):
		return out
	var root: Dictionary = parsed as Dictionary
	var sculpts: Variant = root.get("sculpts", [])
	if not (sculpts is Array):
		return out
	for entry_v in (sculpts as Array):
		if not (entry_v is Dictionary):
			continue
		var entry: Dictionary = entry_v as Dictionary
		if str(entry.get("id", "")) != sculpt_id:
			continue
		var pat: Variant = entry.get("pattern", [])
		if pat is Array:
			for s in (pat as Array):
				out.append(str(s))
		return out
	return out


func _to_string_array(v: Variant) -> Array[String]:
	var out: Array[String] = []
	if v is Array:
		for s in (v as Array):
			out.append(str(s))
	return out


func _fallback_patterns() -> Dictionary:
	return {
		"mug_01": [
			"............",
			".BBBBBBBB...",
			".BMMMMMMB...",
			".BMMMMMMBBBB",
			".BMMMMMMB.BB",
			".BMMMMMMB.BB",
			".BMMMMMMBBBB",
			".BMMMMMMB...",
			".BMMMMMMB...",
			".BBBBBBBB...",
			"............",
		],
		"rocket_01": [
			".....MM.....",
			"....MMMM....",
			"....MBBM....",
			"....MBBM....",
			"...BMMMMB...",
			"...BMMMMB...",
			"..BBMMMMBB..",
			"..B.BMMB.B..",
			".BB..MM..BB.",
			".....OO.....",
			"....OOOO....",
			".....OO.....",
		],
		"flower_01": [
			"..OO....OO..",
			".OOOOOOOOOO.",
			".OOMMMMMMOO.",
			".OMMMMMMMMO.",
			".OOMMMMMMOO.",
			"..OOOOOOOO..",
			".....mm.....",
			"..mmm.mm....",
			".....mm..mmm",
			".....mm.....",
			"....BBBB....",
			".....BB.....",
		],
		"cat_01": [
			".BB......BB.",
			".BBBB..BBBB.",
			".BBBBBBBBBB.",
			".BMMMMMMMMB.",
			"..MMMMMMMM..",
			"..MMKMMKMM..",
			"..MMMMMMMM..",
			"..MMMOOMMM..",
			"...MMMMMM...",
			"....MMMM....",
			"..K......K..",
			"............",
		],
	}


func _on_resized() -> void:
	_update_pivot()


func _update_pivot() -> void:
	pivot_offset = size * 0.5
