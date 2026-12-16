extends Control
## On-screen touch controls, built for PORTRAIT phones (landscape works too):
##   joystick (left thumb)   floating: appears where you touch in the lower left
##   drag to look            anywhere in the top half, or the lower right
##   LIGHT button            hold to light + fill the chamber, release to puff.
##                           Dragging while holding it also aims.
##   JUMP button
## All art is in assets/sprites/ui/ (joystick_base, joystick_knob, light_button[_pressed],
## jump_button[_pressed]); overwrite those PNGs with your own and it just works.
## The controls press the normal input actions, so keyboard/mouse/touch share the same game code.
##
## REPOSITION / RESIZE: open scenes/ui/touch_controls.tscn, select the "Pad" node and edit the
## exports in the Inspector (they are listed below). Positions are in pixels on the 720-wide
## portrait layout, measured from the bottom corners; they scale with the screen.
## TEST ON DESKTOP: tick "Always Show" below, or press F2 while playing: the mouse then acts as a finger.

signal look_delta(relative: Vector2)

const TEX_STICK_BASE := preload("res://assets/sprites/ui/joystick_base.png")
const TEX_STICK_KNOB := preload("res://assets/sprites/ui/joystick_knob.png")
const TEX_LIGHT := preload("res://assets/sprites/ui/light_button.png")
const TEX_LIGHT_ON := preload("res://assets/sprites/ui/light_button_pressed.png")
const TEX_JUMP := preload("res://assets/sprites/ui/jump_button.png")
const TEX_JUMP_ON := preload("res://assets/sprites/ui/jump_button_pressed.png")

const DEAD_ZONE := 0.15

@export_group("Portrait layout")
@export var portrait_stick := Vector2(145, 215)   ## joystick centre: px from the LEFT edge, px from the BOTTOM
@export var portrait_light := Vector2(140, 210)   ## light button centre: px from the RIGHT edge, from the BOTTOM
@export var portrait_jump := Vector2(140, 400)    ## jump button centre: px from the RIGHT edge, from the BOTTOM
@export_group("Landscape layout")
@export var landscape_stick := Vector2(170, 170)
@export var landscape_light := Vector2(150, 150)
@export var landscape_jump := Vector2(310, 95)
@export_group("Sizes (radius in px)")
@export var stick_radius := 105.0
@export var light_radius := 96.0
@export var jump_radius := 56.0
@export_group("Testing")
@export var always_show := false   ## show on desktop too (mouse acts as a finger), for layout work

var _vp := Vector2(720, 1280)
var _portrait := true
var _s := 1.0
var _fire_c := Vector2.ZERO
var _fire_r := 96.0
var _jump_c := Vector2.ZERO
var _jump_r := 56.0
var _stick_home := Vector2.ZERO
var _stick_r := 105.0

var _stick_id := -1
var _look_id := -1
var _fire_id := -1
var _jump_id := -1
var _stick_origin := Vector2.ZERO
var _stick_pos := Vector2.ZERO
var _charge := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	GameManager.touch_mode_changed.connect(func(active: bool) -> void:
		visible = active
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
	_fire_r = light_radius * _s
	_jump_r = jump_radius * _s
	_stick_r = stick_radius * _s
	var st := portrait_stick if _portrait else landscape_stick
	var li := portrait_light if _portrait else landscape_light
	var ju := portrait_jump if _portrait else landscape_jump
	_stick_home = Vector2(st.x * _s, _vp.y - st.y * _s)
	_fire_c = Vector2(_vp.x - li.x * _s, _vp.y - li.y * _s)
	_jump_c = Vector2(_vp.x - ju.x * _s, _vp.y - ju.y * _s)


func _is_stick_region(pos: Vector2) -> bool:
	if _portrait:
		return pos.x < _vp.x * 0.5 and pos.y >= _vp.y * 0.5
	return pos.x < _vp.x * 0.45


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
	elif _stick_id == -1 and _is_stick_region(pos):
		_stick_id = idx
		_stick_origin = pos
		_stick_pos = pos
	elif _look_id == -1 and not _is_stick_region(pos):
		_look_id = idx


func _touch_up(idx: int) -> void:
	if idx == _stick_id:
		_stick_id = -1
		_release_move()
	elif idx == _look_id:
		_look_id = -1
	elif idx == _fire_id:
		_fire_id = -1
		Input.action_release("fire")
	elif idx == _jump_id:
		_jump_id = -1
		Input.action_release("jump")


func _touch_drag(idx: int, pos: Vector2, rel: Vector2) -> void:
	if idx == _stick_id:
		_stick_pos = pos
		var v := (_stick_pos - _stick_origin) / _stick_r
		if v.length() > 1.0:
			v = v.normalized()
		_axis("move_left", "move_right", v.x)
		_axis("move_forward", "move_back", v.y)
	elif idx == _look_id or idx == _fire_id:
		look_delta.emit(rel)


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
	_stick_id = -1
	_look_id = -1
	_fire_id = -1
	_jump_id = -1
	_release_move()
	Input.action_release("fire")
	Input.action_release("jump")


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_WINDOW_FOCUS_OUT or what == NOTIFICATION_APPLICATION_FOCUS_OUT \
			or what == NOTIFICATION_PREDELETE:
		_release_all()


func _process(_delta: float) -> void:
	if visible:
		queue_redraw()


func _draw() -> void:
	# joystick
	var active := _stick_id != -1
	var base := _stick_origin if active else _stick_home
	var knob := base + (_stick_pos - base).limit_length(_stick_r) if active else base
	var a := 1.0 if active else 0.5
	_tex(TEX_STICK_BASE, base, _stick_r, Color(1, 1, 1, a))
	_tex(TEX_STICK_KNOB, knob, _stick_r * 0.42, Color(1, 1, 1, minf(a + 0.2, 1.0)))
	# light button (+ a ring that fills with the chamber)
	var pressed := _fire_id != -1
	_tex(TEX_LIGHT_ON if pressed else TEX_LIGHT, _fire_c, _fire_r, Color(1, 1, 1, 0.95 if pressed else 0.8))
	if _charge > 0.01:
		draw_arc(_fire_c, _fire_r + 12.0 * _s, -PI / 2.0, -PI / 2.0 + TAU * _charge, 56, Color(1, 0.95, 0.7, 0.95), 7.0 * _s, true)
	# jump
	_tex(TEX_JUMP_ON if _jump_id != -1 else TEX_JUMP, _jump_c, _jump_r, Color(1, 1, 1, 0.9 if _jump_id != -1 else 0.75))


func _tex(tex: Texture2D, center: Vector2, radius: float, modulate_color: Color) -> void:
	draw_texture_rect(tex, Rect2(center - Vector2(radius, radius), Vector2(radius, radius) * 2.0), false, modulate_color)
