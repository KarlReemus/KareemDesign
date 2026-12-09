class_name ResultScreen
extends Control
## Win: claim the free estimate (email). Lose: try again.

signal play_again

var result: Dictionary
var _v: VBoxContainer
var _status: Label
var _claim_btn: Button
var _form: Control

static func create(r: Dictionary) -> ResultScreen:
	var s := ResultScreen.new()
	s.result = r
	return s

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var won: bool = result.get("won", false)
	add_child(UIKit.gradient_bg(Color("#0B2C4B"), Color("#145A92") if won else Color("#2A3340")))
	add_child(UIKit.bubbles())
	if won:
		Sfx.play("win")

	_v = VBoxContainer.new()
	_v.set_anchors_preset(Control.PRESET_FULL_RECT)
	_v.alignment = BoxContainer.ALIGNMENT_CENTER
	_v.add_theme_constant_override("separation", 14)
	add_child(_v)

	var portrait := TextureRect.new()
	portrait.texture = load("res://assets/art/sir_bill/sir_bill_portrait_%s.png" % ("win" if won else "oops"))
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait.custom_minimum_size = Vector2(520, 660)
	portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_v.add_child(portrait)

	var title := UIKit.label("SQUEAKY CLEAN!" if won else "TIME'S UP!", 104, UIKit.GOLD if won else Color.WHITE)
	title.add_theme_color_override("font_outline_color", UIKit.NAVY)
	title.add_theme_constant_override("outline_size", 20)
	_v.add_child(title)

	if won:
		_v.add_child(UIKit.label("You washed the wall with %s seconds to spare!" % str(int(ceil(result.get("time_left", 0.0)))), 38, Color.WHITE, true))
		_v.add_child(UIKit.label("Sir Bill owes you a FREE estimate.", 42, UIKit.SKY, true))
		_status = UIKit.label("", 34, UIKit.GREEN, true)
		_v.add_child(_status)
		_claim_btn = UIKit.button("CLAIM MY FREE ESTIMATE", UIKit.GREEN, 50, 860, 140)
		_claim_btn.pressed.connect(_open_form)
		_v.add_child(_center(_claim_btn))
		_v.add_child(_center(_again_button()))
	else:
		_v.add_child(UIKit.label("You cleaned %d%% of the wall. So close!" % int(round(result.get("progress", 0.0) * 100.0)), 40, Color.WHITE, true))
		_v.add_child(UIKit.label("Beat the clock to win a FREE estimate.", 36, UIKit.SKY, true))
		var gap := Control.new()
		gap.custom_minimum_size = Vector2(0, 20)
		_v.add_child(gap)
		_v.add_child(_center(_again_button("TRY AGAIN", UIKit.GREEN, 140)))
	var site := UIKit.button("VISIT OUR WEBSITE", Color(1, 1, 1, 0.14), 34, 600, 96)
	site.pressed.connect(func(): OS.shell_open(GameConfig.WEBSITE_URL))
	_v.add_child(_center(site))

func _again_button(text := "PLAY AGAIN", color: Color = UIKit.BLUE, h := 110.0) -> Button:
	var b := UIKit.button(text, color, 44 if h < 120 else 60, 600 if h < 120 else 800, h)
	b.pressed.connect(func(): play_again.emit())
	return b

func _center(c: Control) -> CenterContainer:
	var r := CenterContainer.new()
	r.add_child(c)
	return r

# ------------------------------------------------------------------ email capture
func _meta() -> Dictionary:
	return {
		"wall": result.get("wall_id", ""),
		"time_left": result.get("time_left", 0.0),
		"attempts": GameState.attempts,
	}

func _open_form() -> void:
	Analytics.track("lead_form_open", {"wall": result.get("wall_id", "")})
	if OS.has_feature("web"):
		if not LeadService.finished.is_connected(_on_lead_done):
			LeadService.finished.connect(_on_lead_done)
		LeadService.open_web_form(_meta())
	else:
		_open_native_form()

func _on_lead_done(ok: bool, _email: String) -> void:
	if _form and is_instance_valid(_form):
		_form.queue_free()
	if ok:
		GameState.lead_sent = true
		Analytics.track("lead_submitted", {"wall": result.get("wall_id", "")})
		_status.text = "You're in! Sir Bill will be in touch."
		if _claim_btn:
			_claim_btn.disabled = true
			_claim_btn.text = "ESTIMATE REQUESTED"
	elif _status:
		_status.text = ""

func _open_native_form() -> void:
	var overlay := ColorRect.new()
	overlay.color = Color(0, 0, 0, 0.75)
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(overlay)
	_form = overlay
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UIKit.box(Color.WHITE, 40, 20))
	center.add_child(panel)
	var v := VBoxContainer.new()
	v.custom_minimum_size = Vector2(880, 0)
	v.add_theme_constant_override("separation", 18)
	panel.add_child(v)
	v.add_child(UIKit.label("Claim your FREE estimate", 54, UIKit.NAVY, true))
	var email := LineEdit.new()
	email.placeholder_text = "you@example.com"
	email.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_EMAIL_ADDRESS
	email.custom_minimum_size = Vector2(0, 100)
	email.add_theme_font_size_override("font_size", 44)
	v.add_child(email)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	var check := CheckBox.new()
	check.focus_mode = Control.FOCUS_NONE
	row.add_child(check)
	var consent := UIKit.label(GameConfig.CONSENT_TEXT, 26, Color("#41566B"), true)
	consent.custom_minimum_size.x = 740
	consent.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	row.add_child(consent)
	v.add_child(row)
	var err := UIKit.label("", 28, Color("#B3261E"), true)
	v.add_child(err)
	var send := UIKit.button("SEND MY REQUEST", UIKit.GREEN, 48, 840, 120)
	send.pressed.connect(func():
		if not LeadService.is_valid_email(email.text):
			err.text = "Please enter a valid email address."
		elif not check.button_pressed:
			err.text = "Please tick the box so we can contact you."
		else:
			send.disabled = true
			if not LeadService.finished.is_connected(_on_lead_done):
				LeadService.finished.connect(_on_lead_done)
			LeadService.submit_native(email.text, _meta()))
	v.add_child(send)
	var cancel := UIKit.button("NOT NOW", Color("#8798AA"), 34, 840, 90)
	cancel.pressed.connect(func(): overlay.queue_free())
	v.add_child(cancel)
	email.grab_focus()
