extends CharacterBody3D
## Guard enemy. Wakes up when it sees you, chases (A* on the level grid) and hits
## you in melee. Smoke kills it: it dies ONCE and stays where it fell (the
## seated "subdued" sprite), and each death adds 1 to the score.

enum State { IDLE, CHASE, ATTACK, DEAD }

@export_group("Sprites")
@export var tex_idle: Texture2D
@export var tex_walk_a: Texture2D
@export var tex_walk_b: Texture2D
@export var tex_attack: Texture2D
@export var tex_subdued: Texture2D   ## shown when dead
@export var sprite_height := 1.9     ## in meters; the sprite is scaled to this

@export_group("Behavior")
@export var move_speed := 2.8
@export var sight_range := 18.0
@export var attack_range := 1.7
@export var attack_damage := 8
@export var attack_cooldown := 1.0

@export_group("Smoke")
@export var hits_to_kill := 1        ## smoke puffs needed to kill one

const GRAVITY := 22.0

var state: State = State.IDLE
var _player: Node3D
var _hits := 0
var _last_shot := 0
var _attack_timer := 0.0
var _walk_time := 0.0
var _flash := 0.0
var _path: Array[Vector2i] = []
var _path_timer := 0.0

@onready var _sprite: Sprite3D = $Sprite
@onready var _cloud: Sprite3D = $CoughCloud


func _ready() -> void:
	add_to_group("enemy")
	_sprite.pixel_size = sprite_height / float(tex_idle.get_height())
	_sprite.position.y = sprite_height * 0.5
	_sprite.texture = tex_idle


func is_dead() -> bool:
	return state == State.DEAD


## Start hunting the player right away (used for enemies spawned during play).
func alert() -> void:
	if state == State.IDLE:
		state = State.CHASE


## Called by smoke puffs.
func hit_by_smoke(shot_id := 0) -> void:
	if state == State.DEAD:
		return
	_last_shot = shot_id
	_hits += 1
	_flash = 0.18
	alert()
	AudioManager.play_3d("enemy_cough", global_position)
	if _hits >= hits_to_kill:
		_die()


func _die() -> void:
	state = State.DEAD
	remove_from_group("enemy")
	add_to_group("corpse")
	collision_layer = 0            # smoke and the player pass through the body
	velocity = Vector3.ZERO
	_sprite.texture = tex_subdued
	_sprite.modulate = Color(0.75, 1.0, 0.8)
	_cloud.visible = true
	_cloud.position.y = sprite_height * 0.8 + 0.1
	_cloud.modulate.a = 0.85
	var tw := create_tween()
	tw.tween_property(_cloud, "modulate:a", 0.0, 3.0)
	tw.tween_callback(func() -> void: _cloud.visible = false)
	AudioManager.play("kill")
	set_physics_process(false)     # nothing more to simulate: it stays where it is
	GameManager.add_kill(_last_shot)


func _physics_process(delta: float) -> void:
	if _player == null:
		_player = get_tree().get_first_node_in_group("player")
		if _player == null:
			return

	_attack_timer = maxf(_attack_timer - delta, 0.0)
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	else:
		velocity.y = 0.0

	var to_player := _player.global_position - global_position
	to_player.y = 0.0
	var dist := to_player.length()
	var move_dir := Vector3.ZERO

	match state:
		State.IDLE:
			if dist < sight_range and (dist < 5.0 or _can_see_player()):
				state = State.CHASE
				AudioManager.play_3d("enemy_alert", global_position)
		State.CHASE:
			if dist <= attack_range:
				state = State.ATTACK
			else:
				move_dir = _chase_direction(delta, to_player, dist)
				_walk_time += delta
		State.ATTACK:
			if dist > attack_range * 1.3:
				state = State.CHASE
			elif _attack_timer <= 0.0:
				_attack_timer = attack_cooldown
				AudioManager.play_3d("enemy_attack", global_position)
				GameManager.damage_player(attack_damage)

	velocity.x = move_dir.x * move_speed
	velocity.z = move_dir.z * move_speed
	move_and_slide()
	_update_visuals(delta)


func _chase_direction(delta: float, to_player: Vector3, dist: float) -> Vector3:
	# Clear line of sight and close: walk straight at the player.
	if dist < 10.0 and _can_see_player():
		return to_player.normalized()

	# Otherwise follow an A* path over the level grid.
	_path_timer -= delta
	if _path_timer <= 0.0:
		_path_timer = 0.35
		_path = GameManager.find_path(
			GameManager.world_to_cell(global_position),
			GameManager.world_to_cell(_player.global_position))
	if _path.size() > 1:
		var target := GameManager.cell_to_world(_path[1])
		var d := target - global_position
		d.y = 0.0
		if d.length() > 0.05:
			return d.normalized()
	return to_player.normalized()


func _can_see_player() -> bool:
	var space := get_world_3d().direct_space_state
	var from := global_position + Vector3(0, 1.4, 0)
	var to := _player.global_position + Vector3(0, 1.4, 0)
	var query := PhysicsRayQueryParameters3D.create(from, to, 1)  # layer 1 = walls
	return space.intersect_ray(query).is_empty()


func _update_visuals(delta: float) -> void:
	match state:
		State.IDLE:
			_sprite.texture = tex_idle
		State.CHASE:
			_sprite.texture = tex_walk_a if int(_walk_time * 6.0) % 2 == 0 else tex_walk_b
		State.ATTACK:
			_sprite.texture = tex_attack
	_flash = maxf(_flash - delta, 0.0)
	_sprite.modulate = Color.WHITE.lerp(Color(1.0, 0.45, 0.45), _flash / 0.18)
