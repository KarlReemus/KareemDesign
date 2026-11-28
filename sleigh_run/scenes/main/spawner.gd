extends Node2D

@export var obstacles: Array[PackedScene]
@export var pickups: Array[PackedScene]
@export var laser_pickup: PackedScene
@export var laser_gap := 15.0            # seconds before another laser power-up may appear
var cooldown := 1.5
var since_laser := 0.0

func _ready() -> void:
	Game.state_changed.connect(_on_state)

func _on_state(_s) -> void:
	cooldown = 1.5
	since_laser = 0.0

func _process(delta: float) -> void:
	if not Game.running:
		return
	since_laser += delta
	cooldown -= delta
	if cooldown <= 0.0:
		_spawn()
		cooldown = randf_range(0.9, 1.6) * (Game.START_SPEED / Game.speed)

func _spawn() -> void:
	var n: Node2D
	if laser_pickup and Game.laser_time <= 0.0 and since_laser > laser_gap and randf() < 0.25:
		n = laser_pickup.instantiate()      # sporadic: at most one every ~15 s, never while a laser is active
		since_laser = 0.0
	else:
		var pool := pickups if randf() < 0.3 else obstacles
		n = pool.pick_random().instantiate()
	n.position = Vector2(get_viewport_rect().size.x + 200.0, randf_range(110.0, 440.0))
	add_child(n)
