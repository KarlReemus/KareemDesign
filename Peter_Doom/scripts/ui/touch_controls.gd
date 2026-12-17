extends Control
## On-screen touch controls for PORTRAIT phones (landscape works too).
##
## The bottom of the screen is a METAL CONTROL PANEL, separate from the gameplay view above it:
##   left stick    move
##   right stick   camera (look). Dragging anywhere in the game view also looks.
##   LIGHT button  centre of the panel. HOLD to light + fill the chamber, RELEASE to puff.
##   JUMP button   just above LIGHT
## All art is in assets/sprites/ui/ (control_panel, joystick_base, joystick_look_base, joystick_knob,
## light_button[_pressed], jump_button[_pressed]); overwrite those PNGs with your own.
## The controls press the normal input actions, so keyboard/mouse/touch share the same game code.
##
## REPOSITION / RESIZE: open scenes/ui/touch_controls.tscn, select the "Pad" node and edit the
## exports in the Inspector. Positions are pixels on the 720-wide portrait layout and scale with
## the screen. "From left/right/bottom" is written next to each one.
## TEST ON DESKTOP: tick "Always Show" below, or press F2 while playing: the mouse then acts as a finger.

signal look_delta(relative: Vector2)

const TEX_PANEL := preload("res://assets/sprites/ui/control_panel.png")
const TEX_STICK_BASE := preload("res://assets/sprites/ui/joystick_base.png")
const TEX_LOOK_BASE := preload("res://assets/sprites/ui/joystick_look_base.png")
const TEX_STICK_KNOB := preload("res://assets/sprites/ui/joystick_knob.png")
const TEX_LIGHT := preload("res://assets/sprites/ui/light_button.png")
const TEX_LIGHT_ON := preload("res://assets/sprites/ui/light_button_pressed.png")
const TEX_JUMP := preload("res://assets/sprites/ui/jump_button.png")
const TEX_JUMP_ON := preload("res://assets/sprites/ui/jump_button_pressed.png")

const PANEL_MARGINS := Vector3(44, 30, 10)   ## 9-slice margins of control_panel.png: left/right, top, bottom
const DEAD_ZONE := 0.12

@export_group("Metal panel")
@export var show_panel := true
@export var panel_height_portrait := 380.0    ## height of the metal strip at the bottom
@export var panel_height_landscape := 230.0
@export_group("Portrait layout")
@export var portrait_move_stick := Vector2(150, 190)   ## centre: px from the LEFT edge, px from the BOTTOM
@export var portrait_look_stick := Vector2(150, 190)   ## centre: px from the RIGHT edge, px from the BOTTOM
@export var portrait_light := Vector2(0, 190)          ## centre: x = px right of screen centre (0 = centred), y = from the BOTTOM
@export var portrait_jump := Vector2(0, 335)           ## same rules as the light button
@export_group("Landscape layout")
@export var landscape_move_stick := Vector2(150, 115)
@export var landscape_look_stick := Vector2(150, 115)
@export var landscape_light := Vector2(0, 115)
@export var landscape_jump := Vector2(170, 115)
@export_group("Sizes (radius in px)")
@export var stick_radius := 95.0
@export var light_radius := 88.0
@export var jump_radius := 46.0
@export_group("Camera stick feel")
@export var look_stick_speed := 700.0   ## pixels/second of camera turn at full deflection (higher = faster)
@export var look_stick_curve := 1.6     ## 1 = linear, higher = finer control near the centre
@export var drag_to_look := true        ## also let a finger drag in the game view to look
@export_group("Testing")
@export var always_show := false   ## show on desktop too (mouse acts as a finger), for layout work

var _vp := Vector2(720, 1280)
var _portrait := true
var _s := 1.0
var _panel_h := 0.0
var _fire_c := Vector2.ZERO
var _fire_r := 88.0
var _jump_c := Vector2.ZERO
var _jump_r := 46.0
var _move_home := Vector2.ZERO
var _look_home := Vector2.ZERO
var _stick_r := 95.0

var _move_id := -1
var _look_id := -1      # finger on the right camera stick
var _drag_id := -1      # finger dragging in the game view
var _fire_id := -1
var _jump_id := -1
var _move_pos := Vector2.ZERO
var _look_pos := Vector2.ZERO
var _look_vec := Vector2.ZERO
var _charge := 0.0
var _panel_style: StyleBoxTexture


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_panel_style = StyleBoxTexture.new()
	_panel_style.texture = TEX_PANEL
	_panel_style.texture_margin_left = PANEL_MARGINS.x
	_panel_style.texture_margin_right = PANEL_MARGINS.x
	_panel_style.texture_margin_top = PANEL_MARGINS.y
	_panel_style.texture_margin_bottom = PANEL_MARGINS.z
	_panel_style.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	_panel_style.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	GameManager.touch_mode_changed.connect(func(active: bool) -> void:
		visible = active
		_layout()
		if not active:
			_release_all())
	GameManager.game_over.connect(func(_k: int, _b: int, _n: bool) -> void: _release_all())
	if always_show:
		GameManager.set_touch_mode(true, true)
	visible = GameManager.touch_active
	var hookah := get_node_or_null("../../Hookah")
	if hookah:
		hookah.charge_changed.connect(func(v: float) -> void: _charge = v)
	get_viewport().size_changed.connect(_layout)
	_layout()


func _layout() -> void:
	_vp = get_viewport().get_visible_rect().size
	_portrait = _vp.y > _vp.x
	_s = clampf((_vp.x / 720.0) if _portrait else (_vp.y / 720.0), 0.6, 1.6)
	_panel_h = (panel_height_portrait if _portrait else panel_height_landscape) * _s if show_panel else 0.0
	_fire_r = light_radius * _s
	_jump_r = jump_radius * _s
	_stick_r = stick_radius * _s
	var mv := portrait_move_stick if _portrait else landscape_move_stick
	var lk := portrait_look_stick if _portrait else landscape_look_stick
	var li := portrait_light if _portrait else landscape_light
	var ju := portrait_jump if _portrait else landscape_jump
	_move_home = Vector2(mv.x * _s, _vp.y - mv.y * _s)
	_look_home = Vector2(_vp.x - lk.x * _s, _vp.y - lk.y * _s)
	_fire_c = Vector2(_vp.x * 0.5 + li.x * _s, _vp.y - li.y * _s)
	_jump_c = Vector2(_vp.x * 0.5 + ju.x * _s, _vp.y - ju.y * _s)
	# the HUD reads this so it can stand the bong on top of the panel
	GameManager.touch_panel_px = _panel_h if visible else 0.0


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventScreenTouch:
		var t := event as InputEventScreenTouch
		if t.pressed:
			_touch_down(t.index, t.position)
		else:
			_touch_up(t.index)
	elif event is InputEventScreenDrag:
		var d := event as InputEventScreenDrag
		_touch_drag(d.index, d.position, d.relative)
	elif GameManager.touch_preview:
		# desktop preview: the mouse acts as finger number 10
		if event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			var mb := event as InputEventMouseButton
			if mb.pressed:
				_touch_down(10, mb.position)
			else:
				_touch_up(10)
		elif event is InputEventMouseMotion and ((event as InputEventMouseMotion).button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
			var mm := event as InputEventMouseMotion
			_touch_drag(10, mm.position, mm.relative)


func _touch_down(idx: int, pos: Vector2) -> void:
	if _fire_id == -1 and pos.distance_to(_fire_c) <= _fire_r * 1.25:
		_fire_id = idx
		Input.action_press("fire")
	elif _jump_id == -1 and pos.distance_to(_jump_c) <= _jump_r * 1.35:
		_jump_id = idx
		Input.action_press("jump")
	elif pos.y >= _vp.y - _panel_h:
		# on the panel: left of the LIGHT button = move stick, right of it = camera stick
		var split := _fire_r * 0.9
		if pos.x < _fire_c.x - split:
			if _move_id == -1:
				_move_id = idx
				_move_pos = pos
				_update_move()
		elif pos.x > _fire_c.x + split:
			if _look_id == -1:
				_look_id = idx
				_look_pos = pos
				_update_look()
	elif drag_to_look and _drag_id == -1:
		_drag_id = idx


func _touch_up(idx: int) -> void:
	if idx == _move_id:
		_move_id = -1
		_release_move()
	elif idx == _look_id:
		_look_id = -1
		_look_vec = Vector2.ZERO
	elif idx == _drag_id:
		_drag_id = -1
	elif idx == _fire_id:
		_fire_id = -1
		Input.action_release("fire")
	elif idx == _jump_id:
		_jump_id = -1
		Input.action_release("jump")


func _touch_drag(idx: int, pos: Vector2, rel: Vector2) -> void:
	if idx == _move_id:
		_move_pos = pos
		_update_move()
	elif idx == _look_id:
		_look_pos = pos
		_update_look()
	elif idx == _drag_id or idx == _fire_id:
		look_delta.emit(rel)    # drag in the game view (or while holding LIGHT) also aims


func _update_move() -> void:
	var v := ((_move_pos - _move_home) / _stick_r).limit_length(1.0)
	_axis("move_left", "move_right", v.x)
	_axis("move_forward", "move_back", v.y)


func _update_look() -> void:
	_look_vec = ((_look_pos - _look_home) / _stick_r).limit_length(1.0)


func _axis(neg: String, pos_action: String, value: float) -> void:
	if value < -DEAD_ZONE:
		Input.action_press(neg, minf(-value, 1.0))
		Input.action_release(pos_action)
	elif value > DEAD_ZONE:
		Input.action_press(pos_action, minf(value, 1.0))
		Input.action_release(neg)
	else:
		Input.action_release(neg)
		Input.action_release(pos_action)


func _release_move() -> void:
	for a in ["move_left", "move_right", "move_forward", "move_back"]:
		Input.action_release(a)


func _release_all() -> void:
	_move_id = -1
	_look_id = -1
	_drag_id = -1
	_fire_id = -1
	_jump_id = -1
	_look_vec = Vector2.ZERO
	_release_move()
	Input.action_release("fire")
	Input.action_release("jump")


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_WINDOW_FOCUS_OUT or what == NOTIFICATION_APPLICATION_FOCUS_OUT \
			or what == NOTIFICATION_PREDELETE:
		_release_all()


func _process(delta: float) -> void:
	if not visible:
		return
	# camera stick: keeps turning for as long as it is held off-centre
	var m := _look_vec.length()
	if _look_id != -1 and m > DEAD_ZONE:
		var k := pow((m - DEAD_ZONE) / (1.0 - DEAD_ZONE), look_stick_curve)
		look_delta.emit(_look_vec / m * k * look_stick_speed * delta)
	queue_redraw()


func _draw() -> void:
	# metal panel
	if _panel_h > 0.0:
		var r := Rect2(0, _vp.y - _panel_h, _vp.x, _panel_h)
		draw_style_box(_panel_style, r)
		# soft shade at the top edge so the panel reads as a separate, raised strip
		for i in 6:
			draw_rect(Rect2(0, r.position.y - i * 2.0 - 2.0, _vp.x, 2.0), Color(0, 0, 0, 0.28 - i * 0.045))
	# move stick
	_stick(TEX_STICK_BASE, _move_home, _move_pos, _move_id != -1)
	# camera stick
	_stick(TEX_LOOK_BASE, _look_home, _look_pos, _look_id != -1)
	# light button (+ a ring that fills with the chamber)
	var pressed := _fire_id != -1
	_tex(TEX_LIGHT_ON if pressed else TEX_LIGHT, _fire_c, _fire_r, Color(1, 1, 1, 1.0 if pressed else 0.92))
	if _charge > 0.01:
		draw_arc(_fire_c, _fire_r + 12.0 * _s, -PI / 2.0, -PI / 2.0 + TAU * _charge, 56, Color(1, 0.95, 0.7, 0.95), 7.0 * _s, true)
	# jump
	_tex(TEX_JUMP_ON if _jump_id != -1 else TEX_JUMP, _jump_c, _jump_r, Color(1, 1, 1, 1.0 if _jump_id != -1 else 0.88))


func _stick(base_tex: Texture2D, home: Vector2, finger: Vector2, active: bool) -> void:
	var knob := home + (finger - home).limit_length(_stick_r) if active else home
	_tex(base_tex, home, _stick_r, Color(1, 1, 1, 1.0 if active else 0.85))
	_tex(TEX_STICK_KNOB, knob, _stick_r * 0.42, Color(1, 1, 1, 1.0))


func _tex(tex: Texture2D, center: Vector2, radius: float, modulate_color: Color) -> void:
	draw_texture_rect(tex, Rect2(center - Vector2(radius, radius), Vector2(radius, radius) * 2.0), false, modulate_color)
