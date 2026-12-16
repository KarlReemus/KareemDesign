extends Node3D
## Builds the level from the ASCII map below, spawns the player and the guards,
## and keeps spawning new guards while you play.
##   .  floor      P  player start      E  starting guard
##   any key of WALL_TYPES is a wall with that design (see below)

const CELL := 4.0          # meters per map cell
const WALL_HEIGHT := 4.0

const START_SCREEN := preload("res://scenes/ui/start_screen.tscn")
const PLAYER_SCENE := preload("res://scenes/player/player.tscn")
const ENEMY_SCENE := preload("res://scenes/enemies/guard.tscn")
const FLOOR_TEX := preload("res://assets/textures/floor.png")
const CEIL_TEX := preload("res://assets/textures/ceiling.png")

## WALL DESIGNS: one character per design -> its texture. To add a design:
## put a tileable PNG in assets/textures/, add a line here, then use its character in MAP.
const WALL_TYPES := {
	"#": "res://assets/textures/wall.png",            # brick
	"1": "res://assets/textures/wall_concrete.png",
	"2": "res://assets/textures/wall_rasta.png",
	"3": "res://assets/textures/wall_wood.png",
	"4": "res://assets/textures/wall_tile.png",
	"5": "res://assets/textures/wall_leaf.png",
}

const MAP := [
	"################",
	"#P.....2.......#",
	"#......2...E...#",
	"#..55..2.......#",
	"#..55..........#",
	"#......33333.###",
	"#......4.......#",
	"###.1111.......#",
	"#......4...55..#",
	"#..E...........#",
	"#......4...55..#",
	"#......4....E..#",
	"#......4.......#",
	"################",
]

@export_group("Enemy spawning")
@export var spawn_interval := 6.0         ## seconds between spawns at the start
@export var min_spawn_interval := 2.5     ## it speeds up as your kills grow, down to this
@export var max_alive_start := 4          ## guards alive at once at the start
@export var max_alive_cap := 10           ## ... growing by 1 every 4 kills, up to this
@export var min_spawn_distance := 14.0    ## meters from the player
@export var max_corpses := 30             ## oldest bodies are removed beyond this (keeps phones fast)

var _open_cells: Array[Vector2i] = []
var _spawn_timer := 4.0

# Map cells (x, z) that get a ceiling light.
const LIGHT_CELLS := [Vector2i(4, 5), Vector2i(11, 2), Vector2i(11, 7), Vector2i(3, 10), Vector2i(12, 11)]


func _ready() -> void:
	_build_environment()
	_build_level()
	GameManager.kills_changed.connect(func(_k: int) -> void: _trim_corpses())
	# Browsers need a tap/click before audio and mouse capture work, so show a
	# "tap to play" screen the first time (not after a restart).
	if not GameManager.has_started:
		add_child(START_SCREEN.instantiate())
	else:
		AudioManager.play_music("gameplay")   # after a restart


func _build_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.1, 0.07, 0.1)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.85, 0.75, 0.8)
	env.ambient_light_energy = 0.75
	env.fog_enabled = true
	env.fog_light_color = Color(0.22, 0.17, 0.2)
	env.fog_density = 0.025
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)


func _material(tex: Texture2D, uv_scale := Vector3.ONE) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	m.uv1_scale = uv_scale
	m.roughness = 1.0
	return m


func _static_box(parent: Node3D, size: Vector3, mat: Material, pos: Vector3) -> StaticBody3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = mat
	var shape := BoxShape3D.new()
	shape.size = size
	var body := StaticBody3D.new()
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	var cs := CollisionShape3D.new()
	cs.shape = shape
	body.add_child(mi)
	body.add_child(cs)
	parent.add_child(body)
	body.position = pos
	return body


func _build_level() -> void:
	var rows: int = MAP.size()
	var cols: int = String(MAP[0]).length()
	var level := Node3D.new()
	level.name = "Level"
	add_child(level)

	# Pathfinding grid for the enemies.
	var grid := AStarGrid2D.new()
	grid.region = Rect2i(0, 0, cols, rows)
	grid.cell_size = Vector2.ONE
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_NEVER
	grid.update()

	var wall_shape := BoxShape3D.new()
	wall_shape.size = Vector3(CELL, WALL_HEIGHT, CELL)

	var player_pos := Vector3(CELL * 1.5, 0, CELL * 1.5)
	var enemy_positions: Array[Vector3] = []
	var wall_cells := {}       # wall character -> Array[Vector2i]
	_open_cells.clear()

	for z in rows:
		var row: String = MAP[z]
		for x in cols:
			var ch: String = row[x]
			var center := Vector3((x + 0.5) * CELL, 0.0, (z + 0.5) * CELL)
			if WALL_TYPES.has(ch):
				grid.set_point_solid(Vector2i(x, z), true)
				if _touches_open_cell(x, z, cols, rows):   # skip walls buried inside walls
					if not wall_cells.has(ch):
						wall_cells[ch] = []
					wall_cells[ch].append(Vector2i(x, z))
				continue
			_open_cells.append(Vector2i(x, z))
			if ch == "P":
				player_pos = center
			elif ch == "E":
				enemy_positions.append(center)

	# Walls: ONE body for collision, and ONE multimesh per wall design (one draw call each).
	var walls := StaticBody3D.new()
	walls.name = "Walls"
	level.add_child(walls)
	for ch in wall_cells.keys():
		var cells: Array = wall_cells[ch]
		var mesh := BoxMesh.new()
		mesh.size = wall_shape.size
		mesh.material = _material(load(WALL_TYPES[ch]))
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh
		mm.instance_count = cells.size()
		for i in cells.size():
			var c: Vector2i = cells[i]
			var pos := Vector3((c.x + 0.5) * CELL, WALL_HEIGHT * 0.5, (c.y + 0.5) * CELL)
			mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, pos))
			var cs := CollisionShape3D.new()
			cs.shape = wall_shape
			walls.add_child(cs)
			cs.position = pos
		var mmi := MultiMeshInstance3D.new()
		mmi.name = "Walls_" + ch
		mmi.multimesh = mm
		level.add_child(mmi)

	GameManager.grid = grid
	GameManager.cell_size = CELL

	# Floor and ceiling (tiled once per map cell).
	var span := Vector3(cols * CELL, 0.4, rows * CELL)
	var mid := Vector3(span.x * 0.5, 0.0, span.z * 0.5)
	_static_box(level, span, _material(FLOOR_TEX, Vector3(cols, rows, 1)), mid + Vector3(0, -0.2, 0))
	_static_box(level, span, _material(CEIL_TEX, Vector3(cols, rows, 1)), mid + Vector3(0, WALL_HEIGHT + 0.2, 0))

	for c in LIGHT_CELLS:
		var light := OmniLight3D.new()
		light.light_color = Color(1.0, 0.75, 0.55)
		light.light_energy = 2.0
		light.omni_range = 14.0
		level.add_child(light)
		light.position = Vector3((c.x + 0.5) * CELL, 3.0, (c.y + 0.5) * CELL)

	var player := PLAYER_SCENE.instantiate()
	player.position = player_pos + Vector3(0, 0.1, 0)
	add_child(player)

	for p in enemy_positions:
		var enemy := ENEMY_SCENE.instantiate()
		enemy.position = p + Vector3(0, 0.1, 0)
		add_child(enemy)


func _touches_open_cell(x: int, z: int, cols: int, rows: int) -> bool:
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			var nx := x + dx
			var nz := z + dz
			if nx < 0 or nz < 0 or nx >= cols or nz >= rows:
				continue
			if not WALL_TYPES.has(String(MAP[nz])[nx]):
				return true
	return false


# ------------------------------------------------------------------ periodic enemy spawning

func _process(delta: float) -> void:
	_spawn_timer -= delta
	if _spawn_timer > 0.0:
		return
	_spawn_timer = maxf(spawn_interval - GameManager.kills * 0.15, min_spawn_interval)
	var cap := mini(max_alive_start + GameManager.kills / 4, max_alive_cap)
	if get_tree().get_nodes_in_group("enemy").size() < cap:
		_spawn_enemy()


func _spawn_enemy() -> void:
	var player := get_tree().get_first_node_in_group("player") as Node3D
	if player == null or _open_cells.is_empty():
		return
	var space := get_world_3d().direct_space_state
	var best := Vector3.ZERO
	var best_d := -1.0
	var hidden_found := false
	for i in 30:
		var c: Vector2i = _open_cells[randi() % _open_cells.size()]
		var pos := Vector3((c.x + 0.5) * CELL, 0.1, (c.y + 0.5) * CELL)
		var d := Vector2(pos.x - player.global_position.x, pos.z - player.global_position.z).length()
		if d < min_spawn_distance:
			continue
		# best: far away AND out of the player's sight
		var q := PhysicsRayQueryParameters3D.create(pos + Vector3(0, 1.4, 0), player.global_position + Vector3(0, 1.4, 0), 1)
		if not space.intersect_ray(q).is_empty():
			best = pos
			hidden_found = true
			break
		if d > best_d:
			best_d = d
			best = pos
	if not hidden_found and best_d < 0.0:
		return   # no valid spot this time
	var enemy := ENEMY_SCENE.instantiate()
	enemy.position = best
	add_child(enemy)
	enemy.alert()


func _trim_corpses() -> void:
	var corpses := get_tree().get_nodes_in_group("corpse")
	var extra := corpses.size() - max_corpses
	for i in range(maxi(extra, 0)):
		corpses[i].queue_free()
