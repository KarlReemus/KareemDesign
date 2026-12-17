extends Area3D
## A puff of smoke. Flies forward, slows down, grows, fades. Subdues enemies.

const LIFETIME := 1.5
const START_SPEED := 12.0
const DRAG := 6.0
const MIN_SPEED := 2.0

var direction := Vector3.FORWARD
var speed := START_SPEED
var base_size := 1.0
var shot_id := 0          ## which trigger release this puff came from
var _age := 0.0

@onready var _sprite: Sprite3D = $Sprite3D


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func launch(dir: Vector3, size: float, shot := 0) -> void:
	shot_id = shot
	direction = dir
	base_size = size
	speed = START_SPEED * randf_range(0.85, 1.15)
	_sprite.scale = Vector3.ONE * base_size * 0.6


func _physics_process(delta: float) -> void:
	_age += delta
	speed = maxf(speed - DRAG * delta, MIN_SPEED)
	global_position += direction * speed * delta
	var t := _age / LIFETIME
	_sprite.scale = Vector3.ONE * base_size * (0.6 + t * 1.2)
	_sprite.modulate.a = clampf(1.0 - t * t, 0.0, 0.85)
	if _age >= LIFETIME:
		queue_free()


func _on_body_entered(body: Node3D) -> void:
	if body.is_in_group("enemy"):
		body.hit_by_smoke(shot_id)
		queue_free()
	elif body is StaticBody3D:
		queue_free()
