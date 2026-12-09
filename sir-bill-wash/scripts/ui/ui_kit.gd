class_name UIKit
extends RefCounted
## Small helpers so every screen shares one look. Everything is built in code.

const NAVY := Color("#091F32")
const BLUE := Color("#2F7FD6")
const SKY := Color("#6C9BD1")
const LIGHT := Color("#F0F3F8")
const GOLD := Color("#FFC93C")
const GREEN := Color("#2DBE6C")

static func make_theme() -> Theme:
	var t := Theme.new()
	t.default_font = load("res://assets/fonts/DejaVuSans-Bold.ttf")
	t.default_font_size = 36
	return t

static func box(bg: Color, radius: int = 28, shadow: int = 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.set_corner_radius_all(radius)
	s.set_content_margin_all(20)
	if shadow > 0:
		s.shadow_size = shadow
		s.shadow_color = Color(0, 0, 0, 0.35)
		s.shadow_offset = Vector2(0, 6)
	return s

static func label(text: String, size: int, color: Color = Color.WHITE, wrap := false) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = 880
	return l

static func button(text: String, color: Color = BLUE, font_size: int = 48, width: float = 800.0, height: float = 130.0) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(width, height)
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", font_size)
	b.add_theme_color_override("font_color", Color.WHITE)
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	b.add_theme_color_override("font_pressed_color", Color.WHITE)
	b.add_theme_stylebox_override("normal", box(color, 34, 10))
	b.add_theme_stylebox_override("hover", box(color.lightened(0.10), 34, 10))
	b.add_theme_stylebox_override("pressed", box(color.darkened(0.15), 34, 2))
	b.pressed.connect(func(): Sfx.play("click"))
	return b

static func gradient_bg(top: Color, bottom: Color) -> TextureRect:
	var g := Gradient.new()
	g.colors = PackedColorArray([top, bottom])
	g.offsets = PackedFloat32Array([0.0, 1.0])
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill_from = Vector2(0, 0)
	gt.fill_to = Vector2(0, 1)
	gt.width = 8
	gt.height = 256
	var r := TextureRect.new()
	r.texture = gt
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r

static func bubbles() -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.texture = SprayFX.dot_texture()
	p.amount = 34
	p.lifetime = 9.0
	p.preprocess = 7.0
	p.position = Vector2(540, 1990)
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(560, 10)
	p.direction = Vector2(0, -1)
	p.spread = 12.0
	p.gravity = Vector2.ZERO
	p.initial_velocity_min = 90.0
	p.initial_velocity_max = 190.0
	p.scale_amount_min = 0.15
	p.scale_amount_max = 0.7
	p.color = Color(1, 1, 1, 0.13)
	return p
