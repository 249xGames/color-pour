class_name TubeState
extends RefCounted
## One tube. Layers are BOTTOM -> TOP (top = last element). Pure logic.

var id: String = ""
var layers: Array[String] = []
var lock: Dictionary = {}


func _init(p_id: String = "", p_layers: Array = [], p_lock: Dictionary = {}) -> void:
	id = p_id
	for v: Variant in p_layers:
		layers.append(String(v))
	lock = p_lock.duplicate(true)


func top_color() -> String:
	if layers.is_empty():
		return ""
	return layers[layers.size() - 1]


func top_segment() -> int:
	if layers.is_empty():
		return 0
	var c: String = top_color()
	var n: int = 0
	var i: int = layers.size() - 1
	while i >= 0 and layers[i] == c:
		n += 1
		i -= 1
	return n


func is_empty() -> bool:
	return layers.is_empty()


func is_pure() -> bool:
	if layers.is_empty():
		return false
	var c: String = layers[0]
	for v: String in layers:
		if v != c:
			return false
	return true


func size() -> int:
	return layers.size()


func free_space(cap: int) -> int:
	return maxi(cap - layers.size(), 0)


func clone() -> TubeState:
	return TubeState.new(id, layers, lock)


func to_dict() -> Dictionary:
	return {
		"id": id,
		"layers": layers.duplicate(),
		"lock": lock.duplicate(true),
	}


static func from_dict(d: Dictionary) -> TubeState:
	var layers_arr: Array = []
	var raw_layers: Variant = d.get("layers", [])
	if typeof(raw_layers) == TYPE_ARRAY:
		layers_arr = raw_layers
	var lock_dict: Dictionary = {}
	var raw_lock: Variant = d.get("lock", null)
	if typeof(raw_lock) == TYPE_DICTIONARY:
		lock_dict = raw_lock
	return TubeState.new(String(d.get("id", "")), layers_arr, lock_dict)
