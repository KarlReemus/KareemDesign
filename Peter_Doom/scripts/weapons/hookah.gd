class_name Hookah
extends Node
## The weapon. Hold fire to light + charge, release to shoot smoke puffs.
## States: IDLE -> LIGHTING -> CHARGING -> RELEASING -> COOLDOWN (or COUGHING
## if you hold a full chamber for too long).

signal state_changed(new_state: int)
signal charge_changed(value: float)
signal fired

enum State { IDLE, LIGHTING, CHARGING, RELEASING, COOLDOWN, COUGHING }

const PUFF_SCENE := preload("res://scenes/projectiles/smoke_puff.tscn")

@export var light_time := 0.45        ## seconds to light the coal
@export var charge_time := 1.6        ## seconds from empty to full chamber
@export var overcharge_limit := 2.5   ## seconds at full before you cough
@export var release_time := 0.35
@export var cooldown_time := 0.3
@export var cough_time := 1.2
@export var min_charge := 0.15        ## below this, releasing just fizzles
@export var max_puffs := 5

var state: State = State.IDLE
var charge := 0.0
var _timer := 0.0
var _overcharge := 0.0

@onready var _camera: Camera3D = get_parent().get_node("Head/Camera3D")
@onready var _muzzle: Marker3D = get_parent().get_node("Head/Camera3D/Muzzle")


func _process(delta: float) -> void:
	match state:
		State.IDLE:
			if Input.is_action_just_pressed("fire") and GameManager.can_act():
				_set_state(State.LIGHTING)
				_timer = light_time
				AudioManager.play("lighter")

		State.LIGHTING:
			_timer -= delta
			if not Input.is_action_pressed("fire"):
				_set_state(State.IDLE)  # let go too early: fumbled the light
			elif _timer <= 0.0:
				_set_state(State.CHARGING)
				_overcharge = 0.0
				AudioManager.start_loop("coal_loop", -6.0)
				AudioManager.start_loop("bubble_loop", -4.0)

		State.CHARGING:
			if Input.is_action_pressed("fire"):
				charge = minf(charge + delta / charge_time, 1.0)
				charge_changed.emit(charge)
				AudioManager.set_loop_pitch("bubble_loop", 0.8 + charge * 0.6)
				if charge >= 1.0:
					_overcharge += delta
					if _overcharge >= overcharge_limit:
						_cough()
			else:
				_release()

		State.RELEASING:
			_timer -= delta
			if _timer <= 0.0:
				_set_state(State.COOLDOWN)
				_timer = cooldown_time

		State.COOLDOWN:
			_timer -= delta
			if _timer <= 0.0:
				_set_state(State.IDLE)

		State.COUGHING:
			_timer -= delta
			if _timer <= 0.0:
				_set_state(State.IDLE)


func _release() -> void:
	_stop_charge_sounds()
	if charge < min_charge:
		AudioManager.play("empty")
		_reset_charge()
		_set_state(State.COOLDOWN)
		_timer = 0.2
		return

	var count := 1 + int(charge * (max_puffs - 1))
	var size := 0.7 + charge * 0.8
	var spread := deg_to_rad(2.0 + charge * 8.0)
	var shot := GameManager.new_shot()
	for i in count:
		_spawn_puff(spread if i > 0 else 0.0, size, shot)

	AudioManager.play("exhale", 0.0, 0.08)
	_reset_charge()
	fired.emit()
	_set_state(State.RELEASING)
	_timer = release_time


func _spawn_puff(spread: float, size: float, shot: int) -> void:
	var puff := PUFF_SCENE.instantiate()
	get_tree().current_scene.add_child(puff)
	var cam_basis := _camera.global_transform.basis
	var dir := -cam_basis.z
	dir = dir.rotated(cam_basis.y, randf_range(-spread, spread))
	dir = dir.rotated(cam_basis.x, randf_range(-spread, spread)).normalized()
	puff.global_position = _muzzle.global_position
	puff.launch(dir, size, shot)


func _cough() -> void:
	_stop_charge_sounds()
	AudioManager.play("player_cough")
	_reset_charge()
	_set_state(State.COUGHING)
	_timer = cough_time


func _stop_charge_sounds() -> void:
	AudioManager.stop_loop("coal_loop")
	AudioManager.stop_loop("bubble_loop")


func _reset_charge() -> void:
	charge = 0.0
	_overcharge = 0.0
	charge_changed.emit(0.0)


func _set_state(s: State) -> void:
	state = s
	state_changed.emit(int(s))
