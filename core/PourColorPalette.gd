class_name PourColorPalette
extends RefCounted
## Canonical pour colors and their visual skins. Pure logic, no scene access.

const IDS: Array[String] = ["berry", "mango", "mint", "caramel", "grape", "lemon", "sky", "coral"]
const UNKNOWN_COLOR: Color = Color(0.55, 0.55, 0.58)


static func is_known(id: String) -> bool:
	return IDS.has(id)


static func index_of(id: String) -> int:
	return IDS.find(id)


static func color_of(id: String, skin: String = "default") -> Color:
	if not is_known(id):
		return UNKNOWN_COLOR
	var c: Color = _base_color(id)
	match skin:
		"pastel":
			return c.lerp(Color.WHITE, 0.35)
		"neon":
			var bright: Color = c.lightened(0.12)
			return Color.from_hsv(bright.h, 1.0, bright.v, bright.a)
		"crystal":
			return c.lerp(Color(0.75, 0.9, 1.0), 0.18)
		_:
			return c


static func _base_color(id: String) -> Color:
	match id:
		"berry":
			return Color(0.91, 0.25, 0.42)
		"mango":
			return Color(1.0, 0.62, 0.16)
		"mint":
			return Color(0.20, 0.85, 0.60)
		"caramel":
			return Color(0.72, 0.45, 0.20)
		"grape":
			return Color(0.62, 0.35, 0.95)
		"lemon":
			return Color(0.98, 0.85, 0.25)
		"sky":
			return Color(0.25, 0.65, 0.98)
		"coral":
			return Color(1.0, 0.45, 0.38)
		_:
			return UNKNOWN_COLOR
