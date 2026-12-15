extends Node3D

const ISLAND_RADIUS := 30.0
const TREE_POSITIONS := [
    Vector2(-15, -10), Vector2(-9, -17), Vector2(2, -18),
    Vector2(15, -12), Vector2(19, 2), Vector2(12, 17),
    Vector2(-2, 18), Vector2(-18, 12), Vector2(-21, 0),
    Vector2(-7, 7), Vector2(8, 8), Vector2(4, -5)
]

var player_scene: PackedScene = preload("res://scenes/player.tscn")

func _ready() -> void:
    _create_environment()
    _create_ocean()
    _create_island()
    _create_trees()
    _spawn_player()

func _create_environment() -> void:
    var world_environment := WorldEnvironment.new()
    var environment := Environment.new()
    environment.background_mode = Environment.BG_SKY
    environment.sky = Sky.new()
    environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    environment.ambient_light_color = Color(0.72, 0.82, 0.92)
    environment.ambient_light_energy = 0.8
    environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
    world_environment.environment = environment
    add_child(world_environment)

    var sun := DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-48.0, -30.0, 0.0)
    sun.light_energy = 1.15
    sun.shadow_enabled = true
    add_child(sun)

func _create_ocean() -> void:
    var ocean := MeshInstance3D.new()
    ocean.name = "Ocean"
    var plane := PlaneMesh.new()
    plane.size = Vector2(240.0, 240.0)
    ocean.mesh = plane
    ocean.position.y = -1.7
    var water := StandardMaterial3D.new()
    water.albedo_color = Color(0.035, 0.28, 0.42)
    water.metallic = 0.18
    water.roughness = 0.24
    water.roughness = 0.24
    ocean.material_override = water
    add_child(ocean)

func _create_island() -> void:
    var ground := StaticBody3D.new()
    ground.name = "IslandGround"
    add_child(ground)

    var land := MeshInstance3D.new()
    var mesh := CylinderMesh.new()
    mesh.top_radius = ISLAND_RADIUS
    mesh.bottom_radius = ISLAND_RADIUS + 1.5
    mesh.height = 3.0
    mesh.radial_segments = 64
    land.mesh = mesh
    land.position.y = -0.2
    var grass := StandardMaterial3D.new()
    grass.albedo_color = Color(0.22, 0.38, 0.17)
    grass.roughness = 1.0
    land.material_override = grass
    ground.add_child(land)

    var collision := CollisionShape3D.new()
    var shape := CylinderShape3D.new()
    shape.radius = ISLAND_RADIUS
    shape.height = 3.0
    collision.shape = shape
    collision.position.y = -0.2
    ground.add_child(collision)

func _create_trees() -> void:
    for point in TREE_POSITIONS:
        var tree := StaticBody3D.new()
        tree.name = "PalmTree"
        tree.position = Vector3(point.x, 0.0, point.y)
        add_child(tree)

        var trunk := MeshInstance3D.new()
        var trunk_mesh := CylinderMesh.new()
        trunk_mesh.top_radius = 0.18
        trunk_mesh.bottom_radius = 0.28
        trunk_mesh.height = 2.8
        trunk.mesh = trunk_mesh
        trunk.position.y = 1.4
        var bark := StandardMaterial3D.new()
        bark.albedo_color = Color(0.30, 0.19, 0.10)
        trunk.material_override = bark
        tree.add_child(trunk)

        var crown := MeshInstance3D.new()
        var crown_mesh := SphereMesh.new()
        crown_mesh.radius = 1.15
        crown_mesh.height = 1.5
        crown.mesh = crown_mesh
        crown.position.y = 3.0
        var leaves := StandardMaterial3D.new()
        leaves.albedo_color = Color(0.10, 0.30, 0.12)
        crown.material_override = leaves
        tree.add_child(crown)

func _spawn_player() -> void:
    var player := player_scene.instantiate()
    player.position = Vector3(0.0, 0.1, 0.0)
    add_child(player)
