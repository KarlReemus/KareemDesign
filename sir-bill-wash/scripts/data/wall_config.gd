class_name WallConfig
extends Resource
## One playable wall. Textures load lazily so only the active wall sits in memory.

@export var id := ""
@export var title := ""
@export var tip := ""
@export var base_path := ""
@export var dirt_a_path := ""
@export var dirt_b_path := ""
@export var thr_a := 0.3     # spray needed to remove layer A (0..1)
@export var thr_b := 0.6     # spray needed to remove layer B (0..1)
@export var rate_mult := 1.0

func base() -> Texture2D: return load(base_path) as Texture2D
func dirt_a() -> Texture2D: return load(dirt_a_path) as Texture2D if dirt_a_path != "" else null
func dirt_b() -> Texture2D: return load(dirt_b_path) as Texture2D if dirt_b_path != "" else null
