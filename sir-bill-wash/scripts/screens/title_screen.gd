class_name TitleScreen
extends Control

signal play_pressed

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(UIKit.gradient_bg(Color("#0B2C4B"), Color("#145A92")))
	add_child(UIKit.bubbles())

	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 10)
	add_child(v)

	v.add_child(UIKit.label(GameConfig.BUSINESS_NAME.to_upper(), 32, UIKit.SKY))
	var portrait := TextureRect.new()
	portrait.texture = load("res://assets/art/sir_bill/sir_bill_logo_pose.png")
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait.custom_minimum_size = Vector2(430, 720)
	portrait.pivot_offset = Vector2(215, 720)
	portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	v.add_child(portrait)
	var l1 := UIKit.label("POWER WASH", 124, Color.WHITE)
	var l2 := UIKit.label("CHALLENGE", 124, UIKit.GOLD)
	for l in [l1, l2]:
		l.add_theme_color_override("font_outline_color", UIKit.NAVY)
		l.add_theme_constant_override("outline_size", 20)
	v.add_child(l1)
	v.add_child(l2)
	v.add_child(UIKit.label("Clean the wall in %d seconds\nand win a FREE estimate from Sir Bill!" % int(GameConfig.GAME_TIME), 40, Color.WHITE))
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 24)
	v.add_child(gap)
	var row := CenterContainer.new()
	var b := UIKit.button("PLAY", UIKit.GREEN, 72, 700, 150)
	b.pressed.connect(func(): play_pressed.emit())
	row.add_child(b)
	v.add_child(row)

	portrait.scale = Vector2(0.9, 0.9)
	portrait.modulate.a = 0.0
	var t := create_tween().set_parallel(true)
	t.tween_property(portrait, "scale", Vector2.ONE, 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(portrait, "modulate:a", 1.0, 0.4)
