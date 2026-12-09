class_name SprayFX
extends Node2D
## Water jet from the nozzle to the aim point + splash particles at the impact.

var active := false
var origin := Vector2.ZERO
var target := Vector2.ZERO
var _t := 0.0
var _splash: CPUParticles2D
var _mist: CPUParticles2D

static func dot_texture(px: int = 64) -> Texture2D:
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	g.offsets = PackedFloat32Array([0.0, 1.0])
	var t := GradientTexture2D.new()
	t.gradient = g
	t.width = px
	t.height = px
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	return t

func _ready() -> void:
	var tex := dot_texture()
	_splash = CPUParticles2D.new()
	_splash.texture = tex
	_splash.amount = 36
	_splash.lifetime = 0.55
	_splash.emitting = false
	_splash.local_coords = false
	_splash.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	_splash.emission_sphere_radius = 16.0
	_splash.direction = Vector2(0, -1)
	_splash.spread = 150.0
	_splash.gravity = Vector2(0, 1100)
	_splash.initial_velocity_min = 260.0
	_splash.initial_velocity_max = 520.0
	_splash.scale_amount_min = 0.10
	_splash.scale_amount_max = 0.28
	_splash.color = Color(0.82, 0.94, 1.0, 0.9)
	add_child(_splash)
	_mist = CPUParticles2D.new()
	_mist.texture = tex
	_mist.amount = 14
	_mist.lifetime = 0.6
	_mist.emitting = false
	_mist.local_coords = false
	_mist.direction = Vector2(0, -1)
	_mist.spread = 180.0
	_mist.gravity = Vector2.ZERO
	_mist.initial_velocity_min = 30.0
	_mist.initial_velocity_max = 110.0
	_mist.scale_amount_min = 0.9
	_mist.scale_amount_max = 1.8
	_mist.color = Color(1, 1, 1, 0.16)
	add_child(_mist)

func _process(delta: float) -> void:
	_t += delta
	_splash.emitting = active
	_mist.emitting = active
	_splash.position = target
	_mist.position = target
	queue_redraw()

func _bez(t: float, a: Vector2, c: Vector2, b: Vector2) -> Vector2:
	return a.lerp(c, t).lerp(c.lerp(b, t), t)

func _draw() -> void:
	if not active:
		return
	var a := origin
	var b := target
	var dist := a.distance_to(b)
	if dist < 4.0:
		return
	var ctrl := (a + b) * 0.5 + Vector2(0, dist * 0.07)
	var n := (b - a).orthogonal().normalized()
	var pts := PackedVector2Array()
	for i in 21:
		var t := i / 20.0
		pts.append(_bez(t, a, ctrl, b) + n * sin(_t * 40.0 + t * 18.0) * 2.5 * t)
	draw_polyline(pts, Color(0.72, 0.88, 1.0, 0.28), 24.0, true)
	draw_polyline(pts, Color(0.80, 0.93, 1.0, 0.50), 12.0, true)
	draw_polyline(pts, Color(1, 1, 1, 0.85), 4.0, true)
	for i in 8:
		var t := fposmod(_t * 2.8 + i / 8.0, 1.0)
		draw_circle(_bez(t, a, ctrl, b), 3.5, Color(1, 1, 1, 0.9))
	draw_circle(b, 34.0, Color(1, 1, 1, 0.14))
