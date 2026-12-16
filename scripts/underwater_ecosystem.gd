extends Node3D

const WATER_LEVEL := -1.7
const FISH_COUNT := 18
const SCHOOL_CENTERS := [
    Vector3(37.0, -7.0, 12.0),
    Vector3(-38.0, -8.0, -14.0),
    Vector3(12.0, -9.0, 39.0),
    Vector3(-13.0, -7.0, -40.0)
]

var rng := RandomNumberGenerator.new()
var fish_data: Array[Dictionary] = []
var seaweed_data: Array[Dictionary] = []

func _ready() -> void:
    rng.randomize()
    _create_fish_schools()
    _create_seaweed()

func _process(delta: float) -> void:
    for fish in fish_data:
        var node: Node3D = fish["node"]
        if fish.has("respawn_timer"):
            fish["respawn_timer"] = float(fish["respawn_timer"]) - delta
            if float(fish["respawn_timer"]) <= 0.0:
                node.position = fish["center"] + Vector3(rng.randf_range(-3.5, 3.5), rng.randf_range(-1.2, 1.2), rng.randf_range(-3.5, 3.5))
                node.visible = true
                var collision: CollisionShape3D = node.get_node("CollisionShape3D")
                collision.disabled = false
                fish["direction"] = Vector3(rng.randf_range(-1.0, 1.0), rng.randf_range(-0.08, 0.08), rng.randf_range(-1.0, 1.0)).normalized()
                fish["turn_timer"] = rng.randf_range(0.5, 2.0)
                fish.erase("respawn_timer")
            continue
        var center: Vector3 = fish["center"]
        var direction: Vector3 = fish["direction"]
        var speed: float = fish["speed"]
        var turn_timer: float = fish["turn_timer"] - delta
        if turn_timer <= 0.0:
            var random_direction := Vector3(rng.randf_range(-1.0, 1.0), rng.randf_range(-0.12, 0.12), rng.randf_range(-1.0, 1.0)).normalized()
            direction = direction.lerp(random_direction, 0.42).normalized()
            turn_timer = rng.randf_range(1.2, 3.8)
        var offset := node.position - center
        if offset.length() > 8.0:
            direction = direction.lerp(-offset.normalized(), 0.08).normalized()
        node.position += direction * speed * delta
        node.position.y = clampf(node.position.y, -11.0, -4.5) + sin(Time.get_ticks_msec() * 0.0018 + float(fish["phase"])) * delta * 0.18
        if direction.length() > 0.01:
            node.look_at(node.position + direction, Vector3.UP)
        fish["direction"] = direction
        fish["turn_timer"] = turn_timer
    for plant in seaweed_data:
        var stem: Node3D = plant["node"]
        var phase: float = plant["phase"]
        stem.rotation.z = sin(Time.get_ticks_msec() * 0.0012 + phase) * 0.16
        stem.rotation.x = cos(Time.get_ticks_msec() * 0.001 + phase) * 0.09

func _create_fish_schools() -> void:
    var fish_materials: Array[StandardMaterial3D] = []
    for tint in [Color(0.96, 0.62, 0.22), Color(0.28, 0.72, 0.78), Color(0.78, 0.82, 0.88)]:
        var material := StandardMaterial3D.new()
        material.albedo_color = tint
        material.roughness = 0.48
        fish_materials.append(material)
    for school_index in range(SCHOOL_CENTERS.size()):
        var center: Vector3 = SCHOOL_CENTERS[school_index]
        for fish_index in range(4 + (school_index % 2)):
            var fish := Area3D.new()
            fish.name = "ReefFish"
            fish.add_to_group("catchable_fish")
            var fish_collision := CollisionShape3D.new()
            var fish_shape := SphereShape3D.new()
            fish_shape.radius = 0.48
            fish_collision.shape = fish_shape
            fish.add_child(fish_collision)
            fish.position = center + Vector3(rng.randf_range(-3.5, 3.5), rng.randf_range(-1.4, 1.4), rng.randf_range(-3.5, 3.5))
            add_child(fish)
            var body := MeshInstance3D.new()
            var body_mesh := SphereMesh.new()
            body_mesh.radius = 0.28
            body_mesh.height = 0.48
            body_mesh.radial_segments = 12
            body_mesh.rings = 6
            body.mesh = body_mesh
            body.scale = Vector3(1.0, 0.62, 1.65)
            body.material_override = fish_materials[school_index % fish_materials.size()]
            fish.add_child(body)
            var tail := MeshInstance3D.new()
            var tail_mesh := PrismMesh.new()
            tail_mesh.size = Vector3(0.3, 0.36, 0.12)
            tail.mesh = tail_mesh
            tail.position.z = 0.38
            tail.material_override = fish_materials[school_index % fish_materials.size()]
            fish.add_child(tail)
            var eye_material := StandardMaterial3D.new()
            eye_material.albedo_color = Color(0.025, 0.03, 0.04)
            for side in [-1.0, 1.0]:
                var eye := MeshInstance3D.new()
                var eye_mesh := SphereMesh.new()
                eye_mesh.radius = 0.035
                eye.mesh = eye_mesh
                eye.position = Vector3(side * 0.15, 0.07, -0.12)
                eye.material_override = eye_material
                fish.add_child(eye)
            var direction := Vector3(rng.randf_range(-1.0, 1.0), rng.randf_range(-0.08, 0.08), rng.randf_range(-1.0, 1.0)).normalized()
            fish_data.append({
                "node": fish,
                "center": center,
                "direction": direction,
                "speed": rng.randf_range(1.0, 1.8),
                "turn_timer": rng.randf_range(0.2, 2.5),
                "phase": rng.randf_range(0.0, TAU)
            })

func schedule_fish_respawn(fish_node: Node3D) -> void:
    for fish in fish_data:
        if fish["node"] == fish_node:
            fish_node.visible = false
            var collision: CollisionShape3D = fish_node.get_node("CollisionShape3D")
            collision.set_deferred("disabled", true)
            fish["respawn_timer"] = rng.randf_range(18.0, 28.0)
            return

func _create_seaweed() -> void:
    var positions := [
        Vector3(34.0, -10.0, 8.0), Vector3(40.0, -10.0, 16.0),
        Vector3(-35.0, -10.0, -10.0), Vector3(-42.0, -10.0, -18.0),
        Vector3(8.0, -10.0, 35.0), Vector3(17.0, -10.0, 42.0),
        Vector3(-9.0, -10.0, -36.0), Vector3(-18.0, -10.0, -42.0),
        Vector3(44.0, -10.0, -22.0), Vector3(-44.0, -10.0, 22.0)
    ]
    var green_material := StandardMaterial3D.new()
    green_material.albedo_color = Color(0.12, 0.38, 0.22)
    green_material.roughness = 0.9
    for point in positions:
        var plant := Node3D.new()
        plant.name = "SwayingSeaweed"
        plant.position = point
        add_child(plant)
        for blade_index in range(3):
            var blade := MeshInstance3D.new()
            var blade_mesh := CylinderMesh.new()
            blade_mesh.top_radius = 0.025
            blade_mesh.bottom_radius = 0.09
            blade_mesh.height = rng.randf_range(1.2, 2.1)
            blade.mesh = blade_mesh
            blade.material_override = green_material
            blade.position = Vector3((blade_index - 1) * 0.16, blade_mesh.height * 0.5, 0.0)
            blade.rotation.z = deg_to_rad(float(blade_index - 1) * 12.0)
            plant.add_child(blade)
        seaweed_data.append({"node": plant, "phase": rng.randf_range(0.0, TAU)})
