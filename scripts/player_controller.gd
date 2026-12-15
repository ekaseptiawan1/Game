extends CharacterBody3D

@export var walk_speed: float = 5.0
@export var sprint_speed: float = 8.0
@export var jump_velocity: float = 4.5
@export var mouse_sensitivity: float = 0.0025
@export var look_sensitivity_touch: float = 0.004

@onready var camera_pivot: Node3D = $CameraPivot
@onready var spring_arm: SpringArm3D = $CameraPivot/SpringArm3D
@onready var camera: Camera3D = $CameraPivot/SpringArm3D/Camera3D
@onready var mobile_controls: Control = $MobileControls/TouchLayer
@onready var character_visual: Node3D = $CharacterVisual

var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var first_person := false
var mobile_move := Vector2.ZERO
var mobile_sprint := false
var mobile_jump_requested := false

func _ready() -> void:
    add_to_group("player")
    Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
    mobile_controls.movement_changed.connect(_on_mobile_movement_changed)
    mobile_controls.look_changed.connect(_on_mobile_look_changed)
    mobile_controls.jump_requested.connect(_on_mobile_jump_requested)
    mobile_controls.sprint_changed.connect(_on_mobile_sprint_changed)
    mobile_controls.camera_toggle_requested.connect(_on_camera_toggle_requested)
    _apply_camera_mode()

func _unhandled_input(event: InputEvent) -> void:
    if event is InputEventKey and event.pressed and not event.echo:
        if event.keycode == KEY_V:
            _on_camera_toggle_requested()
        elif event.keycode == KEY_ESCAPE:
            Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

    if event is InputEventMouseButton and event.pressed:
        Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

    if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
        _rotate_camera(event.relative * mouse_sensitivity)

func _physics_process(delta: float) -> void:
    if not is_on_floor():
        velocity.y -= gravity * delta

    if (Input.is_key_pressed(KEY_SPACE) or mobile_jump_requested) and is_on_floor():
        velocity.y = jump_velocity
    mobile_jump_requested = false

    var input_vector := Vector2.ZERO
    input_vector.y -= float(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP))
    input_vector.y += float(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN))
    input_vector.x -= float(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT))
    input_vector.x += float(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT))
    input_vector += mobile_move
    input_vector = input_vector.limit_length(1.0)

    var direction := (transform.basis * Vector3(input_vector.x, 0.0, input_vector.y)).normalized()
    var sprinting := mobile_sprint or Input.is_key_pressed(KEY_SHIFT)
    var speed := sprint_speed if sprinting else walk_speed

    if direction.length_squared() > 0.001:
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
    character_visual.visible = not first_person

func _on_mobile_movement_changed(value: Vector2) -> void:
    mobile_move = value

func _on_mobile_look_changed(delta: Vector2) -> void:
    _rotate_camera(delta * look_sensitivity_touch)

func _on_mobile_jump_requested() -> void:
    mobile_jump_requested = true

func _on_mobile_sprint_changed(active: bool) -> void:
    mobile_sprint = active

func _on_camera_toggle_requested() -> void:
    first_person = not first_person
    _apply_camera_mode()
