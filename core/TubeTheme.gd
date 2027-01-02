class_name TubeTheme
extends RefCounted
## The shape of the tube, as a theme the player picks. Everything the glass, the
## liquid and the pour need to know about a tube's outline comes from this table,
## so adding a theme is one entry here plus its name, and nothing in the pour or
## the gameplay code learns about it.

const KEYS: Array[String] = ["classic", "lab", "round"]
const DEFAULT_KEY: String = "classic"
## The default is always owned; the others unlock with coins.
const COIN_PRICES: Dictionary = {"lab": 2500, "round": 3500}


static func keys() -> Array[String]:
	return KEYS


static func is_known(key: String) -> bool:
	return KEYS.has(key)


static func normalize(key: String) -> String:
	return key if KEYS.has(key) else DEFAULT_KEY


## Geometry of one theme, in the tube's own space:
##   corner_top / corner_bottom - the glass corner radii
##   wall                       - the glass border width
##   inner_inset / inner_top    - where the liquid well starts inside the glass
##   rim                        - height of a flared lip above the glass (0 = none)
##   lip_inset                  - how far the mouth edge sits from the tube's side
static func params(key: String) -> Dictionary:
	match normalize(key):
		"lab":
			# A test tube: straight walls, a rounded bottom, a flat flared rim.
			return {
				"corner_top": 7.0,
				"corner_bottom": 34.0,
				"wall": 3.0,
				"inner_inset": 7.0,
				"inner_top": 32.0,
				"rim": 5.0,
				"lip_inset": 11.0,
			}
		"round":
			# A jar: wide rounded bottom, soft shoulders.
			return {
				"corner_top": 30.0,
				"corner_bottom": 46.0,
				"wall": 2.0,
				"inner_inset": 8.0,
				"inner_top": 30.0,
				"rim": 0.0,
				"lip_inset": 13.0,
			}
		_:
			return {
				"corner_top": 18.0,
				"corner_bottom": 18.0,
				"wall": 2.0,
				"inner_inset": 5.0,
				"inner_top": 28.0,
				"rim": 0.0,
				"lip_inset": 8.0,
			}


## The one thing the pour asks of a theme: where the mouth's lip sits, so the
## stream starts at the right point for this tube. If the pour ever needs a
## second call into here, the theme system has stopped being one.
static func lip_inset(key: String) -> float:
	return float(params(key).get("lip_inset", 8.0))


static func coin_price(key: String) -> int:
	return int(COIN_PRICES.get(key, 0))
