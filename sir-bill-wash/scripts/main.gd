extends Control
## Screen router: Title -> Game -> Result -> (play again) Game ...

var _current: Control
var _fade: ColorRect

func _ready() -> void:
	theme = UIKit.make_theme()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade = ColorRect.new()
	_fade.color = Color("#07121f")
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.z_index = 100
	add_child(_fade)
	Analytics.track("game_loaded")
	_show_title()

func _show_title() -> void:
	var s := TitleScreen.new()
	s.play_pressed.connect(_start_game)
	_switch_to(s)

func _start_game() -> void:
	Sfx.start_music()
	GameState.attempts += 1
	var g := GameScreen.create(GameState.pick_wall())
	g.finished.connect(_show_result)
	_switch_to(g)

func _show_result(r: Dictionary) -> void:
	var s := ResultScreen.create(r)
	s.play_again.connect(_start_game)
	_switch_to(s)

func _switch_to(next: Control) -> void:
	_fade.mouse_filter = Control.MOUSE_FILTER_STOP
	var t := create_tween()
	t.tween_property(_fade, "modulate:a", 1.0, 0.18)
	await t.finished
	if is_instance_valid(_current):
		_current.queue_free()
	_current = next
	add_child(next)
	move_child(next, 0)
	var t2 := create_tween()
	t2.tween_property(_fade, "modulate:a", 0.0, 0.22)
	await t2.finished
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
