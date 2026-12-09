extends Node
## Session-wide state (autoload "GameState").

var walls: Array[WallConfig] = []
var last_wall_id := ""
var attempts := 0
var wins := 0
var lead_sent := false

func _ready() -> void:
	walls = WallDatabase.all()

func pick_wall() -> WallConfig:
	var pool: Array[WallConfig] = []
	for w in walls:
		if w.id != last_wall_id:
			pool.append(w)
	if pool.is_empty():
		pool = walls
	var chosen: WallConfig = pool[randi() % pool.size()]
	last_wall_id = chosen.id
	return chosen

func get_wall(id: String) -> WallConfig:
	for w in walls:
		if w.id == id:
			return w
	return walls[0]
