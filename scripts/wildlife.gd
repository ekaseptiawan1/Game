extends Node3D

@export var move_speed: float = 1.1
@export var flee_speed: float = 3.2
@export var roam_radius: float = 7.0
@export var max_health: float = 100.0

var home_position := Vector3.ZERO
var move_direction := Vector3.FORWARD
var change_direction_time := 0.0
var health := 100.0
var hit_flash_time := 0.0
var hit_material: StandardMaterial3D
var defeated := false

func _ready() -> void:
    home_position = global_position
    health = max_health
    add_to_group("wildlife")
    _build_animal()
    _create_hitbox()
    _choose_direction()

func _process(delta: float) -> void:
    if defeated:
        return
    hit_flash_time = maxf(0.0, hit_flash_time - delta)
    if hit_material != null:
        hit_material.emission_enabled = hit_flash_time > 0.0
    change_direction_time -= delta
    var player := get_tree().get_first_node_in_group("player") as Node3D
    var fleeing := false
    if player != null:
        var away := global_position - player.global_position
        away.y = 0.0
        if away.length() < 5.0 and away.length() > 0.01:
            move_direction = away.normalized()
            fleeing = true
    if not fleeing and change_direction_time <= 0.0:
        _choose_direction()
    global_position += move_direction * (flee_speed if fleeing else move_speed) * delta
    var offset := global_position - home_position
    offset.y = 0.0
    if offset.length() > roam_radius:
        move_direction = Vector3(-offset.x, 0.0, -offset.z).normalized()
    if move_direction.length_squared() > 0.01:
        rotation.y = atan2(move_direction.x, move_direction.z)

func _create_hitbox() -> void:
    var body := StaticBody3D.new()
    body.name = "WildlifeHitbox"
    body.add_to_group("wildlife")
    body.collision_layer = 1
    body.collision_mask = 0
    var shape_node := CollisionShape3D.new()
    var shape := CapsuleShape3D.new()
    shape.radius = 0.52
    shape.height = 1.45
    shape_node.shape = shape
    shape_node.position.y = 0.72
    body.add_child(shape_node)
    add_child(body)

func receive_hit(damage: float, push_direction: Vector3) -> void:
    if defeated:
        return
    health = maxf(0.0, health - maxf(0.0, damage))
    hit_flash_time = 0.18
    move_direction = Vector3(push_direction.x, 0.0, push_direction.z).normalized()
    change_direction_time = 1.0
    if health <= 0.0:
        defeated = true
        set_process(false)
        var fade := create_tween()
        fade.tween_property(self, "scale", Vector3.ZERO, 0.35)
        fade.tween_callback(queue_free)

func _choose_direction() -> void:
    var angle := randf_range(0.0, TAU)
    move_direction = Vector3(sin(angle), 0.0, cos(angle))
    change_direction_time = randf_range(2.0, 5.0)

func _build_animal() -> void:
    var fur := StandardMaterial3D.new()
    fur.albedo_color = Color(0.58, 0.43, 0.27)
    hit_material = fur
    var dark_fur := StandardMaterial3D.new()
    dark_fur.albedo_color = Color(0.28, 0.20, 0.13)
    _add_sphere("Body", Vector3(0.0, 0.65, 0.0), Vector3(0.75, 0.48, 0.42), fur)
    _add_sphere("Head", Vector3(0.0, 1.05, 0.48), Vector3(0.30, 0.32, 0.30), fur)
    _add_sphere("Muzzle", Vector3(0.0, 0.91, 0.72), Vector3(0.18, 0.14, 0.18), dark_fur)
    for side in [-1.0, 1.0]:
        _add_sphere("Ear", Vector3(side * 0.18, 1.42, 0.42), Vector3(0.09, 0.32, 0.09), dark_fur)
        _add_sphere("Leg", Vector3(side * 0.28, 0.25, -0.18), Vector3(0.10, 0.30, 0.11), dark_fur)
        _add_sphere("Leg", Vector3(side * 0.28, 0.25, 0.22), Vector3(0.10, 0.30, 0.11), dark_fur)

func _add_sphere(part_name: String, local_position: Vector3, part_scale: Vector3, material: Material) -> void:
    var part := MeshInstance3D.new()
    part.name = part_name
    var mesh := SphereMesh.new()
    mesh.radius = 0.5
    mesh.height = 1.0
    part.mesh = mesh
    part.position = local_position
    part.scale = part_scale
    part.material_override = material
    add_child(part)
