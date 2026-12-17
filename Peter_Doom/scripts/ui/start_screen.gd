extends CanvasLayer
## "Tap to play" screen. Browsers only allow audio and mouse capture after a
## user gesture, so the game starts paused behind this screen.

@onready var dim: ColorRect = $Dim
@onready var title: Label = $Title
@onready var prompt: Label = $Prompt
@onready var rotate_hint: Label = $RotateHint

var _can_start := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().paused = true
	rotate_hint.add_theme_font_size_override("font_size", 24)
	for l in [title, prompt, rotate_hint]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_color_override("font_outline_color", Color.BLACK)
		l.add_theme_constant_override("outline_size", 8)
	for l in [title, prompt, rotate_hint]:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.text = "HOOKAH HUNTER"
	prompt.text = "Tap or click to play\n\nSmoke the guards. Every kill is a point.\n\nPhone: left stick moves, right stick looks, hold LIGHT (centre) to fill the chamber, release to puff\n\nDesktop: WASD + mouse, hold left click to charge, release to puff"
	rotate_hint.text = ""
	get_viewport().size_changed.connect(_layout)
	_layout()
	await get_tree().create_timer(0.35, true).timeout
	_can_start = true


func _layout() -> void:
	var vp := get_viewport().get_visible_rect().size
	dim.size = vp
	var m := 24.0
	var k := clampf(vp.x / 720.0 if vp.y > vp.x else vp.y / 720.0, 0.6, 1.6)
	title.add_theme_font_size_override("font_size", int(64 * k))
	prompt.add_theme_font_size_override("font_size", int(28 * k))
	title.position = Vector2(m, vp.y * 0.16)
	title.size = Vector2(vp.x - m * 2.0, 90 * k)
	prompt.position = Vector2(m, vp.y * 0.38)
	prompt.size = Vector2(vp.x - m * 2.0, vp.y * 0.4)
	rotate_hint.visible = false


func _input(event: InputEvent) -> void:
	if not _can_start:
		return
	var touch := event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed
	var click := event is InputEventMouseButton and (event as InputEventMouseButton).pressed
	var key := event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo
	if not (touch or click or key):
		return
	_can_start = false
	get_viewport().set_input_as_handled()
	if not touch and not GameManager.touch_active:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED   # must happen inside the gesture
	AudioManager.play_music("gameplay")                # first gesture: the browser now allows audio
	await get_tree().process_frame                     # so this click isn't read as "fire"
	GameManager.has_started = true
	get_tree().paused = false
	queue_free()
