extends Node3D

const GRID_SIZE := 2.0
const ISLAND_RADIUS := 27.0
const RECIPES := {
    "Lantai": {"wood": 4, "stone": 0},
    "Dinding": {"wood": 3, "stone": 0},
    "Pintu": {"wood": 4, "stone": 0},
    "Peti": {"wood": 5, "stone": 2},
    "Api unggun": {"wood": 3, "stone": 2}
}

var player: CharacterBody3D
var selected_piece := "Lantai"
var preview: MeshInstance3D
var preview_material: StandardMaterial3D
var preview_valid := false
var preview_position := Vector3.ZERO

func _ready() -> void:
    preview = MeshInstance3D.new()
    preview.name = "BuildPreview"
    preview_material = StandardMaterial3D.new()
    preview_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    preview_material.albedo_color = Color(0.2, 0.9, 0.35, 0.42)
    preview_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    preview.material_override = preview_material
    add_child(preview)
    _set_preview_mesh()

func set_player(value: CharacterBody3D) -> void:
    player = value

func select_piece(piece_name: String) -> void:
    if not RECIPES.has(piece_name):
        return
    selected_piece = piece_name
    _set_preview_mesh()

func _process(_delta: float) -> void:
    if player == null:
        return
    var forward := -player.global_transform.basis.z
    forward.y = 0.0
    forward = forward.normalized()
    var target := player.global_position + forward * 4.0
    preview_position = Vector3(
        roundf(target.x / GRID_SIZE) * GRID_SIZE,
        0.0,
        roundf(target.z / GRID_SIZE) * GRID_SIZE
    )
    preview.global_position = preview_position
    preview.rotation.y = snappedf(player.rotation.y, PI / 2.0)
    preview_valid = Vector2(preview_position.x, preview_position.z).length() <= ISLAND_RADIUS
    for piece in get_tree().get_nodes_in_group("base_buildings"):
        var same_type := str(piece.get_meta("piece_type", "")) == selected_piece
        var horizontal_distance := Vector2(piece.global_position.x, piece.global_position.z).distance_to(Vector2(preview_position.x, preview_position.z))
        if same_type and horizontal_distance < 1.0:
            preview_valid = false
            break
    var recipe: Dictionary = RECIPES[selected_piece]
    if int(player.get("wood")) < int(recipe["wood"]) or int(player.get("stone")) < int(recipe["stone"]):
        preview_valid = false
    preview_material.albedo_color = Color(0.2, 0.9, 0.35, 0.42) if preview_valid else Color(0.95, 0.2, 0.15, 0.42)

func place_selected() -> bool:
    if player == null or not preview_valid:
        if player != null:
            player.get_node("SurvivalHUD").call("set_message", "Lokasi tidak valid atau bahan belum cukup.")
        return false
    var recipe: Dictionary = RECIPES[selected_piece]
    player.set("wood", int(player.get("wood")) - int(recipe["wood"]))
    player.set("stone", int(player.get("stone")) - int(recipe["stone"]))
    var piece := _create_piece(selected_piece)
    piece.global_position = preview_position
    piece.rotation.y = preview.rotation.y
    get_tree().current_scene.add_child(piece)
    player.call("_update_inventory")
    player.get_node("SurvivalHUD").call("set_message", "%s berhasil dibangun." % selected_piece)
    return true

func _set_preview_mesh() -> void:
    if preview == null:
        return
    preview.mesh = _make_mesh(selected_piece)
    preview.material_override = preview_material

func _make_mesh(piece_name: String) -> Mesh:
    var box := BoxMesh.new()
    match piece_name:
        "Lantai":
            box.size = Vector3(2.0, 0.18, 2.0)
        "Dinding":
            box.size = Vector3(2.0, 2.2, 0.18)
        "Pintu":
            box.size = Vector3(2.0, 2.2, 0.18)
        "Peti":
            box.size = Vector3(0.9, 0.8, 0.7)
        "Api unggun":
            box.size = Vector3(1.0, 0.25, 1.0)
    return box

func set_chest_open(chest: Node, opened: bool) -> void:
    if chest == null or not is_instance_valid(chest):
        return
    var lid := chest.get_node_or_null("ChestLidPivot") as Node3D
    if lid != null:
        var target_rotation := Vector3(deg_to_rad(-78.0), 0.0, 0.0) if opened else Vector3.ZERO
        var tween := chest.create_tween()
        tween.set_trans(Tween.TRANS_SINE)
        tween.set_ease(Tween.EASE_IN_OUT)
        tween.tween_property(lid, "rotation", target_rotation, 0.32)

func dismantle_piece(piece: Node) -> Dictionary:
    if piece == null or not piece.is_in_group("base_buildings"):
        return {}
    var piece_name := str(piece.get_meta("piece_type", ""))
    if not RECIPES.has(piece_name):
        return {}
    var recipe: Dictionary = RECIPES[piece_name]
    var refund := {
        "wood": int(floor(float(recipe["wood"]) * 0.5)),
        "stone": int(floor(float(recipe["stone"]) * 0.5)),
        "stored_wood": int(piece.get_meta("stored_wood", 0)),
        "stored_stone": int(piece.get_meta("stored_stone", 0)),
        "stored_food": int(piece.get_meta("stored_food", 0))
    }
    piece.queue_free()
    return refund

func restore_piece(piece_name: String, piece_position: Vector3, piece_rotation: Vector3, stored_wood: int = 0, stored_stone: int = 0, stored_food: int = 0) -> void:
    if not RECIPES.has(piece_name):
        return
    var piece := _create_piece(piece_name)
    get_tree().current_scene.add_child(piece)
    piece.global_position = piece_position
    piece.rotation = piece_rotation
    if piece_name == "Peti":
        piece.set_meta("stored_wood", maxi(0, stored_wood))
        piece.set_meta("stored_stone", maxi(0, stored_stone))
        piece.set_meta("stored_food", maxi(0, stored_food))

func _create_piece(piece_name: String) -> Node3D:
    var body := StaticBody3D.new()
    body.name = piece_name.replace(" ", "")
    body.add_to_group("base_buildings")
    body.set_meta("piece_type", piece_name)
    if piece_name == "Peti":
        body.set_meta("stored_wood", 0)
        body.set_meta("stored_stone", 0)
        body.set_meta("stored_food", 0)
        body.add_to_group("storage_chests")
    var wood_material := StandardMaterial3D.new()
    wood_material.albedo_color = Color(0.36, 0.22, 0.11)
    wood_material.roughness = 0.9
    var stone_material := StandardMaterial3D.new()
    stone_material.albedo_color = Color(0.28, 0.30, 0.31)
    stone_material.roughness = 1.0

    if piece_name == "Pintu":
        _add_box(body, Vector3(0.18, 2.2, 0.18), Vector3(-0.9, 1.1, 0), wood_material)
        _add_box(body, Vector3(0.18, 2.2, 0.18), Vector3(0.9, 1.1, 0), wood_material)
        _add_box(body, Vector3(2.0, 0.18, 0.18), Vector3(0, 2.1, 0), wood_material)
        _add_box(body, Vector3(0.12, 1.9, 0.12), Vector3(0.68, 0.95, 0), wood_material)
    elif piece_name == "Api unggun":
        for i in range(8):
            var angle := TAU * float(i) / 8.0
            var stone := _add_box(body, Vector3(0.32, 0.22, 0.32), Vector3(cos(angle) * 0.42, 0.12, sin(angle) * 0.42), stone_material)
        _add_box(body, Vector3(0.85, 0.12, 0.16), Vector3(0, 0.24, 0), wood_material)
        _add_box(body, Vector3(0.16, 0.12, 0.85), Vector3(0, 0.28, 0), wood_material)
        var glow := OmniLight3D.new()
        glow.light_color = Color(1.0, 0.42, 0.12)
        glow.light_energy = 0.8
        glow.omni_range = 5.0
        glow.position.y = 0.7
        body.add_child(glow)
    else:
        var size := Vector3(2.0, 0.18, 2.0)
        var offset := Vector3(0, 0.09, 0)
        var material := wood_material
        if piece_name == "Dinding":
            size = Vector3(2.0, 2.2, 0.18)
            offset = Vector3(0, 1.1, 0)
        elif piece_name == "Peti":
            size = Vector3(0.9, 0.8, 0.7)
            offset = Vector3(0, 0.4, 0)
        _add_box(body, size, offset, material)
        if piece_name == "Peti":
            var lid_pivot := Node3D.new()
            lid_pivot.name = "ChestLidPivot"
            lid_pivot.position = Vector3(0, 0.82, -0.34)
            body.add_child(lid_pivot)
            var lid_mesh := MeshInstance3D.new()
            var lid_box := BoxMesh.new()
            lid_box.size = Vector3(0.96, 0.12, 0.76)
            lid_mesh.mesh = lid_box
            lid_mesh.position = Vector3(0, 0.06, 0.34)
            lid_mesh.material_override = stone_material
            lid_pivot.add_child(lid_mesh)
            var lid_collision := CollisionShape3D.new()
            var lid_shape := BoxShape3D.new()
            lid_shape.size = lid_box.size
            lid_collision.shape = lid_shape
            lid_collision.position = lid_mesh.position
            lid_pivot.add_child(lid_collision)
    return body

func _add_box(parent: Node3D, size: Vector3, offset: Vector3, material: Material) -> MeshInstance3D:
    var mesh_instance := MeshInstance3D.new()
    var box := BoxMesh.new()
    box.size = size
    mesh_instance.mesh = box
    mesh_instance.position = offset
    mesh_instance.material_override = material
    parent.add_child(mesh_instance)
    var collision := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = size
    collision.shape = shape
    collision.position = offset
    parent.add_child(collision)
    return mesh_instance
