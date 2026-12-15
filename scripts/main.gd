extends Node3D

const ISLAND_SIZE := 48.0

func _ready() -> void:
    _create_environment()
    _create_island()
    _create_player_start()

func _create_environment() -> void:
    var world_environment := WorldEnvironment.new()
    var environment := Environment.new()
    environment.background_mode = Environment.BG_SKY
    environment.sky = Sky.new()
    environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    environment.ambient_light_color = Color(0.72, 0.82, 0.92)
    environment.ambient_light_energy = 0.8
    world_environment.environment = environment
    add_child(world_environment)

    var sun := DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-50.0, -30.0, 0.0)
    sun.light_energy = 1.1
    add_child(sun)

func _create_island() -> void:
    var ground := StaticBody3D.new()
    ground.name = "IslandGround"
    add_child(ground)

    var mesh_instance := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = Vector3(ISLAND_SIZE, 2.0, ISLAND_SIZE)
    mesh_instance.mesh = mesh

    var material := StandardMaterial3D.new()
    material.albedo_color = Color(0.32, 0.48, 0.25)
    mesh_instance.material_override = material
    ground.add_child(mesh_instance)

    var collision := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = mesh.size
    collision.shape = shape
    ground.add_child(collision)

func _create_player_start() -> void:
    var marker := Marker3D.new()
    marker.name = "PlayerSpawn"
    marker.position = Vector3(0.0, 2.0, 0.0)
    add_child(marker)
