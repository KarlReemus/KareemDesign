class_name Hud
extends Control
## Top bar: wall name, big timer, progress bar, sound toggle.

var _timer: Label
var _title: Label
var _pct: Label
var _mute: Button
var _shown := 0.0
var _target := 0.0
const BAR := Rect2(60, 112, 840, 22)

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bar := ColorRect.new()
	bar.color = Color(0.035, 0.12, 0.2, 0.9)
	bar.size = Vector2(1080, 150)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bar)
	_title = UIKit.label("", 26, UIKit.SKY)
	_title.position = Vector2(0, 10)
	_title.size = Vector2(1080, 34)
	add_child(_title)
	_timer = UIKit.label("60", 84, Color.WHITE)
	_timer.position = Vector2(0, 14)
	_timer.size = Vector2(1080, 100)
	add_child(_timer)
	_pct = UIKit.label("0%", 30, Color.WHITE)
	_pct.position = Vector2(910, 100)
	_pct.size = Vector2(130, 44)
	add_child(_pct)
	_mute = Button.new()
	_mute.text = "SOUND ON"
	_mute.focus_mode = Control.FOCUS_NONE
	_mute.flat = true
	_mute.add_theme_font_size_override("font_size", 22)
	_mute.add_theme_color_override("font_color", UIKit.SKY)
	_mute.position = Vector2(850, 8)
	_mute.size = Vector2(220, 44)
	_mute.pressed.connect(_toggle_mute)
	add_child(_mute)
	Sfx.set_muted(Sfx.muted)
	_mute.text = "SOUND OFF" if Sfx.muted else "SOUND ON"

func setup(cfg: WallConfig) -> void:
	_title.text = cfg.title
	set_time(GameConfig.GAME_TIME)

func mute_rect() -> Rect2:
	return Rect2(_mute.global_position, _mute.size)

func _toggle_mute() -> void:
	Sfx.set_muted(not Sfx.muted)
	_mute.text = "SOUND OFF" if Sfx.muted else "SOUND ON"

func set_time(t: float) -> void:
	var s := maxi(int(ceil(t)), 0)
	_timer.text = str(s)
	var c := Color.WHITE
	if t <= 10.0:
		c = Color("#FF5A4F")
	elif t <= 20.0:
		c = UIKit.GOLD
	_timer.add_theme_color_override("font_color", c)

func set_progress(p: float) -> void:
	_target = p

func _process(delta: float) -> void:
	_shown = lerpf(_shown, _target, 1.0 - exp(-12.0 * delta))
	_pct.text = "%d%%" % int(round(_shown * 100.0))
	queue_redraw()

func _draw() -> void:
	draw_rect(BAR, Color(1, 1, 1, 0.14), true)
	var w := BAR.size.x * clampf(_shown, 0.0, 1.0)
	if w > 1.0:
		draw_rect(Rect2(BAR.position, Vector2(w, BAR.size.y)), UIKit.GREEN.lerp(UIKit.GOLD, 1.0 - clampf(_shown * 1.2, 0.0, 1.0)), true)
	# marker for the win line
	var x := BAR.position.x + BAR.size.x * GameConfig.WIN_THRESHOLD
	draw_rect(Rect2(x - 2, BAR.position.y - 6, 4, BAR.size.y + 12), Color(1, 1, 1, 0.8), true)
