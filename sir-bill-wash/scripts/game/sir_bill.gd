class_name SirBill
extends Node2D
## Sir Bill rig built from the two sprite layers (body + arm/wand). Scale this node (~0.46).
## Arm art points LEFT at rotation 0; positive rotation = clockwise (left -> up).

signal spray_changed(is_spraying: bool)

const BODY_PATH := "res://assets/art/sir_bill/sir_bill_body.png"
const ARM_PATH := "res://assets/art/sir_bill/sir_bill_arm_wand.png"
const SHOULDER := Vector2(304, 704)      # pivot on the body texture (pixel art: 8x scale)
const ARM_OFFSET := Vector2(-1216, -304) # puts the arm texture's own pivot on the shoulder
const NOZZLE := Vector2(192, 304)        # spray origin on the arm texture
const HOSE_ANCHOR := Vector2(804, 468)   # where the hose leaves the gun

@export var min_rot_deg := -45.0   # down-left limit
@export var max_rot_deg := 105.0   # straight-up(ish) limit
@export var aim_smoothing := 18.0

var body: Sprite2D
var hose: Line2D
var arm_pivot: Node2D
var foreshorten: Node2D
var arm: Sprite2D
var nozzle_tip: Marker2D
var hose_anchor: Marker2D
var spraying := false
var _target_rot := 0.0

func _ready() -> void:
	body = Sprite2D.new()
	body.texture = load(BODY_PATH)
	body.centered = false
	body.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(body)

	hose = Line2D.new()
	hose.width = 16.0
	hose.default_color = Color("#091F32")
	hose.begin_cap_mode = Line2D.LINE_CAP_ROUND
	hose.end_cap_mode = Line2D.LINE_CAP_ROUND
	hose.joint_mode = Line2D.LINE_JOINT_ROUND
	add_child(hose)

	arm_pivot = Node2D.new()
	arm_pivot.position = SHOULDER
	add_child(arm_pivot)
	foreshorten = Node2D.new()
	arm_pivot.add_child(foreshorten)
	arm = Sprite2D.new()
	arm.texture = load(ARM_PATH)
	arm.centered = false
	arm.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	arm.position = ARM_OFFSET
	foreshorten.add_child(arm)
	nozzle_tip = Marker2D.new()
	nozzle_tip.position = NOZZLE
	arm.add_child(nozzle_tip)
	hose_anchor = Marker2D.new()
	hose_anchor.position = HOSE_ANCHOR
	arm.add_child(hose_anchor)
	_update_hose()

## world_pos is a global/screen position.
func aim_at(world_pos: Vector2) -> void:
	var dir := world_pos - arm_pivot.global_position
	var rot := wrapf(dir.angle() - PI, -PI, PI)
	_target_rot = clampf(rot, deg_to_rad(min_rot_deg), deg_to_rad(max_rot_deg))

func set_spraying(on: bool) -> void:
	if on == spraying:
		return
	spraying = on
	spray_changed.emit(on)

func get_nozzle_position() -> Vector2:
	return nozzle_tip.global_position

func _process(delta: float) -> void:
	arm_pivot.rotation = lerp_angle(arm_pivot.rotation, _target_rot, 1.0 - exp(-aim_smoothing * delta))
	arm_pivot.position.y = SHOULDER.y + (randf_range(-1.5, 1.5) if spraying else 0.0)
	foreshorten.scale.x = lerpf(1.0, 0.86, clampf(arm_pivot.rotation / deg_to_rad(max_rot_deg), 0.0, 1.0))
	_update_hose()

func _update_hose() -> void:
	var start := to_local(hose_anchor.global_position)
	var end := Vector2(start.x + 120.0, 1560.0)
	var c1 := start + Vector2(-60.0, 260.0)
	var c2 := end + Vector2(-140.0, -300.0)
	var pts := PackedVector2Array()
	for i in 25:
		pts.append(start.bezier_interpolate(c1, c2, end, i / 24.0))
	hose.points = pts
