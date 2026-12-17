extends CanvasLayer
## HUD: the animated bong, the smoke that fills its chamber, the charge bar,
## health and status. Laid out for PORTRAIT first (phones), but it adapts to
## landscape/desktop windows too.
##
## Weapon animations (resources/bong_frames.tres):
##   idle     unlit bong
##   light    unlit -> lit (hand brings the lighter to the bowl)
##   lit      lit, with a flickering flame glow (loops while you hold the button)
##   release  lit -> unlit (hand pulls away)
## The smoke in the chamber is a shader (shaders/bong_smoke.gdshader) driven by the charge level.

const ART := Vector2(623, 774)          # size of the bong art in px
const BONG_CENTER_X := 190.0            # x of the bong's centre inside the art
const BONG_MOUTH := Vector2(190, 178)   # top of the tube (exhale puffs start here)

@export var tex_puff: Texture2D

@export_group("Bong placement")
@export_range(0.0, 1.0) var bong_x_portrait := 0.46        ## screen x of the bong's centre (fraction of screen width)
@export_range(0.0, 0.4) var bong_bottom_portrait := 0.11   ## gap under the bong (fraction of screen height)
@export_range(0.2, 0.8) var bong_height_portrait := 0.42   ## bong size (fraction of screen height)
@export_range(0.0, 1.0) var bong_x_landscape := 0.62
@export_range(0.0, 0.4) var bong_bottom_landscape := 0.02
@export_range(0.2, 0.9) var bong_height_landscape := 0.55

@export_group("Bong placement with the touch panel")
@export_range(0.0, 1.0) var touch_bong_x_portrait := 0.30   ## when the metal panel is showing the bong stands ON it
@export_range(0.0, 1.0) var touch_bong_x_landscape := 0.62
@export_range(0.2, 0.8) var touch_bong_height := 0.46       ## bong size on touch screens (fraction of screen height)

@export_group("Text")
@export var margin := 16.0   ## px from the screen edges (scales with screen size)
@export_range(0.1, 0.9) var message_y := 0.42               ## where the kill message flashes (fraction of screen height)

@onready var weapon_root: Node2D = $WeaponRoot
@onready var weapon: AnimatedSprite2D = $WeaponRoot/Weapon
@onready var smoke_fill: Sprite2D = $WeaponRoot/SmokeFill
@onready var cross_h: ColorRect = $CrosshairH
@onready var cross_v: ColorRect = $CrosshairV
@onready var charge_bar: ProgressBar = $ChargeBar
@onready var health_label: Label = $HealthLabel
@onready var status_label: Label = $StatusLabel
@onready var hint_label: Label = $HintLabel
@onready var flash: ColorRect = $DamageFlash
@onready var overlay: ColorRect = $EndOverlay
@onready var end_label: Label = $EndOverlay/EndLabel
@onready var kill_label: Label = $KillMessage

var _player: CharacterBody3D
var _vp := Vector2(720, 1280)
var _portrait := true
var _ui := 1.0
var _weapon_scale := 0.5
var _weapon_base := Vector2.ZERO
var _target_charge := 0.0
var _shown_charge := 0.0
var _state := 0
var _kick := 0.0
var _bob_time := 0.0
var _last_hp := 100
var _hint_time := 0.0
var _panel_px := 0.0
var _msg_tween: Tween
var _last_msg := ""


func _ready() -> void:
	_player = get_parent() as CharacterBody3D
	var hookah: Hookah = get_parent().get_node("Hookah")
	hookah.state_changed.connect(_on_state_changed)
	hookah.charge_changed.connect(func(v: float) -> void: _target_charge = v)
	hookah.fired.connect(_on_fired)
	weapon.animation_finished.connect(_on_anim_finished)
	weapon.play("idle")
	GameManager.player_health_changed.connect(_on_health_changed)
	GameManager.game_over.connect(_on_game_over)
	GameManager.touch_mode_changed.connect(_on_touch_mode_changed)
	GameManager.kill_scored.connect(_on_kill_scored)

	for l in [health_label, status_label, hint_label]:
		l.add_theme_color_override("font_outline_color", Color.BLACK)
		l.add_theme_constant_override("outline_size", 6)
	hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	end_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	end_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	end_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	charge_bar.show_percentage = false
	kill_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	kill_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	kill_label.add_theme_color_override("font_outline_color", Color.BLACK)
	kill_label.add_theme_constant_override("outline_size", 14)
	overlay.visible = false
	_update_hint()

	_last_hp = GameManager.player_hp
	_on_health_changed(GameManager.player_hp, GameManager.max_hp)
	get_viewport().size_changed.connect(_layout)
	_layout()


# ------------------------------------------------------------------ layout

func _update_hint() -> void:
	if GameManager.touch_active:
		hint_label.text = "Left stick: move  |  Right stick: look  |  HOLD the LIGHT button (centre) to light + fill the chamber, RELEASE to puff smoke at the guards"
	else:
		hint_label.text = "WASD move  |  Mouse look  |  HOLD left click: light + charge, RELEASE: puff  |  Esc: free mouse  |  R: restart  |  F2: preview touch controls"


func _on_touch_mode_changed(_active: bool) -> void:
	_update_hint()
	_hint_time = 0.0
	hint_label.modulate.a = 1.0
	_layout()


func _layout() -> void:
	_vp = get_viewport().get_visible_rect().size
	_portrait = _vp.y > _vp.x
	_ui = clampf((_vp.x / 720.0) if _portrait else (_vp.y / 720.0), 0.6, 1.6)

	_panel_px = GameManager.touch_panel_px
	var ratio := bong_height_portrait if _portrait else bong_height_landscape
	if _panel_px > 0.0:
		ratio = touch_bong_height if _portrait else minf(touch_bong_height, bong_height_landscape)
	_weapon_scale = (_vp.y * ratio) / ART.y
	weapon_root.scale = Vector2.ONE * _weapon_scale
	var h := ART.y * _weapon_scale
	var cx := bong_x_portrait if _portrait else bong_x_landscape
	var bottom := bong_bottom_portrait if _portrait else bong_bottom_landscape
	if _panel_px > 0.0:
		# the bong stands on the metal panel (bottom edge of the glass is at ~96% of the art height)
		cx = touch_bong_x_portrait if _portrait else touch_bong_x_landscape
		_weapon_base = Vector2(_vp.x * cx - BONG_CENTER_X * _weapon_scale, _vp.y - _panel_px - h * 0.96 + 8.0 * _ui)
	else:
		_weapon_base = Vector2(_vp.x * cx - BONG_CENTER_X * _weapon_scale, _vp.y - h * 0.96 - _vp.y * bottom)
	kill_label.add_theme_font_size_override("font_size", int(68 * _ui))
	kill_label.position = Vector2(0, _vp.y * message_y - 60.0 * _ui)
	kill_label.size = Vector2(_vp.x, 120.0 * _ui)
	kill_label.pivot_offset = kill_label.size * 0.5

	for l in [health_label, status_label]:
		l.add_theme_font_size_override("font_size", int(22 * _ui))
	hint_label.add_theme_font_size_override("font_size", int(16 * _ui))
	end_label.add_theme_font_size_override("font_size", int(40 * _ui))

	cross_h.size = Vector2(16, 2) * _ui
	cross_h.position = _vp * 0.5 - cross_h.size * 0.5
	cross_v.size = Vector2(2, 16) * _ui
	cross_v.position = _vp * 0.5 - cross_v.size * 0.5

	var m := margin * _ui
	if _portrait:
		status_label.position = Vector2(m, 18 * _ui)
		health_label.position = Vector2(m, 50 * _ui)
		charge_bar.position = Vector2(m, 88 * _ui)
		charge_bar.size = Vector2(_vp.x - m * 2.0, 14 * _ui)
		hint_label.position = Vector2(m, 112 * _ui)
		hint_label.size = Vector2(_vp.x - m * 2.0, 60 * _ui)
	else:
		status_label.position = Vector2(m, 14 * _ui)
		health_label.position = Vector2(m, 48 * _ui)
		charge_bar.position = Vector2(m, 86 * _ui)
		charge_bar.size = Vector2(300 * _ui, 16 * _ui)
		hint_label.position = Vector2(m, 112 * _ui)
		hint_label.size = Vector2(_vp.x * 0.6, 60 * _ui)

	flash.size = _vp
	overlay.position = Vector2.ZERO
	overlay.size = _vp
	end_label.position = Vector2(m, 0)
	end_label.size = Vector2(_vp.x - m * 2.0, _vp.y)


# ------------------------------------------------------------------ per-frame

func _process(delta: float) -> void:
	if not is_equal_approx(_panel_px, GameManager.touch_panel_px):
		_layout()
	_shown_charge = lerpf(_shown_charge, _target_charge, minf(delta * 12.0, 1.0))
	charge_bar.value = _shown_charge * 100.0
	(smoke_fill.material as ShaderMaterial).set_shader_parameter("fill", _shown_charge)
	_kick = lerpf(_kick, 0.0, minf(delta * 8.0, 1.0))
	flash.color.a = lerpf(flash.color.a, 0.0, minf(delta * 4.0, 1.0))

	var speed := Vector2(_player.velocity.x, _player.velocity.z).length()
	if speed > 0.5 and _player.is_on_floor():
		_bob_time += delta * 9.0
	var bob := Vector2(sin(_bob_time) * 8.0, absf(cos(_bob_time)) * 8.0) * _ui
	var shake := Vector2.ZERO
	if _state == Hookah.State.COUGHING:
		shake = Vector2(randf_range(-7, 7), randf_range(-7, 7)) * _ui
	weapon_root.position = _weapon_base + bob + shake + Vector2(0, _kick * _ui)

	_hint_time += delta
	if _hint_time > 14.0:
		hint_label.modulate.a = maxf(hint_label.modulate.a - delta * 0.5, 0.0)

	var alive := get_tree().get_nodes_in_group("enemy").size()
	status_label.text = "KILLS  %d    BEST  %d    GUARDS  %d" % [GameManager.kills, GameManager.best_score, alive]


# ------------------------------------------------------------------ weapon animation

func _on_state_changed(new_state: int) -> void:
	_state = new_state
	match new_state:
		Hookah.State.LIGHTING:
			weapon.play("light")
		Hookah.State.CHARGING:
			if weapon.animation == "light" and weapon.is_playing():
				pass                      # _on_anim_finished switches to "lit"
			else:
				weapon.play("lit")
		Hookah.State.RELEASING:
			weapon.play("release")
		_:
			if weapon.animation == "light" or weapon.animation == "lit":
				weapon.play("release")    # let go early: pull the lighter away
			elif weapon.animation != "release":
				weapon.play("idle")


func _on_anim_finished() -> void:
	match weapon.animation:
		"light":
			if _state == Hookah.State.LIGHTING or _state == Hookah.State.CHARGING:
				weapon.play("lit")
			else:
				weapon.play("release")
		"release":
			weapon.play("idle")


func _on_fired() -> void:
	_kick = 60.0
	# exhale: puffs of smoke leave the top of the bong
	for i in 6:
		var p := Sprite2D.new()
		p.texture = tex_puff
		p.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		p.position = BONG_MOUTH + Vector2(randf_range(-16, 16), randf_range(-8, 8))
		p.scale = Vector2.ONE * randf_range(1.2, 2.0)
		p.modulate = Color(1, 1, 1, 0.9)
		weapon_root.add_child(p)
		var dur := randf_range(0.5, 0.9)
		var tw := create_tween().set_parallel(true)
		tw.tween_property(p, "position", p.position + Vector2(randf_range(-80, 80), -randf_range(220, 420)), dur).set_ease(Tween.EASE_OUT)
		tw.tween_property(p, "scale", p.scale * randf_range(2.0, 3.0), dur)
		tw.tween_property(p, "modulate:a", 0.0, dur)
		tw.chain().tween_callback(p.queue_free)


# ------------------------------------------------------------------ kill messages

## Called on every kill. The text / sound / colour lists live in scripts/ui/kill_messages.gd.
func _on_kill_scored(total_kills: int, kills_in_shot: int) -> void:
	var m := KillMessages.pick(total_kills, kills_in_shot, _last_msg)
	if m.is_empty():
		return
	_last_msg = m["text"]
	_flash_message(m["text"], m["color"])
	AudioManager.play(m["sound"], 0.0, 0.0)


func _flash_message(text: String, color: Color) -> void:
	if _msg_tween:
		_msg_tween.kill()
	kill_label.text = text
	kill_label.add_theme_color_override("font_color", color)
	kill_label.visible = true
	kill_label.modulate.a = 1.0
	kill_label.scale = Vector2.ONE * 0.5
	_msg_tween = create_tween()
	_msg_tween.tween_property(kill_label, "scale", Vector2.ONE * 1.15, 0.14).set_ease(Tween.EASE_OUT)
	_msg_tween.tween_property(kill_label, "scale", Vector2.ONE, 0.08)
	_msg_tween.tween_interval(0.9)
	_msg_tween.tween_property(kill_label, "modulate:a", 0.0, 0.35)
	_msg_tween.tween_callback(func() -> void: kill_label.visible = false)


# ------------------------------------------------------------------ game events

func _on_health_changed(hp: int, max_hp: int) -> void:
	if hp < _last_hp:
		flash.color = Color(0.8, 0.0, 0.0, 0.45)
	_last_hp = hp
	health_label.text = "HEALTH  %d / %d" % [hp, max_hp]


func _on_game_over(kills: int, best: int, new_best: bool) -> void:
	overlay.visible = true
	var record := "\nNEW BEST!" if new_best else "\nBest: %d" % best
	end_label.text = "GAME OVER\n\nKills: %d%s\n\nTap, click or press R to play again" % [kills, record]
