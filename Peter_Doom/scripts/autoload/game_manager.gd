extends Node
## Global game state: input setup, player health, kills (the score), game over,
## touch-mode switching, and the level grid enemies use for pathfinding.

signal player_health_changed(hp: int, max_hp: int)
signal kills_changed(kills: int)
signal kill_scored(total_kills: int, kills_in_shot: int)   ## every kill; the 2nd arg is how many that one shot has killed
signal game_over(kills: int, best: int, new_best: bool)
signal touch_mode_changed(active: bool)   ## on-screen controls shown / hidden

const SAVE_PATH := "user://hookah_hunter.cfg"

var max_hp := 100
var player_hp := 100
var finished := false
var kills := 0
var best_score := 0
var touch_active := false    ## true once a touchscreen was used (or F2 preview)
var touch_preview := false   ## touch UI shown on desktop, mouse acts as a finger
var has_started := false     ## true after the "tap to play" screen was dismissed
var touch_panel_px := 0.0    ## height of the metal control panel (set by the touch controls); 0 = no panel
var _finished_at := 0
var _shot_counter := 0
var _shot_kills := {}        ## shot id -> kills so far

## Set by main.gd when the level is built.
var grid: AStarGrid2D
var cell_size := 4.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS  # keep working while paused
	_setup_input()
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) == OK:
		best_score = int(cfg.get_value("score", "best", 0))


func _process(_delta: float) -> void:
	if Input.is_action_just_pressed("restart"):
		restart()


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and not touch_active:
		set_touch_mode(true, false)
	elif event is InputEventKey and event.pressed and not event.echo \
			and (event as InputEventKey).physical_keycode == KEY_M:
		AudioManager.toggle_music_mute()
	elif event is InputEventKey and event.pressed and not event.echo \
			and (event as InputEventKey).physical_keycode == KEY_F2:
		# desktop preview of the touch controls (mouse acts as a finger)
		if touch_active and touch_preview:
			set_touch_mode(false)
		elif not touch_active:
			set_touch_mode(true, true)
	# On the game-over screen a tap or click restarts (after a short delay).
	if finished and Time.get_ticks_msec() - _finished_at > 700:
		if (event is InputEventScreenTouch and event.pressed) \
				or (event is InputEventMouseButton and event.pressed):
			restart()


func set_touch_mode(active: bool, preview := false) -> void:
	if touch_active == active and touch_preview == preview:
		return
	touch_active = active
	touch_preview = active and preview
	if preview:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif not active and has_started and not finished:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	touch_mode_changed.emit(active)


## Can the player act right now? (Desktop needs the mouse captured; touch and web don't.)
func can_act() -> bool:
	return touch_active or OS.has_feature("web") or Input.mouse_mode == Input.MOUSE_MODE_CAPTURED


# ------------------------------------------------------------------ game flow

func damage_player(amount: int) -> void:
	if finished:
		return
	player_hp = maxi(player_hp - amount, 0)
	AudioManager.play("player_hurt")
	player_health_changed.emit(player_hp, max_hp)
	if player_hp <= 0:
		finish()


## Every trigger release is one "shot" (several puffs). Puffs carry the shot id so
## kills from the same shot can be grouped (Double Stoned / Triple Kill).
func new_shot() -> int:
	_shot_counter += 1
	return _shot_counter


func add_kill(shot_id := 0) -> void:
	if finished:
		return
	kills += 1
	var in_shot := 1
	if shot_id > 0:
		in_shot = int(_shot_kills.get(shot_id, 0)) + 1
		_shot_kills[shot_id] = in_shot
		if _shot_kills.size() > 24:                      # forget old shots
			for k in _shot_kills.keys():
				if int(k) < shot_id - 12:
					_shot_kills.erase(k)
	kills_changed.emit(kills)
	kill_scored.emit(kills, in_shot)


func finish() -> void:
	if finished:
		return
	finished = true
	_finished_at = Time.get_ticks_msec()
	var new_best := kills > best_score
	if new_best:
		best_score = kills
		var cfg := ConfigFile.new()
		cfg.set_value("score", "best", best_score)
		cfg.save(SAVE_PATH)
	AudioManager.stop_all_loops()
	AudioManager.play("lose")
	AudioManager.play_music("gameover")   # optional track; if the file is missing the music just keeps going
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	game_over.emit(kills, best_score, new_best)
	get_tree().paused = true


func restart() -> void:
	player_hp = max_hp
	kills = 0
	_shot_kills.clear()
	finished = false
	get_tree().paused = false
	AudioManager.stop_all_loops()
	if not touch_active:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	get_tree().reload_current_scene()


# ------------------------------------------------------------------ pathfinding

func world_to_cell(p: Vector3) -> Vector2i:
	return Vector2i(floori(p.x / cell_size), floori(p.z / cell_size))


func cell_to_world(c: Vector2i) -> Vector3:
	return Vector3((c.x + 0.5) * cell_size, 0.0, (c.y + 0.5) * cell_size)


func find_path(from: Vector2i, to: Vector2i) -> Array[Vector2i]:
	var empty: Array[Vector2i] = []
	if grid == null or not grid.is_in_boundsv(from) or not grid.is_in_boundsv(to):
		return empty
	if grid.is_point_solid(from) or grid.is_point_solid(to):
		return empty
	return grid.get_id_path(from, to)


# ------------------------------------------------------------------ input map

func _setup_input() -> void:
	_key("move_forward", KEY_W)
	_key("move_forward", KEY_UP)
	_key("move_back", KEY_S)
	_key("move_back", KEY_DOWN)
	_key("move_left", KEY_A)
	_key("move_left", KEY_LEFT)
	_key("move_right", KEY_D)
	_key("move_right", KEY_RIGHT)
	_key("jump", KEY_SPACE)
	_key("restart", KEY_R)
	_mouse("fire", MOUSE_BUTTON_LEFT)
	_key("fire", KEY_CTRL)


func _ensure(action: String) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)


func _key(action: String, keycode: Key) -> void:
	_ensure(action)
	var ev := InputEventKey.new()
	ev.physical_keycode = keycode
	InputMap.action_add_event(action, ev)


func _mouse(action: String, button: MouseButton) -> void:
	_ensure(action)
	var ev := InputEventMouseButton.new()
	ev.button_index = button
	InputMap.action_add_event(action, ev)
