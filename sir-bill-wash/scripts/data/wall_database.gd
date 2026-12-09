class_name WallDatabase
extends RefCounted
## Add a new wall = drop 2-3 PNGs in assets/art/walls and add one line here.

static func all() -> Array[WallConfig]:
	var out: Array[WallConfig] = []
	out.append(_make("grime", "GRIMY BRICK", "Blast the soot off the brick!", "grime", false, 0.34, 0.0, 1.0))
	out.append(_make("graffiti", "GRAFFITI WALL", "Wash away the graffiti!", "graffiti", true, 0.22, 0.5, 1.0))
	out.append(_make("vines", "VINE-COVERED HOUSE", "Tear those vines off the siding!", "vines", true, 0.22, 0.58, 1.0))
	return out

static func _make(id: String, title: String, tip: String, folder: String, has_b: bool, ta: float, tb: float, rate: float) -> WallConfig:
	var c := WallConfig.new()
	c.id = id
	c.title = title
	c.tip = tip
	c.base_path = "res://assets/art/walls/%s_base.jpg" % folder
	c.dirt_a_path = "res://assets/art/walls/%s_dirt_a.png" % folder
	c.dirt_b_path = ("res://assets/art/walls/%s_dirt_b.png" % folder) if has_b else ""
	c.thr_a = ta
	c.thr_b = tb
	c.rate_mult = rate
	return c
