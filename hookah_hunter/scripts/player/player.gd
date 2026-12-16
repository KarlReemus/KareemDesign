extends CharacterBody3D
## First-person controller: WASD + mouse look.

const SPEED := 5.5
const ACCEL := 40.0
const GRAVITY := 22.0
const JUMP_SPEED := 6.5
const MOUSE_SENS := 0.0022
const TOUCH_SENS := 0.0045

@onready var head: Node3D = $Head
@onready var camera: Camera3D = $Head/Camera3D


func _ready() -> void:
	if not GameManager.touch_active:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	get_viewport().size_changed.connect(_update_camera)
	_update_camera()
	# Touch drag-to-look comes from the on-screen controls.
	var pad := get_node_or_null("TouchControls/Pad")
	if pad:
		pad.look_delta.connect(func(rel: Vector2) -> void: apply_look(rel, TOUCH_SENS))


func _update_camera() -> void:
	var vp := get_viewport().get_visible_rect().size
	if vp.y > vp.x:
		# portrait: fix the HORIZONTAL field of view, otherwise you only see a thin slice
		camera.keep_aspect = Camera3D.KEEP_WIDTH
		camera.fov = 68.0
	else:
		camera.keep_aspect = Camera3D.KEEP_HEIGHT
		camera.fov = 75.0


func apply_look(rel: Vector2, sens: float) -> void:
	rotate_y(-rel.x * sens)
	head.rotate_x(-rel.y * sens)
	head.rotation.x = clampf(head.rotation.x, deg_to_rad(-85.0), deg_to_rad(85.0))


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and not GameManager.touch_active \
			and (Input.mouse_mode == Input.MOUSE_MODE_CAPTURED or OS.has_feature("web")):
		apply_look((event as InputEventMouseMotion).relative, MOUSE_SENS)
	elif event is InputEventMouseButton and event.pressed and not GameManager.touch_active \
			and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and not GameManager.finished:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED  # click to re-capture
	elif event.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	elif Input.is_action_just_pressed("jump"):
		velocity.y = JUMP_SPEED

	var input_dir := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var direction := (transform.basis * Vector3(input_dir.x, 0.0, input_dir.y)).normalized()
	var target := direction * SPEED
	velocity.x = move_toward(velocity.x, target.x, ACCEL * delta)
	velocity.z = move_toward(velocity.z, target.z, ACCEL * delta)
	move_and_slide()
