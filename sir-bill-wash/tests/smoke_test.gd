extends Node
## Headless smoke test + difficulty bot.
## Run:  godot --headless --fixed-fps 60 --path . tests/smoke_test.tscn
## Optional env: BOT_SPEED (screen px/s, default 900), BOT_SPACING (px between rows, default 66)

var fails := 0

func _check(name: String, ok: bool) -> void:
	print(("PASS  " if ok else "FAIL  "), name)
	if not ok:
		fails += 1

func _ready() -> void:
	_run.call_deferred()

func _run() -> void:
	var speed := float(OS.get_environment("BOT_SPEED")) if OS.get_environment("BOT_SPEED") != "" else 900.0
	var spacing := float(OS.get_environment("BOT_SPACING")) if OS.get_environment("BOT_SPACING") != "" else 66.0
	# --- email validation
	_check("email ok", LeadService.is_valid_email("a.b@c.com"))
	_check("email bad 1", not LeadService.is_valid_email("nope"))
	_check("email bad 2", not LeadService.is_valid_email("a@b"))
	_check("email bad 3", not LeadService.is_valid_email("a b@c.com"))
	# --- screens build
	for r in [{"won": true, "time_left": 12.3, "wall_id": "grime", "progress": 1.0}, {"won": false, "time_left": 0.0, "wall_id": "vines", "progress": 0.62}]:
		var rs := ResultScreen.create(r)
		get_tree().root.add_child(rs)
		await get_tree().process_frame
		_check("result screen builds (won=%s)" % r["won"], rs.get_child_count() > 0)
		rs.queue_free()
	var ts := TitleScreen.new()
	get_tree().root.add_child(ts)
	await get_tree().process_frame
	_check("title screen builds", ts.get_child_count() > 0)
	ts.queue_free()
	# --- gameplay bot on every wall
	for id in ["grime", "graffiti", "vines"]:
		await _bot(id, speed, spacing)
	# --- lose path: no spraying
	await _idle_lose()
	print("\nFAILS: ", fails)
	get_tree().quit(1 if fails > 0 else 0)

func _bot(id: String, speed: float, spacing: float) -> void:
	var cfg: WallConfig = GameState.get_wall(id)
	var g := GameScreen.create(cfg)
	g.debug_skip_countdown = true
	g.debug_force_spray = true
	get_tree().root.add_child(g)
	await get_tree().process_frame
	var st := {"done": false, "res": {}}
	g.finished.connect(func(r: Dictionary): st["res"] = r; st["done"] = true)
	var rect := GameConfig.WALL_RECT
	var x := 40.0
	var y := rect.position.y + 40.0
	var dir := 1.0
	var frames := 0
	var t50 := -1.0
	var t94 := -1.0
	var last_p := 0.0
	var monotonic := true
	while not st["done"] and frames < 60 * 80:
		await get_tree().process_frame
		frames += 1
		x += dir * speed / 60.0
		if x > rect.end.x - 40.0 or x < 40.0:
			dir = -dir
			x = clampf(x, 40.0, rect.end.x - 40.0)
			y += spacing
			if y > rect.end.y - 120.0:
				y = rect.position.y + 40.0
		g.aim = Vector2(x, y)
		var p := g.wall.progress
		if p < last_p - 0.0001:
			monotonic = false
		last_p = p
		var elapsed := GameConfig.GAME_TIME - g.time_left
		if t50 < 0.0 and p >= 0.5:
			t50 = elapsed
		if t94 < 0.0 and p >= GameConfig.WIN_THRESHOLD:
			t94 = elapsed
	print("BOT %-9s won=%s  t50=%.1fs  t94=%.1fs  final=%.0f%%" % [id, st["res"].get("won"), t50, t94, last_p * 100.0])
	_check("%s: progress monotonic" % id, monotonic)
	_check("%s: round finished" % id, st["done"])
	g.queue_free()
	await get_tree().process_frame

func _idle_lose() -> void:
	var g := GameScreen.create(GameState.get_wall("grime"))
	g.debug_skip_countdown = true
	get_tree().root.add_child(g)
	await get_tree().process_frame
	var st := {"done": false, "res": {}}
	g.finished.connect(func(r: Dictionary): st["res"] = r; st["done"] = true)
	var frames := 0
	while not st["done"] and frames < 60 * 70:
		await get_tree().process_frame
		frames += 1
	_check("idle round loses", st["done"] and st["res"].get("won") == false)
	_check("idle progress is zero", st["res"].get("progress", 1.0) < 0.001)
	g.queue_free()
