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
@onready var survival_hud: Node = $SurvivalHUD

var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var first_person := false
var mobile_move := Vector2.ZERO
var mobile_sprint := false
var mobile_jump_requested := false
var wood := 0
var stone := 0
var has_hatchet := false

func _ready() -> void:
    add_to_group("player")
    Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
    mobile_controls.connect("movement_changed", _on_mobile_movement_changed)
    mobile_controls.connect("look_changed", _on_mobile_look_changed)
    mobile_controls.connect("jump_requested", _on_mobile_jump_requested)
    mobile_controls.connect("sprint_changed", _on_mobile_sprint_changed)
    mobile_controls.connect("camera_toggle_requested", _on_camera_toggle_requested)
    mobile_controls.connect("interact_requested", _gather_target)
    mobile_controls.connect("craft_requested", _craft_hatchet)
    mobile_controls.connect("inventory_requested", _toggle_inventory)
    survival_hud.connect("craft_requested", _craft_hatchet)
    _update_inventory()
    _apply_camera_mode()

func _unhandled_input(event: InputEvent) -> void:
    if event is InputEventKey and event.pressed and not event.echo:
        if event.keycode == KEY_V:
            _on_camera_toggle_requested()
        elif event.keycode == KEY_E:
            _gather_target()
        elif event.keycode == KEY_C:
            _craft_hatchet()
        elif event.keycode == KEY_I or event.keycode == KEY_TAB:
            _toggle_inventory()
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

func _gather_target() -> void:
    var viewport_size := camera.get_viewport().get_visible_rect().size
    var screen_center := viewport_size * 0.5
    var ray_origin := camera.project_ray_origin(screen_center)
    var ray_end := ray_origin + camera.project_ray_normal(screen_center) * 5.0
    var query := PhysicsRayQueryParameters3D.create(ray_origin, ray_end)
    query.exclude = [get_rid()]
    var hit := get_world_3d().direct_space_state.intersect_ray(query)

    if hit.is_empty():
        survival_hud.call("set_message", "Tidak ada sumber daya di depanmu.")
        return

    var target := hit.get("collider") as Node
    if target == null or not target.is_in_group("harvestable"):
        survival_hud.call("set_message", "Arahkan kamera ke pohon atau batu.")
        return

    var multiplier := 2 if has_hatchet else 1
    var gathered: Dictionary = target.call("harvest", multiplier)
    if gathered.is_empty():
        return

    var amount := int(gathered.get("amount", 0))
    var resource_type := str(gathered.get("type", ""))
    if resource_type == "wood":
        wood += amount
    elif resource_type == "stone":
        stone += amount

    _update_inventory()
    survival_hud.call("set_message", "Mengumpulkan %d %s." % [amount, resource_type])

func _craft_hatchet() -> void:
    if has_hatchet:
        survival_hud.call("set_message", "Alat pengumpul sudah dibuat.")
        return
    if wood < 3 or stone < 2:
        survival_hud.call("set_message", "Butuh 3 kayu dan 2 batu untuk membuat alat.")
        return

    wood -= 3
    stone -= 2
    has_hatchet = true
    _update_inventory()
    survival_hud.call("set_message", "Alat pengumpul dibuat! Hasil pengumpulan menjadi 2x.")

func _update_inventory() -> void:
    survival_hud.call("set_inventory", wood, stone, has_hatchet)

func _toggle_inventory() -> void:
    survival_hud.call("toggle_inventory")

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
