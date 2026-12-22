class_name DropParticle
extends Node2D
## Short-lived droplet with gravity; spawned by `burst()`.

var color: Color = Color(1.0, 0.4, 0.6)
var radius: float = 5.0
var velocity: Vector2 = Vector2.ZERO
var life: float = 0.6
var max_life: float = 0.6


static func burst(parent: Node, pos: Vector2, burst_color: Color, count: int = 10) -> void:
	if parent == null:
		return
	for i in count:
		var p: DropParticle = DropParticle.new()
		p.color = burst_color
		p.radius = randf_range(3.0, 7.0)
		p.position = pos
		var angle: float = randf_range(-PI * 0.75, -PI * 0.25)
		var speed: float = randf_range(120.0, 320.0)
		p.velocity = Vector2(cos(angle), sin(angle)) * speed
		p.max_life = randf_range(0.45, 0.85)
		p.life = p.max_life
		parent.add_child(p)


func _process(delta: float) -> void:
	if life <= 0.0:
		queue_free()
		return
	velocity.y += 500.0 * delta
	position += velocity * delta
	life -= delta
	if life <= 0.0:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var a: float = clampf(life / maxf(max_life, 0.001), 0.0, 1.0)
	var r: float = radius * (0.35 + 0.65 * a)
	var c: Color = Color(color.r, color.g, color.b, color.a * a)
	draw_circle(Vector2.ZERO, r, c)
