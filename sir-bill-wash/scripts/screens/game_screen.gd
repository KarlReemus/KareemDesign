class_name GameScreen
extends Control
## One round: countdown -> 60 s of washing -> win / lose.

signal finished(result: Dictionary)

enum S { COUNT, PLAY, WON, LOST }

var cfg: WallConfig
var state: int = S.COUNT
var wall: Wall
var bill: SirBill
var fx: SprayFX
var hud: Hud
var button: WashButton
var aim := Vector2(540, 700)
var time_left := GameConfig.GAME_TIME
# test hooks
var debug_force_spray := false
var debug_skip_countdown := false

var _count_label: Label
var _hint: Label
var _count_t := 3.0
var _count_step := -1
var _last_sec := -1
var _prev_local := Vector2.ZERO
var _was_spraying := false
var _btn_touch := -1
var _aim_touch := -1
var _mouse_down := false
var _spray_idle := 0.0

static func create(c: WallConfig) -> GameScreen:
	var g := GameScreen.new()
	g.cfg = c
	return g

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bg := ColorRect.new()
	bg.color = Color("#07121f")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	wall = Wall.new()
	wall.position = GameConfig.WALL_RECT.position
	add_child(wall)
	wall.setup(cfg)
	wall.progress_changed.connect(func(p: float): hud.set_progress(p))

	bill = SirBill.new()
	bill.position = GameConfig.BILL_POS
	bill.scale = Vector2.ONE * GameConfig.BILL_SCALE
	add_child(bill)

	fx = SprayFX.new()
	add_child(fx)

	hud = Hud.new()
	add_child(hud)
	hud.setup(cfg)

	button = WashButton.new()
	add_child(button)

	_hint = UIKit.label(_hint_text(), 30, Color(1, 1, 1, 0.95), true)
	_hint.custom_minimum_size.x = 640
	_hint.size = Vector2(640, 90)
	_hint.position = Vector2(20, 1520)
	add_child(_hint)

	_count_label = UIKit.label("3", 300, Color.WHITE)
	_count_label.size = Vector2(1080, 360)
	_count_label.position = Vector2(0, 520)
	_count_label.add_theme_color_override("font_outline_color", UIKit.NAVY)
	_count_label.add_theme_constant_override("outline_size", 24)
	_count_label.pivot_offset = Vector2(540, 180)
	add_child(_count_label)

	bill.aim_at(aim)
	Analytics.track("game_start", {"wall": cfg.id, "attempt": GameState.attempts})
	if debug_skip_countdown:
		_count_t = 0.0

func _hint_text() -> String:
	if DisplayServer.is_touchscreen_available():
		return "%s\nHold WASH with one thumb, drag with the other to aim!" % cfg.tip
	return "%s\nMove the mouse to aim. Hold click or SPACE to spray!" % cfg.tip

# ------------------------------------------------------------------ input
func _input(e: InputEvent) -> void:
	if state != S.COUNT and state != S.PLAY:
		return
	if e is InputEventScreenTouch:
		var t := e as InputEventScreenTouch
		if t.pressed:
			if hud.mute_rect().has_point(t.position):
				return
			if button.hit(t.position) and _btn_touch == -1:
				_btn_touch = t.index
				button.pressed = true
			elif _aim_touch == -1:
				_aim_touch = t.index
				_set_aim(t.position)
		else:
			if t.index == _btn_touch:
				_btn_touch = -1
				button.pressed = false
			if t.index == _aim_touch:
				_aim_touch = -1
	elif e is InputEventScreenDrag:
		var d := e as InputEventScreenDrag
		if d.index == _aim_touch:
			_set_aim(d.position)
	elif e is InputEventMouseMotion:
		if e.device != InputEvent.DEVICE_ID_EMULATION:
			_set_aim((e as InputEventMouseMotion).position)
	elif e is InputEventMouseButton:
		var m := e as InputEventMouseButton
		if m.device != InputEvent.DEVICE_ID_EMULATION and m.button_index == MOUSE_BUTTON_LEFT:
			if m.pressed and hud.mute_rect().has_point(m.position):
				return
			_mouse_down = m.pressed
			if m.pressed:
				_set_aim(m.position)

func _set_aim(p: Vector2) -> void:
	var r := GameConfig.WALL_RECT
	aim = Vector2(clampf(p.x, r.position.x, r.end.x), clampf(p.y, r.position.y, r.end.y))

func _is_spraying() -> bool:
	if debug_force_spray:
		return true
	if button.pressed or _mouse_down or Input.is_key_pressed(KEY_SPACE):
		return true
	return GameConfig.SPRAY_ON_DRAG and _aim_touch != -1

# ------------------------------------------------------------------ loop
func _process(delta: float) -> void:
	match state:
		S.COUNT:
			_tick_count(delta)
			bill.aim_at(aim)
		S.PLAY:
			_tick_play(delta)

func _tick_count(delta: float) -> void:
	_count_t -= delta
	var step := int(ceil(_count_t))
	if step != _count_step:
		_count_step = step
		if step > 0:
			_count_label.text = str(step)
			Sfx.play("beep")
			_pop(_count_label)
		elif not debug_skip_countdown:
			_count_label.text = "WASH!"
			Sfx.play("go")
			_pop(_count_label)
	if _count_t <= 0.0:
		state = S.PLAY
		var t := create_tween()
		t.tween_interval(0.5)
		t.tween_property(_count_label, "modulate:a", 0.0, 0.3)

func _pop(c: Control) -> void:
	c.modulate.a = 1.0
	c.scale = Vector2(1.5, 1.5)
	var t := create_tween()
	t.tween_property(c, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _tick_play(delta: float) -> void:
	time_left = maxf(time_left - delta, 0.0)
	hud.set_time(time_left)
	var sec := int(ceil(time_left))
	if sec != _last_sec:
		_last_sec = sec
		if sec <= 10 and sec > 0:
			Sfx.play("tick")
	if _hint.modulate.a > 0.0 and time_left < GameConfig.GAME_TIME - 6.0:
		_hint.modulate.a = maxf(_hint.modulate.a - delta * 2.0, 0.0)

	var spraying := _is_spraying()
	bill.aim_at(aim)
	bill.set_spraying(spraying)
	fx.active = spraying
	fx.origin = bill.get_nozzle_position()
	fx.target = aim
	var local := aim - wall.global_position
	if spraying:
		Sfx.start_spray()
		if not _was_spraying:
			_prev_local = local
		var step_px := GameConfig.BRUSH_RADIUS * GameConfig.MASK_SCALE * 0.5
		var n := maxi(1, int(ceil(_prev_local.distance_to(local) / step_px)))
		var each := GameConfig.SPRAY_RATE * cfg.rate_mult * delta / n
		for i in range(1, n + 1):
			wall.stamp(_prev_local.lerp(local, i / float(n)), each)
		_spray_idle = 0.0
	else:
		Sfx.stop_spray()
		_spray_idle += delta
		button.pulse = _spray_idle > 2.5
	_was_spraying = spraying
	_prev_local = local

	if wall.progress >= GameConfig.WIN_THRESHOLD:
		_win()
	elif time_left <= 0.0:
		_lose()

# ------------------------------------------------------------------ end states
func _result(won: bool) -> Dictionary:
	return {
		"won": won,
		"wall_id": cfg.id,
		"wall_title": cfg.title,
		"time_left": snappedf(time_left, 0.1),
		"elapsed": snappedf(GameConfig.GAME_TIME - time_left, 0.1),
		"progress": wall.progress,
	}

func _stop_fx() -> void:
	fx.active = false
	bill.set_spraying(false)
	Sfx.stop_spray()
	button.pressed = false
	button.pulse = false

func _win() -> void:
	state = S.WON
	_stop_fx()
	wall.finish_reveal(0.9)
	Sfx.play("win")
	_confetti()
	GameState.wins += 1
	Analytics.track("game_win", {"wall": cfg.id, "time_left": snappedf(time_left, 0.1)})
	_count_label.text = "CLEAN!"
	_pop(_count_label)
	var t := get_tree().create_timer(2.2)
	t.timeout.connect(func(): finished.emit(_result(true)))

func _lose() -> void:
	state = S.LOST
	_stop_fx()
	Sfx.play("lose")
	Analytics.track("game_lose", {"wall": cfg.id, "progress": snappedf(wall.progress, 0.01)})
	_count_label.text = "TIME'S UP!"
	_count_label.add_theme_font_size_override("font_size", 170)
	_pop(_count_label)
	var t := get_tree().create_timer(1.6)
	t.timeout.connect(func(): finished.emit(_result(false)))

func _confetti() -> void:
	var cols := [Color("#FF4FA3"), Color("#38D0FF"), Color("#FFD43B"), Color("#7CEB46"), Color("#FF8A2B")]
	for c in cols:
		var p := CPUParticles2D.new()
		p.position = Vector2(randf_range(200, 880), 140)
		p.amount = 36
		p.lifetime = 2.4
		p.one_shot = true
		p.explosiveness = 0.9
		p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		p.emission_rect_extents = Vector2(120, 10)
		p.direction = Vector2(0, 1)
		p.spread = 50.0
		p.gravity = Vector2(0, 700)
		p.initial_velocity_min = 300.0
		p.initial_velocity_max = 800.0
		p.angular_velocity_min = -400.0
		p.angular_velocity_max = 400.0
		p.scale_amount_min = 8.0
		p.scale_amount_max = 18.0
		p.color = c
		p.emitting = true
		add_child(p)
