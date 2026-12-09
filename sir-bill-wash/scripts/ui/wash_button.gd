class_name WashButton
extends Control
## Big round WASH button. Input is handled by GameScreen (multi-touch safe); this only draws.

var pressed := false
var pulse := false
var _t := 0.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(GameConfig.BUTTON_SIZE, GameConfig.BUTTON_SIZE)
	position = GameConfig.BUTTON_CENTER - size * 0.5

func hit(p: Vector2) -> bool:
	return (p - (global_position + size * 0.5)).length() <= size.x * 0.5 * 1.12

func _process(delta: float) -> void:
	_t += delta
	queue_redraw()

func _draw() -> void:
	var c := size * 0.5
	var r := minf(size.x, size.y) * 0.5 - 12.0
	var dn := 8.0 if pressed else 0.0
	if pulse and not pressed:
		var k := fposmod(_t * 1.4, 1.0)
		draw_arc(c, r + 10.0 + k * 40.0, 0.0, TAU, 64, Color(1, 1, 1, 0.55 * (1.0 - k)), 6.0, true)
	draw_circle(c + Vector2(0, 14.0 - dn), r, Color(0, 0, 0, 0.35))
	draw_circle(c + Vector2(0, dn), r, Color("#0E3A66"))
	draw_circle(c + Vector2(0, dn), r - 14.0, Color("#5BA4F0") if pressed else Color("#2F7FD6"))
	draw_circle(c + Vector2(0, dn - 22.0), r - 52.0, Color(1, 1, 1, 0.10))
	var f := get_theme_default_font()
	draw_string(f, Vector2(0, c.y + 24.0 + dn), "WASH", HORIZONTAL_ALIGNMENT_CENTER, size.x, 70, Color.WHITE)
