extends Node
## Plays sound effects and music by NAME.
##  SFX   : drop <name>.wav / .ogg / .mp3 into res://assets/audio/sfx/
##  MUSIC : drop <track>.ogg / .mp3 / .wav into res://assets/audio/music/
##          tracks used by the game: "gameplay" (loops during play) and "gameover" (optional)
## Placeholder sounds ship with the project; just overwrite them.

const SFX_DIR := "res://assets/audio/sfx/"
const MUSIC_DIR := "res://assets/audio/music/"
const EXTENSIONS := ["wav", "ogg", "mp3"]
const MUSIC_EXTENSIONS := ["ogg", "mp3", "wav"]   # music prefers compressed files
const POOL_SIZE := 12
const MUSIC_BUS := "Music"

var music_volume_db := -8.0     ## change this (or call set_music_volume) to make music quieter / louder
var master_volume_db := -3.0    ## overall headroom so music + effects together don't clip
var music_muted := false

var _cache := {}
var _pool: Array[AudioStreamPlayer] = []
var _loops := {}
var _music_player: AudioStreamPlayer
var _music_name := ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	AudioServer.set_bus_volume_db(0, master_volume_db)
	if AudioServer.get_bus_index(MUSIC_BUS) == -1:      # a separate bus so music and SFX can be mixed apart
		AudioServer.add_bus()
		var idx := AudioServer.bus_count - 1
		AudioServer.set_bus_name(idx, MUSIC_BUS)
		AudioServer.set_bus_send(idx, "Master")
	for i in POOL_SIZE:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_pool.append(p)


## One-shot, non-positional (player sounds, UI).
func play(sfx_name: String, volume_db := 0.0, pitch_variation := 0.05) -> void:
	var stream := _load(sfx_name)
	if stream == null:
		return
	var p := _free_player()
	p.stream = stream
	p.volume_db = volume_db
	p.pitch_scale = 1.0 + randf_range(-pitch_variation, pitch_variation)
	p.play()


## One-shot at a point in the world (enemy sounds).
func play_3d(sfx_name: String, pos: Vector3, volume_db := 0.0) -> void:
	var stream := _load(sfx_name)
	if stream == null:
		return
	var p := AudioStreamPlayer3D.new()
	p.stream = stream
	p.volume_db = volume_db
	p.unit_size = 8.0
	get_tree().current_scene.add_child(p)
	p.global_position = pos
	p.finished.connect(p.queue_free)
	p.play()


func start_loop(sfx_name: String, volume_db := 0.0) -> void:
	if _loops.has(sfx_name):
		return
	var stream := _load(sfx_name)
	if stream == null:
		return
	var p := AudioStreamPlayer.new()
	p.stream = _make_loop(stream)
	p.volume_db = volume_db
	add_child(p)
	p.play()
	_loops[sfx_name] = p
	# Safety net: if a looped sound ever finishes (some web playback modes ignore the loop flag
	# of the file), just start it again.
	p.finished.connect(func() -> void:
		if is_instance_valid(p) and _loops.get(sfx_name) == p:
			p.play())


func set_loop_pitch(sfx_name: String, pitch: float) -> void:
	if _loops.has(sfx_name):
		_loops[sfx_name].pitch_scale = pitch


func stop_loop(sfx_name: String) -> void:
	if _loops.has(sfx_name):
		_loops[sfx_name].queue_free()
		_loops.erase(sfx_name)


func stop_all_loops() -> void:
	for key in _loops.keys():
		stop_loop(key)


# ------------------------------------------------------------------ music

## Start a looping music track (cross-fades from the current one). If the track file does not
## exist, the current music keeps playing. Returns true if the track is now playing.
func play_music(track: String, fade := 1.0) -> bool:
	if track == _music_name and _music_player != null and _music_player.playing:
		return true
	var stream := _load_from(MUSIC_DIR, MUSIC_EXTENSIONS, track)
	if stream == null:
		return false
	var old := _music_player
	var p := AudioStreamPlayer.new()
	p.bus = MUSIC_BUS
	p.stream = _make_loop(stream)
	p.volume_db = -60.0
	add_child(p)
	p.play()
	_music_player = p
	_music_name = track
	p.finished.connect(func() -> void:       # same safety net for music
		if is_instance_valid(p) and p == _music_player:
			p.play())
	var tw := create_tween().set_parallel(true)
	tw.tween_property(p, "volume_db", music_volume_db, fade)
	if old != null:
		tw.tween_property(old, "volume_db", -60.0, fade)
		tw.chain().tween_callback(old.queue_free)
	_apply_mute()
	return true


func stop_music(fade := 1.0) -> void:
	if _music_player == null:
		return
	var old := _music_player
	_music_player = null
	_music_name = ""
	var tw := create_tween()
	tw.tween_property(old, "volume_db", -60.0, fade)
	tw.tween_callback(old.queue_free)


func set_music_volume(linear: float) -> void:
	music_volume_db = linear_to_db(clampf(linear, 0.0001, 1.0))
	if _music_player != null:
		_music_player.volume_db = music_volume_db


func toggle_music_mute() -> void:
	music_muted = not music_muted
	_apply_mute()


func _apply_mute() -> void:
	AudioServer.set_bus_mute(AudioServer.get_bus_index(MUSIC_BUS), music_muted)


# ------------------------------------------------------------------ internals

func _load(sfx_name: String) -> AudioStream:
	return _load_from(SFX_DIR, EXTENSIONS, sfx_name)


func _load_from(dir: String, exts: Array, sound_name: String) -> AudioStream:
	var key := dir + sound_name
	if _cache.has(key):
		return _cache[key]
	for ext in exts:
		var path := "%s%s.%s" % [dir, sound_name, ext]
		if ResourceLoader.exists(path):
			var s: AudioStream = load(path)
			_cache[key] = s
			return s
	if dir == SFX_DIR:   # missing music tracks are optional (e.g. "gameover"), so stay quiet about those
		push_warning("AudioManager: no file named '%s' in %s" % [sound_name, dir])
	_cache[key] = null
	return null


func _free_player() -> AudioStreamPlayer:
	for p in _pool:
		if not p.playing:
			return p
	return _pool[0]  # all busy: steal the first


func _make_loop(stream: AudioStream) -> AudioStream:
	if stream is AudioStreamWAV:
		var s := stream as AudioStreamWAV
		var bytes := 2 if s.format == AudioStreamWAV.FORMAT_16_BITS else 1
		if s.stereo:
			bytes *= 2
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_begin = 0
		s.loop_end = floori(float(s.data.size()) / bytes)
	elif stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = true
	elif stream is AudioStreamMP3:
		(stream as AudioStreamMP3).loop = true
	return stream
