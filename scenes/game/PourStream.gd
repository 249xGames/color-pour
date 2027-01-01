class_name PourStream
extends Control
## The liquid leaving the lip: a shaped stream, not a line. Thickness follows the
## fluid: the house gel pours a slow rope that barely changes width and never
## breaks up, the watery colour thins as it falls and breaks into droplets over a
## long drop. Drawn as a filled shape with a bright core and darker edges.

signal stream_finished

var active: bool = false
var from_pos: Vector2 = Vector2.ZERO
var to_pos: Vector2 = Vector2.ZERO
var stream_color: Color = Color(1.0, 0.4, 0.6)
var progress: float = 0.0
var skin: String = "default"
var duration: float = 0.34
## Optional explicit control point (stream-local). When set, the stream follows
## the lip's arc through it instead of a fixed bow.
var control: Vector2 = Vector2.INF
var speed: float = 0.34
var reduced_motion: bool = false
## 1.0 = the house gel rope, 0.0 = water.
var viscosity: float = 1.0

const SAMPLES: int = 26


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	visible = false


func play(from_p: Vector2, to_p: Vector2, color_id: String, reduced: bool = false, p_control: Vector2 = Vector2.INF) -> void:
	from_pos = from_p
	to_pos = to_p
	control = p_control
	stream_color = PourColorPalette.color_of(color_id, skin)
	viscosity = PourColorPalette.viscosity_of(color_id)
	reduced_motion = reduced
	duration = 0.08 if reduced else 0.34
	speed = duration
	progress = 0.0
	active = true
	visible = true
	queue_redraw()


func _process(delta: float) -> void:
	if not active:
		return
	progress += delta / maxf(duration, 0.001)
	if progress >= 1.0:
		progress = 1.0
		active = false
		visible = false
		stream_finished.emit()
		return
	queue_redraw()


func _draw() -> void:
	if not active:
		return
	var fade: float = clampf(sin(progress * PI) * 1.6, 0.3, 1.0)
	var body: Color = stream_color.lightened(0.10)
	body.a = stream_color.a * fade
	var edge: Color = stream_color.darkened(0.18)
	edge.a = body.a
	var core: Color = stream_color.lightened(0.42)
	core.a = body.a

	var fall: float = from_pos.distance_to(to_pos)
	# Water starts breaking up only once it has fallen far enough to pinch.
	var break_t: float = 1.0
	if viscosity < 0.5 and fall > 150.0:
		break_t = clampf(150.0 / fall, 0.35, 0.8)

	var left: PackedVector2Array = PackedVector2Array()
	var right: PackedVector2Array = PackedVector2Array()
	var cores: PackedVector2Array = PackedVector2Array()
	var prev: Vector2 = _curve_point(0.0)
	for i in range(SAMPLES + 1):
		var t: float = float(i) / float(SAMPLES)
		if t > break_t:
			break
		var p: Vector2 = _curve_point(t)
		var dir: Vector2 = (p - prev).normalized()
		if dir == Vector2.ZERO:
			dir = Vector2.DOWN
		var nrm: Vector2 = Vector2(-dir.y, dir.x)
		var w: float = _width_at(t)
		left.append(p - nrm * w * 0.5)
		right.append(p + nrm * w * 0.5)
		cores.append(p)
		prev = p
	if left.size() >= 2:
		var poly: PackedVector2Array = PackedVector2Array()
		poly.append_array(left)
		for i in range(right.size() - 1, -1, -1):
			poly.append(right[i])
		draw_colored_polygon(poly, body)
		# Darker edges so the rope reads as a tube of liquid, not a stripe.
		draw_polyline(left, edge, 1.6, true)
		draw_polyline(right, edge, 1.6, true)
		# Bright core down the middle.
		var cw: float = 1.6 if viscosity > 0.5 else 1.1
		var core_l: PackedVector2Array = PackedVector2Array()
		var core_r: PackedVector2Array = PackedVector2Array()
		prev = _curve_point(0.0)
		for i in range(SAMPLES + 1):
			var t: float = float(i) / float(SAMPLES)
			if t > break_t:
				break
			var p: Vector2 = _curve_point(t)
			var dir: Vector2 = (p - prev).normalized()
			if dir == Vector2.ZERO:
				dir = Vector2.DOWN
			var nrm: Vector2 = Vector2(-dir.y, dir.x)
			core_l.append(p - nrm * cw * 0.5)
			core_r.append(p + nrm * cw * 0.5)
			prev = p
		var core_poly: PackedVector2Array = PackedVector2Array()
		core_poly.append_array(core_l)
		for i in range(core_r.size() - 1, -1, -1):
			core_poly.append(core_r[i])
		if core_poly.size() >= 3:
			draw_colored_polygon(core_poly, core)

	if break_t < 1.0:
		# Below the break: droplets, spaced by how fast the liquid is falling.
		var drop_col: Color = body
		var spacing: float = maxf(18.0, 26.0 * (1.0 - viscosity))
		var phase: float = fmod(progress * 3.4, 1.0) * spacing
		var t2: float = break_t
		var travelled: float = phase
		var total: float = (1.0 - break_t) * fall
		while travelled < total:
			var t3: float = break_t + travelled / maxf(fall, 1.0)
			if t3 >= 1.0:
				break
			var p: Vector2 = _curve_point(t3)
			var r: float = lerpf(4.6, 2.4, clampf(t3, 0.0, 1.0))
			draw_circle(p, r, drop_col)
			travelled += spacing
			t2 = t3

	if progress > 0.75:
		var sc: Color = core
		sc.a *= (progress - 0.75) / 0.25
		draw_circle(to_pos, 7.0 if viscosity > 0.5 else 5.0, sc)


## Thickness along the stream: the gel rope holds its width and only rounds off at
## the ends; water narrows as it accelerates.
func _width_at(t: float) -> float:
	var base: float = lerpf(11.0, 13.0, viscosity)
	var taper: float = lerpf(0.52, 0.94, viscosity)
	var w: float = base * lerpf(1.0, taper, t)
	# A rounded head and a slight swell where it leaves the lip.
	var head: float = 1.0 - 0.35 * clampf((t - 0.88) / 0.12, 0.0, 1.0)
	var lip: float = 1.0 + 0.18 * clampf(1.0 - t / 0.12, 0.0, 1.0)
	return maxf(1.6, w * head * lip)


func _curve_point(t: float) -> Vector2:
	var mid: Vector2 = control
	if mid == Vector2.INF:
		# Fallback bow when the caller does not route the arc itself.
		var bow: float = clampf(from_pos.distance_to(to_pos) * 0.30, 10.0, 200.0)
		mid = (from_pos + to_pos) * 0.5 + Vector2(0.0, -bow)
	var u: float = 1.0 - t
	return u * u * from_pos + 2.0 * u * t * mid + t * t * to_pos
