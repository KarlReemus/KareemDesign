extends Area2D

# The laser. It builds itself in code, starts at the lead reindeer's eye and reaches past the right
# edge of the screen. While it is firing it destroys every obstacle it touches.
const LENGTH := 1600.0
const THICKNESS := 26.0
var firing := false
var t := 0.0
var sfx_timer := 0.0

func _init() -> void:
	collision_layer = 0
	collision_mask = 2            # looks for things on the "world" layer (obstacles, pickups)
	visible = false
	z_index = 5
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(LENGTH, THICKNESS)
	shape.shape = rect
	shape.position = Vector2(LENGTH / 2.0, 0.0)
	add_child(shape)

func set_firing(on: bool) -> void:
	if on == firing:
		return
	firing = on
	visible = on
	sfx_timer = 0.0

# Checked every physics frame: obstacles that are already inside the beam when you press fire still get hit.
func _physics_process(_delta: float) -> void:
	if not firing:
		return
	for a in get_overlapping_areas():
		if a.is_in_group("obstacle"):
			_zap(a)

func _process(delta: float) -> void:
	if not firing:
		return
	t += delta
	sfx_timer -= delta
	if sfx_timer <= 0.0:
		Sfx.play("laser")
		sfx_timer = 0.24
	queue_redraw()

func _draw() -> void:
	var flicker := 0.85 + 0.15 * sin(t * 60.0)
	draw_rect(Rect2(0, -15, LENGTH, 30), Color(1.0, 0.15, 0.2, 0.28 * flicker))      # soft glow
	draw_rect(Rect2(0, -9, LENGTH, 18), Color(1.0, 0.2, 0.25, 0.6))
	draw_rect(Rect2(0, -3.5, LENGTH, 7), Color(1.0, 0.96, 0.96, 1.0))                # white-hot core
	draw_circle(Vector2.ZERO, 13.0 * flicker, Color(1.0, 0.3, 0.3, 0.85))             # flash at the eye

func _zap(o: Area2D) -> void:
	if o.has_meta("zapped"):
		return
	o.set_meta("zapped", true)
	o.set_deferred("monitorable", false)        # can no longer hurt the reindeer
	Game.add_score(50)
	Sfx.play("zap")
	var tw := o.create_tween().set_parallel(true)
	tw.tween_property(o, "modulate", Color(3, 3, 3, 1), 0.08)
	tw.tween_property(o, "scale", Vector2(1.5, 1.5), 0.2)
	tw.chain().tween_property(o, "modulate:a", 0.0, 0.1)
	tw.chain().tween_callback(o.queue_free)
