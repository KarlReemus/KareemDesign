extends Node2D

signal powerup_collected(kind)

const LaserBeam := preload("res://scenes/train/laser_beam.gd")
const EYE_OFFSET := Vector2(36, -31)       # where the lead reindeer's eye sits, relative to the reindeer

@export var present_scene: PackedScene
@export var max_speed := 650.0
@export var lead_accel := 10.0
@export var follow_rate := 9.0
@export var y_min := 100.0
@export var y_max := 400.0
@export var start_y := 300.0
@export var invuln_time := 1.2             # seconds of protection after losing a reindeer

var velocity_y := 0.0
var drop_cooldown := 0.0
var invuln := 0.0
var all_segments: Array[Area2D] = []       # every reindeer + the sleigh, even lost ones
var segments: Array[Area2D] = []           # who is still in the team (the sleigh is always last)
var home_x := {}
var fly_tweens: Array[Tween] = []
var beam: Area2D
var fall_label: Label

func _ready() -> void:
	for c in get_children():
		if not c.has_signal("hit_obstacle"):
			continue
		all_segments.append(c)
		home_x[c] = c.position.x
		c.hit_obstacle.connect(_on_hit)
		c.got_powerup.connect(func(k): powerup_collected.emit(k))
	beam = LaserBeam.new()
	add_child(beam)
	Game.state_changed.connect(_on_state)
	reset()

func reset() -> void:
	for tw in fly_tweens:
		if tw.is_valid():
			tw.kill()
	fly_tweens.clear()
	if fall_label:
		fall_label.queue_free()
		fall_label = null
	segments.assign(all_segments)
	velocity_y = 0.0
	drop_cooldown = 0.0
	invuln = 0.0
	beam.set_firing(false)
	for s in all_segments:
		s.position = Vector2(home_x[s], start_y)
		s.rotation = 0.0
		s.scale = Vector2.ONE
		s.modulate = Color.WHITE
		s.visible = true
		s.set_deferred("monitoring", true)
		var sp := s.get_node_or_null("Sprite2D")
		if sp and "row" in sp:
			sp.row = 0
	_mark_lead()

func _mark_lead() -> void:                 # the front reindeer always gets the red nose
	if segments.size() < 2:
		return
	var sp := segments[0].get_node_or_null("Sprite2D")
	if sp and "row" in sp:
		sp.row = 1

func _on_state(s) -> void:
	if s == Game.State.DYING:
		_play_fall()

# ---- hitting an obstacle: lose the front reindeer ----
func _on_hit(obstacle: Node) -> void:
	if invuln > 0.0 or not Game.running:
		return
	if is_instance_valid(obstacle):
		obstacle.queue_free()
	invuln = invuln_time
	Sfx.play("crash")
	if segments.size() > 1:
		_send_lead_flying()
	Game.lose_reindeer()                   # at zero reindeer this starts the fall animation

func _send_lead_flying() -> void:
	var lost: Area2D = segments.pop_front()
	lost.set_deferred("monitoring", false)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(lost, "position", lost.position + Vector2(260, -220), 0.7)
	tw.tween_property(lost, "rotation", 1.2, 0.7)
	tw.tween_property(lost, "modulate:a", 0.0, 0.7)
	tw.chain().tween_callback(func(): lost.visible = false)
	fly_tweens.append(tw)
	_mark_lead()

# ---- all reindeer lost: Santa and the sleigh tumble out of the sky ----
func _play_fall() -> void:
	beam.set_firing(false)
	Sfx.play("fall")
	beam.set_firing(false)
	var sleigh: Area2D = all_segments.back()
	sleigh.modulate = Color.WHITE
	sleigh.set_deferred("monitoring", false)
	var from := sleigh.position
	var dur := 1.7
	var tw := create_tween().set_parallel(true)
	tw.tween_property(sleigh, "position:y", from.y + 900.0, dur).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(sleigh, "position:x", from.x - 160.0, dur)
	tw.tween_property(sleigh, "rotation", -TAU * 1.5, dur)
	tw.tween_property(sleigh, "scale", Vector2(0.8, 0.8), dur)
	fall_label = Label.new()
	fall_label.text = "SAVE ME JEEBUS!"
	fall_label.add_theme_font_size_override("font_size", 52)
	fall_label.add_theme_color_override("font_color", Color(0.788, 0.0, 0.179, 1.0))
	fall_label.add_theme_color_override("font_outline_color", Color(0.1, 0.05, 0.2))
	fall_label.add_theme_constant_override("outline_size", 12)
	fall_label.position = from + Vector2(-90, -170)
	add_child(fall_label)
	tw.tween_property(fall_label, "position", from + Vector2(-260, 700), dur).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(fall_label, "rotation", -0.4, dur)
	tw.chain().tween_callback(Game.finish_run)
	tw.chain().tween_callback(func(): Sfx.play("thud"))
	fly_tweens.append(tw)

func _physics_process(delta: float) -> void:
	if not Game.running:
		return
	invuln = maxf(invuln - delta, 0.0)
	var blink := invuln > 0.0 and int(invuln * 14.0) % 2 == 0
	for s in segments:
		s.modulate.a = 0.35 if blink else 1.0
	var dir := Input.get_axis("move_up", "move_down")
	velocity_y = lerpf(velocity_y, dir * max_speed, 1.0 - exp(-lead_accel * delta))
	var lead := segments[0]
	lead.position.y = clampf(lead.position.y + velocity_y * delta, y_min, y_max)
	lead.rotation = (velocity_y / max_speed) * 0.3
	var t := 1.0 - exp(-follow_rate * delta)
	for i in range(1, segments.size()):
		var ahead := segments[i - 1]
		var seg := segments[i]
		seg.position.y = lerpf(seg.position.y, ahead.position.y, t)
		seg.rotation = lerp_angle(seg.rotation, (ahead.position - seg.position).angle() * 0.6, t)
	# laser eyes: only while the power-up is active, and only while the button is held
	beam.position = lead.position + EYE_OFFSET.rotated(lead.rotation)
	beam.set_firing(Game.laser_time > 0.0 and Input.is_action_pressed("fire_laser"))
	drop_cooldown -= delta
	if Input.is_action_just_pressed("drop_present") and drop_cooldown <= 0.0 and Game.use_present():
		var p := present_scene.instantiate()
		p.global_position = segments.back().global_position + Vector2(0, 50)
		get_parent().add_child(p)
		drop_cooldown = 0.25
		Sfx.play("drop")
