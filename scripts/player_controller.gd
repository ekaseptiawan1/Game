extends CharacterBody3D

@export var walk_speed: float = 5.0
@export var sprint_speed: float = 8.0
@export var jump_velocity: float = 4.5
@export var mouse_sensitivity: float = 0.0025
@export var look_sensitivity_touch: float = 0.004

@onready var camera_pivot: Node3D = $CameraPivot
@onready var spring_arm: SpringArm3D = $CameraPivot/SpringArm3D
@onready var camera: Camera3D = $CameraPivot/SpringArm3D/Camera3D

var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var first_person := false
var touch_look_id := -1

func _ready() -> void:
    add_to_group("player")
    Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
    _apply_camera_mode()

func _unhandled_input(event: InputEvent) -> void:
    if event is InputEventKey and event.pressed and not event.echo:
        if event.keycode == KEY_V:
            first_person = not first_person
            _apply_camera_mode()
        elif event.keycode == KEY_ESCAPE:
            Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

    if event is InputEventMouseButton and event.pressed:
        Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

    if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
        _rotate_camera(event.relative * mouse_sensitivity)

    if event is InputEventScreenTouch:
        if event.pressed and touch_look_id == -1 and event.position.x > get_viewport().get_visible_rect().size.x * 0.42:
            touch_look_id = event.index
        elif not event.pressed and event.index == touch_look_id:
            touch_look_id = -1

    if event is InputEventScreenDrag and event.index == touch_look_id:
        _rotate_camera(event.relative * look_sensitivity_touch)

func _physics_process(delta: float) -> void:
    if not is_on_floor():
        velocity.y -= gravity * delta

    if Input.is_key_pressed(KEY_SPACE) and is_on_floor():
        velocity.y = jump_velocity

    var input_vector := Vector2.ZERO
    input_vector.y -= float(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP))
    input_vector.y += float(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN))
    input_vector.x -= float(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT))
    input_vector.x += float(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT))
    input_vector = input_vector.normalized()

    var direction := (transform.basis * Vector3(input_vector.x, 0.0, input_vector.y)).normalized()
    var speed := sprint_speed if Input.is_key_pressed(KEY_SHIFT) else walk_speed

    if direction:
        velocity.x = direction.x * speed
        velocity.z = direction.z * speed
    else:
        velocity.x = move_toward(velocity.x, 0.0, walk_speed * 5.0 * delta)
        velocity.z = move_toward(velocity.z, 0.0, walk_speed * 5.0 * delta)

    move_and_slide()

func _rotate_camera(relative_motion: Vector2) -> void:
    rotate_y(-relative_motion.x)
    camera_pivot.rotation.x = clampf(
        camera_pivot.rotation.x - relative_motion.y,
        deg_to_rad(-75.0),
        deg_to_rad(75.0)
    )

func _apply_camera_mode() -> void:
    spring_arm.spring_length = 0.0 if first_person else 4.0
    camera.position = Vector3(0.0, 0.0, -0.12) if first_person else Vector3.ZERO
