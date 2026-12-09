extends Node
## Audio manager (autoload "Sfx"). All sounds are placeholders: replace the files in assets/audio.

const SFX := {
	"click": "res://assets/audio/sfx/click.wav",
	"tick": "res://assets/audio/sfx/tick.wav",
	"beep": "res://assets/audio/sfx/beep.wav",
	"go": "res://assets/audio/sfx/go.wav",
	"win": "res://assets/audio/sfx/win.wav",
	"lose": "res://assets/audio/sfx/lose.wav",
}

var muted := false
var _players: Dictionary = {}
var _spray: AudioStreamPlayer
var _music: AudioStreamPlayer
var _spray_tween: Tween

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for k in SFX:
		var p := AudioStreamPlayer.new()
		p.stream = load(SFX[k])
		p.volume_db = -4.0
		add_child(p)
		_players[k] = p
	_spray = AudioStreamPlayer.new()
	_spray.stream = _looped("res://assets/audio/sfx/spray_loop.wav")
	_spray.volume_db = -60.0
	add_child(_spray)
	_music = AudioStreamPlayer.new()
	_music.stream = _looped("res://assets/audio/music/music_loop.wav")
	_music.volume_db = -14.0
	add_child(_music)

func _looped(path: String) -> AudioStream:
	var s := load(path) as AudioStreamWAV
	if s == null:
		return load(path)
	s = s.duplicate() as AudioStreamWAV
	var bytes := 2 if s.format == AudioStreamWAV.FORMAT_16_BITS else 1
	if s.stereo:
		bytes *= 2
	s.loop_mode = AudioStreamWAV.LOOP_FORWARD
	s.loop_begin = 0
	s.loop_end = s.data.size() / bytes
	return s

func play(name: String) -> void:
	if _players.has(name):
		(_players[name] as AudioStreamPlayer).play()

func start_spray() -> void:
	if _spray.playing and _spray.volume_db > -20.0:
		return
	if not _spray.playing:
		_spray.play()
	_fade(_spray, -6.0, 0.08)

func stop_spray() -> void:
	if not _spray.playing:
		return
	_fade(_spray, -60.0, 0.15, true)

func _fade(p: AudioStreamPlayer, to_db: float, t: float, stop_after := false) -> void:
	if _spray_tween and _spray_tween.is_valid():
		_spray_tween.kill()
	_spray_tween = create_tween()
	_spray_tween.tween_property(p, "volume_db", to_db, t)
	if stop_after:
		_spray_tween.tween_callback(p.stop)

func start_music() -> void:
	if not _music.playing:
		_music.play()

func set_muted(m: bool) -> void:
	muted = m
	AudioServer.set_bus_mute(0, m)
