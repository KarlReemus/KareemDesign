extends Node
## Email / lead capture (autoload "LeadService").
## Web build: shows an HTML overlay (reliable mobile keyboard) and POSTs to GameConfig.LEAD_WEBHOOK_URL.
## Desktop / editor: the game shows its own form; leads go to user://leads.csv (+ the webhook if set).

signal finished(ok: bool, email: String)

var _js_callback: JavaScriptObject

static func is_valid_email(e: String) -> bool:
	var re := RegEx.new()
	re.compile("^[^@\\s]+@[^@\\s]+\\.[^@\\s]{2,}$")
	return re.search(e.strip_edges()) != null

# ------------------------------------------------------------------ web overlay
func open_web_form(meta: Dictionary) -> void:
	var win := JavaScriptBridge.get_interface("window")
	_js_callback = JavaScriptBridge.create_callback(_on_js_result)
	win.sirBillOnResult = _js_callback
	var opts := {
		"webhook": GameConfig.LEAD_WEBHOOK_URL,
		"noCors": GameConfig.LEAD_NO_CORS,
		"consent": GameConfig.CONSENT_TEXT,
		"business": GameConfig.BUSINESS_NAME.to_upper(),
		"meta": meta,
	}
	JavaScriptBridge.eval(WebForm.JS + "\nwindow.sirBillShowForm(" + JSON.stringify(opts) + ");", true)

func _on_js_result(args: Array) -> void:
	var status := str(args[0]) if args.size() > 0 else "cancel"
	var email := str(args[1]) if args.size() > 1 else ""
	finished.emit(status == "ok", email if status == "ok" else "")

# ------------------------------------------------------------------ native form
func submit_native(email: String, meta: Dictionary) -> void:
	var payload := meta.duplicate()
	payload["email"] = email.strip_edges()
	payload["consent"] = true
	payload["source"] = "sir-bill-power-wash-game"
	payload["ts"] = Time.get_datetime_string_from_system(true)
	_save_local(payload)
	if GameConfig.LEAD_WEBHOOK_URL == "":
		finished.emit(true, email)
		return
	var http := HTTPRequest.new()
	add_child(http)
	http.request_completed.connect(_on_http_done.bind(http, email))
	var err := http.request(GameConfig.LEAD_WEBHOOK_URL, ["Content-Type: application/json"], HTTPClient.METHOD_POST, JSON.stringify(payload))
	if err != OK:
		http.queue_free()
		finished.emit(false, email)

func _on_http_done(_result: int, code: int, _headers: PackedStringArray, _body: PackedByteArray, http: HTTPRequest, email: String) -> void:
	http.queue_free()
	finished.emit(code >= 200 and code < 300, email)

func _save_local(p: Dictionary) -> void:
	var path := "user://leads.csv"
	var f: FileAccess
	if FileAccess.file_exists(path):
		f = FileAccess.open(path, FileAccess.READ_WRITE)
		f.seek_end()
	else:
		f = FileAccess.open(path, FileAccess.WRITE)
		f.store_line("timestamp,email,wall,time_left,attempts")
	if f == null:
		return
	f.store_line("%s,%s,%s,%s,%s" % [p.get("ts", ""), str(p.get("email", "")).replace(",", " "), p.get("wall", ""), p.get("time_left", ""), p.get("attempts", "")])
	f.close()
