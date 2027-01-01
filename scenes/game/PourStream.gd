class_name PourStream
extends Control
## Arcing liquid stream drawn from the source tube to the destination tube.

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

const SAMPLES: int = 24


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	visible = false


func play(from_p: Vector2, to_p: Vector2, color_id: String, reduced: bool = false, p_control: Vector2 = Vector2.INF) -> void:
	from_pos = from_p
	to_pos = to_p
	control = p_control
	stream_color = PourColorPalette.color_of(color_id, skin)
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
	var fade: float = clampf(sin(progress * PI) * 1.4, 0.25, 1.0)
	var col: Color = stream_color.lightened(0.18)
	col.a = stream_color.a * fade
	var prev: Vector2 = _curve_point(0.0)
	for i in range(1, SAMPLES + 1):
		var t: float = float(i) / float(SAMPLES)
		var p: Vector2 = _curve_point(t)
		draw_line(prev, p, col, _width_at(t), true)
		prev = p

	if not reduced_motion:
		for i in 3:
			var frac: float = fmod(progress * 2.0 + float(i) * 0.33, 1.0)
			var dp: Vector2 = _curve_point(frac)
			var dc: Color = col.lightened(0.15)
			dc.a = col.a
			draw_circle(dp, 5.5, dc)

	if progress > 0.7:
		var sc: Color = col.lightened(0.1)
		sc.a *= (progress - 0.7) / 0.3
		draw_circle(to_pos, 8.0, sc)


func _width_at(t: float) -> float:
	if t < 0.5:
		return lerpf(10.0, 14.0, t * 2.0)
	return lerpf(14.0, 8.0, (t - 0.5) * 2.0)


func _curve_point(t: float) -> Vector2:
	var mid: Vector2 = control
	if mid == Vector2.INF:
		# Fallback bow when the caller does not route the arc itself.
		var bow: float = clampf(from_pos.distance_to(to_pos) * 0.30, 10.0, 200.0)
		mid = (from_pos + to_pos) * 0.5 + Vector2(0.0, -bow)
	var u: float = 1.0 - t
	return u * u * from_pos + 2.0 * u * t * mid + t * t * to_pos
