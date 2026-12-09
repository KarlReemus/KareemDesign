class_name Wall
extends Control
## The wall: clean texture + two dirt layers + a CPU-side spray mask.
## The same mask drives the shader AND the progress counter, so there is no GPU read-back.

signal progress_changed(value: float)

var cfg: WallConfig
var progress := 0.0

var _rect: TextureRect
var _mat: ShaderMaterial
var _acc := PackedFloat32Array()
var _req := PackedFloat32Array()
var _bytes := PackedByteArray()
var _img: Image
var _tex: ImageTexture
var _total_req := 0.0
var _done := 0.0
var _dirty := false

func setup(c: WallConfig) -> void:
	cfg = c
	size = GameConfig.WALL_SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var n := GameConfig.MASK_W * GameConfig.MASK_H
	_acc.resize(n)
	_acc.fill(0.0)
	_bytes.resize(n)
	_bytes.fill(0)
	_img = Image.create_from_data(GameConfig.MASK_W, GameConfig.MASK_H, false, Image.FORMAT_R8, _bytes)
	_tex = ImageTexture.create_from_image(_img)

	_rect = TextureRect.new()
	_rect.texture = c.base()
	_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_rect.stretch_mode = TextureRect.STRETCH_SCALE
	_rect.size = GameConfig.WALL_SIZE
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_rect)

	_mat = ShaderMaterial.new()
	_mat.shader = load("res://shaders/dirt_reveal.gdshader")
	_mat.set_shader_parameter("mask_tex", _tex)
	_mat.set_shader_parameter("dirt_a", c.dirt_a())
	_mat.set_shader_parameter("thr_a", c.thr_a)
	var db := c.dirt_b()
	if db != null:
		_mat.set_shader_parameter("dirt_b", db)
		_mat.set_shader_parameter("thr_b", c.thr_b)
		_mat.set_shader_parameter("has_b", 1.0)
	else:
		_mat.set_shader_parameter("dirt_b", c.dirt_a())
		_mat.set_shader_parameter("has_b", 0.0)
	_mat.set_shader_parameter("finish", 0.0)
	_rect.material = _mat
	_build_requirements()

func _build_requirements() -> void:
	var n := GameConfig.MASK_W * GameConfig.MASK_H
	_req.resize(n)
	_req.fill(0.0)
	var layers: Array = [[cfg.dirt_a(), cfg.thr_a], [cfg.dirt_b(), cfg.thr_b]]
	for layer in layers:
		var tex: Texture2D = layer[0]
		if tex == null:
			continue
		var thr: float = layer[1]
		var im: Image = tex.get_image()
		if im.is_compressed():
			im.decompress()
		im.convert(Image.FORMAT_RGBA8)
		im.resize(GameConfig.MASK_W, GameConfig.MASK_H, Image.INTERPOLATE_BILINEAR)
		var d: PackedByteArray = im.get_data()
		for i in n:
			if d[i * 4 + 3] > 60 and _req[i] < thr:
				_req[i] = thr
	_total_req = 0.0
	for i in n:
		_total_req += _req[i]
	_done = 0.0
	progress = 0.0

## Spray at a position in this wall's local pixels.
func stamp(wpos: Vector2, amount: float) -> void:
	var cx := wpos.x / GameConfig.MASK_SCALE
	var cy := wpos.y / GameConfig.MASK_SCALE
	var r := GameConfig.BRUSH_RADIUS
	var r2 := r * r
	var inv := 1.0 / r2
	var x0 := maxi(int(floor(cx - r)), 0)
	var x1 := mini(int(ceil(cx + r)), GameConfig.MASK_W - 1)
	var y0 := maxi(int(floor(cy - r)), 0)
	var y1 := mini(int(ceil(cy + r)), GameConfig.MASK_H - 1)
	for y in range(y0, y1 + 1):
		var dy := y + 0.5 - cy
		var dy2 := dy * dy
		var row := y * GameConfig.MASK_W
		for x in range(x0, x1 + 1):
			var dx := x + 0.5 - cx
			var d2 := dx * dx + dy2
			if d2 > r2:
				continue
			var i := row + x
			var old := _acc[i]
			if old >= 1.0:
				continue
			var nv := minf(old + amount * (0.4 + 0.6 * (1.0 - d2 * inv)), 1.0)
			_acc[i] = nv
			var rq := _req[i]
			if rq > 0.0:
				_done += minf(nv, rq) - minf(old, rq)
			_bytes[i] = int(nv * 255.0)
	_dirty = true

func _process(_delta: float) -> void:
	if not _dirty:
		return
	_dirty = false
	_img.set_data(GameConfig.MASK_W, GameConfig.MASK_H, false, Image.FORMAT_R8, _bytes)
	_tex.update(_img)
	var p := 1.0 if _total_req <= 0.0 else clampf(_done / _total_req, 0.0, 1.0)
	if p != progress:
		progress = p
		progress_changed.emit(p)

## Fade out whatever dirt is left (used on win).
func finish_reveal(duration: float = 0.9) -> void:
	var t := create_tween()
	t.tween_method(func(v: float): _mat.set_shader_parameter("finish", v), 0.0, 1.0, duration)
