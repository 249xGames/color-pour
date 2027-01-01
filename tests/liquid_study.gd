extends Node2D
## Fluid study, not game code: three pours side by side at 60 fps so the motion
## can be judged frame by frame. Each column shows a tipped tube, the stream
## leaving its lip, the way the stream thins as it falls and breaks up, the
## surface rising in the target and the splash where they meet.
##   xvfb-run -a -s "-screen 0 720x1280x24" godot --path . --resolution 720x1280 \
##     --write-movie /tmp/liquid.avi --fixed-fps 60 res://tests/liquid_study.tscn

const COLS: Array[float] = [130.0, 360.0, 590.0]
const LIP_Y: float = 360.0
const GLASS_TOP: float = 720.0
const GLASS_BOTTOM: float = 1150.0
const GLASS_HALF: float = 62.0

var t: float = 0.0
var _names: Array[String] = ["water", "juice", "gel"]
var _cols: Array[Color] = [Color(0.30, 0.62, 1.0), Color(1.0, 0.55, 0.25), Color(0.55, 0.80, 0.35)]
# 0 = thin and breaks up, 1 = syrup, 2 = thick rope
var _kind: Array[int] = [0, 1, 2]


func _ready() -> void:
	set_process(true)
	await get_tree().create_timer(4.6).timeout
	get_tree().quit(0)


func _process(delta: float) -> void:
	t += delta
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(0, 0, 720, 1280), Color(0.10, 0.11, 0.16))
	draw_string(ThemeDB.fallback_font, Vector2(36, 90), "Fluid study - taper, break-up, surface, splash", HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color(0.92, 0.94, 1.0))
	for i in COLS.size():
		var x: float = COLS[i]
		var col: Color = _cols[i]
		var kind: int = _kind[i]
		var level: float = _level_y(i)
		_draw_tube(x, col, kind)
		_draw_stream(x, col, kind, level)
		_draw_glass(x, col, level, kind)
		draw_string(ThemeDB.fallback_font, Vector2(x - 34, 1210), _names[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(0.85, 0.88, 0.95))


## Where the surface sits now: fills over the clip, with a slow wobble.
func _level_y(i: int) -> float:
	var fill: float = clampf((t - 0.6) / 3.4, 0.0, 1.0)
	var base: float = lerpf(GLASS_BOTTOM - 30.0, 880.0, fill)
	var wob: float = sin(t * 6.0 + float(i)) * (1.0 + 5.0 * exp(-3.0 * fill))
	return base + wob


func _draw_tube(x: float, col: Color, kind: int) -> void:
	# A tipped tube, body running off the top of the frame, mouth at the lip.
	var w: float = 120.0 if kind == 2 else 104.0
	var h: float = 330.0
	var ang: float = -1.05
	var pivot: Vector2 = Vector2(x, LIP_Y)
	var dir: Vector2 = Vector2(cos(ang), sin(ang))
	var nrm: Vector2 = Vector2(-dir.y, dir.x)
	var p0: Vector2 = pivot
	var p1: Vector2 = pivot + dir * h
	var pts: PackedVector2Array = PackedVector2Array([
		p0 + nrm * (w * 0.5), p1 + nrm * (w * 0.5), p1 - nrm * (w * 0.5), p0 - nrm * (w * 0.5)
	])
	draw_colored_polygon(pts, Color(1, 1, 1, 0.10))
	# Liquid inside: a band along the tube, draining toward the mouth.
	var fill_frac: float = clampf(1.0 - (t - 1.0) / 3.6, 0.15, 1.0)
	var inner0: Vector2 = pivot + dir * (h * (1.0 - fill_frac))
	var q0: Vector2 = inner0 + nrm * (w * 0.46)
	var q1: Vector2 = p1 + nrm * (w * 0.46)
	var q2: Vector2 = p1 - nrm * (w * 0.46)
	var q3: Vector2 = inner0 - nrm * (w * 0.46)
	draw_colored_polygon(PackedVector2Array([q0, q1, q2, q3]), col)
	# Glass outline and rim.
	draw_polyline(PackedVector2Array([p0 + nrm * (w * 0.5), p1 + nrm * (w * 0.5), p1 - nrm * (w * 0.5), p0 - nrm * (w * 0.5), p0 + nrm * (w * 0.5)]), Color(1, 1, 1, 0.55), 2.0, true)
	draw_line(p0 + nrm * (w * 0.5), p0 - nrm * (w * 0.5), Color(1, 1, 1, 0.8), 3.0, true)


func _draw_stream(x: float, col: Color, kind: int, level: float) -> void:
	if t < 0.6:
		return
	var fall: float = level - LIP_Y
	if fall <= 4.0:
		return
	var w0: float = 11.0 if kind == 0 else (13.0 if kind == 1 else 18.0)
	var grav: float = 900.0 if kind == 0 else (520.0 if kind == 1 else 260.0)
	var v0: float = 120.0 if kind == 0 else 90.0
	var steps: int = 26
	var left: PackedVector2Array = PackedVector2Array()
	var right: PackedVector2Array = PackedVector2Array()
	var break_y: float = LIP_Y + (110.0 if kind == 0 else 100000.0)
	for s: int in range(steps + 1):
		var y: float = LIP_Y + fall * float(s) / float(steps)
		var d: float = maxf(0.0, y - LIP_Y)
		var v: float = sqrt(v0 * v0 + 2.0 * grav * d)
		var w: float = w0 * sqrt(v0 / maxf(v, 1.0))
		w = maxf(w, 2.2)
		left.append(Vector2(x - w * 0.5, y))
		right.append(Vector2(x + w * 0.5, y))
	var poly: PackedVector2Array = PackedVector2Array()
	poly.append_array(left)
	for s: int in range(right.size() - 1, -1, -1):
		poly.append(right[s])
	if kind == 0:
		# Thin water: solid rope to the break point, then droplets.
		var rope: PackedVector2Array = PackedVector2Array()
		for s: int in range(steps + 1):
			var y: float = LIP_Y + fall * float(s) / float(steps)
			if y > break_y:
				break
			var d: float = maxf(0.0, y - LIP_Y)
			var v: float = sqrt(v0 * v0 + 2.0 * grav * d)
			var w: float = maxf(w0 * sqrt(v0 / maxf(v, 1.0)), 2.2)
			rope.append(Vector2(x - w * 0.5, y))
			rope.append(Vector2(x + w * 0.5, y))
		if rope.size() >= 4:
			var solid: PackedVector2Array = PackedVector2Array()
			var half: int = rope.size() / 2
			for s: int in range(half):
				solid.append(rope[s * 2])
			for s: int in range(half - 1, -1, -1):
				solid.append(rope[s * 2 + 1])
			draw_colored_polygon(solid, col)
		var drop_v: float = sqrt(v0 * v0 + 2.0 * grav * (break_y - LIP_Y))
		var spacing: float = 34.0
		var phase: float = fmod(t * drop_v, spacing)
		var y2: float = break_y + phase
		while y2 < level - 6.0:
			var d2: float = maxf(0.0, y2 - LIP_Y)
			var v2: float = sqrt(v0 * v0 + 2.0 * grav * d2)
			var r: float = clampf(4.2 * sqrt(drop_v / maxf(v2, 1.0)), 1.6, 4.6)
			draw_circle(Vector2(x, y2), r, col)
			y2 += spacing
	else:
		draw_colored_polygon(poly, col)
		# Bright core down the middle of the rope.
		var core: PackedVector2Array = PackedVector2Array()
		for s: int in range(steps + 1):
			var y: float = LIP_Y + fall * float(s) / float(steps)
			core.append(Vector2(x - 1.4, y))
			core.append(Vector2(x + 1.4, y))
		var core_poly: PackedVector2Array = PackedVector2Array()
		for s: int in range(steps + 1):
			core_poly.append(core[s * 2])
		for s: int in range(steps, -1, -1):
			core_poly.append(core[s * 2 + 1])
		draw_colored_polygon(core_poly, col.lightened(0.35))


func _draw_glass(x: float, col: Color, level: float, kind: int) -> void:
	var glass: Rect2 = Rect2(x - GLASS_HALF, GLASS_TOP, GLASS_HALF * 2.0, GLASS_BOTTOM - GLASS_TOP)
	# Liquid body with a slight dip where the stream lands.
	var surf: float = level
	var poly: PackedVector2Array = PackedVector2Array()
	var steps: int = 16
	for s: int in range(steps + 1):
		var fx: float = float(s) / float(steps)
		var px: float = glass.position.x + glass.size.x * fx
		var dist: float = absf(px - x) / GLASS_HALF
		var dip: float = -6.0 * exp(-dist * dist * 18.0) * clampf(1.0 - absf(t - 1.2) * 0.2, 0.2, 1.0)
		if kind == 2:
			dip *= 0.3
		var ripple: float = sin(fx * TAU * 1.5 + t * 5.0) * 1.6
		poly.append(Vector2(px, surf + dip + ripple))
	poly.append(Vector2(glass.position.x + glass.size.x, glass.position.y + glass.size.y))
	poly.append(Vector2(glass.position.x, glass.position.y + glass.size.y))
	draw_colored_polygon(poly, col)
	# Glass outline and highlight.
	draw_rect(glass, Color(1, 1, 1, 0.5), false, 3.0)
	draw_rect(Rect2(glass.position.x + 9.0, glass.position.y + 10.0, 5.0, glass.size.y - 20.0), Color(1, 1, 1, 0.16))
	# Splash: a small crown where the stream meets the surface.
	if kind < 2:
		var n: int = 7 if kind == 0 else 4
		for d: int in range(n):
			var phase: float = fmod(t * 2.6 + float(d) * 0.13, 1.0)
			var ang: float = -PI * 0.5 + (float(d) / float(n) - 0.5) * 2.2
			var spd: float = 60.0 if kind == 0 else 32.0
			var px2: float = x + cos(ang) * spd * phase
			var py2: float = surf - sin(ang) * spd * phase + 120.0 * phase * phase
			var r2: float = (2.6 if kind == 0 else 3.2) * (1.0 - phase)
			if r2 > 0.3 and py2 < surf + 20.0:
				draw_circle(Vector2(px2, py2), r2, col.lightened(0.2))
