extends Node3D

@export var animation_rate: float = 1.0

var left_leg: Node3D
var right_leg: Node3D
var left_arm: Node3D
var right_arm: Node3D
var torso: MeshInstance3D
var head: MeshInstance3D
var fishing_rod_model: Node3D
var fish_spear_model: Node3D
var hatchet_model: Node3D
var stowed_rod_model: Node3D
var stowed_spear_model: Node3D
var tool_action := ""
var tool_action_time := 0.0
var time_passed := 0.0

func _ready() -> void:
    _build_character()

func _process(delta: float) -> void:
    time_passed += delta
    var actor := get_parent() as CharacterBody3D
    if actor == null:
        return

    var horizontal_speed := Vector2(actor.velocity.x, actor.velocity.z).length()
    var swimming := bool(actor.get("is_swimming"))
    var has_rod := bool(actor.get("has_fishing_rod"))
    var has_spear := bool(actor.get("has_fish_spear"))
    var has_hatchet := bool(actor.get("has_hatchet"))
    fishing_rod_model.visible = has_rod and not swimming
    fish_spear_model.visible = has_spear and not swimming
    hatchet_model.visible = has_hatchet and not swimming and not has_rod and not has_spear
    stowed_rod_model.visible = has_rod and swimming
    stowed_spear_model.visible = has_spear and swimming

    if swimming:
        _animate_swimming(delta, horizontal_speed)
        _apply_tool_action(delta, true)
        return

    var airborne := not actor.is_on_floor()
    var moving := horizontal_speed > 0.15 and not airborne
    var sprinting := horizontal_speed > 5.8
    var gait_speed := 13.5 if sprinting else 8.0
    var gait_amount := clampf(horizontal_speed / (7.0 if sprinting else 4.5), 0.0, 1.0) if moving else 0.0
    var phase := time_passed * gait_speed * animation_rate
    var blend := 1.0 - exp(-delta * 12.0)

    var left_leg_x := sin(phase) * (0.88 if sprinting else 0.72) * gait_amount
    var right_leg_x := -sin(phase) * (0.88 if sprinting else 0.72) * gait_amount
    var left_arm_x := -sin(phase) * 0.55 * gait_amount
    var right_arm_x := sin(phase) * 0.55 * gait_amount

    if airborne:
        # A compact jump pose; the carry pose below keeps both hands on equipped tools.
        left_leg_x = -0.34
        right_leg_x = 0.42
        left_arm_x = -0.42
        right_arm_x = -0.42
    left_leg.rotation.x = lerp_angle(left_leg.rotation.x, left_leg_x, blend)
    right_leg.rotation.x = lerp_angle(right_leg.rotation.x, right_leg_x, blend)
    if not has_rod and not has_spear:
        left_arm.rotation.x = lerp_angle(left_arm.rotation.x, left_arm_x, blend)
        right_arm.rotation.x = lerp_angle(right_arm.rotation.x, right_arm_x, blend)
        left_arm.rotation.z = lerp_angle(left_arm.rotation.z, 0.0, blend)
        right_arm.rotation.z = lerp_angle(right_arm.rotation.z, 0.0, blend)

    var target_torso_lean := -0.18 if airborne else (0.13 if sprinting and moving else 0.0)
    torso.rotation.x = lerp_angle(torso.rotation.x, target_torso_lean, blend * 0.72)
    head.rotation.x = lerp_angle(head.rotation.x, -target_torso_lean * 0.35, blend)
    var target_bob := absf(sin(phase * 2.0)) * 0.045 * gait_amount if moving else 0.0
    if airborne:
        target_bob = 0.025
    position.y = lerpf(position.y, target_bob, blend)

    _apply_carry_pose(delta, has_rod, has_spear, moving, phase, airborne, sprinting)
    _apply_tool_action(delta, false)

func play_tool_action(action_name: String) -> void:
    tool_action = action_name
    match action_name:
        "attack_hatchet", "attack_spear":
            tool_action_time = 0.62
        "hit", "dodge":
            tool_action_time = 0.48
        "fish_cast":
            tool_action_time = 0.9
        "fish_spear":
            tool_action_time = 0.55
        "chop", "mine":
            tool_action_time = 0.82
        "gather":
            tool_action_time = 0.95
        "chest_open", "chest_close", "build", "campfire", "carry", "place", "store", "withdraw":
            tool_action_time = 0.9
        _:
            tool_action_time = 0.55

func _apply_tool_action(delta: float, swimming: bool) -> void:
    if tool_action_time <= 0.0:
        return
    tool_action_time = maxf(0.0, tool_action_time - delta)
    var action_duration := 0.62 if tool_action == "attack_hatchet" or tool_action == "attack_spear" else (0.48 if tool_action == "hit" or tool_action == "dodge" else (0.9 if tool_action == "fish_cast" or tool_action == "chest_open" or tool_action == "chest_close" or tool_action == "build" or tool_action == "campfire" or tool_action == "carry" or tool_action == "place" or tool_action == "store" or tool_action == "withdraw" else (0.82 if tool_action == "chop" or tool_action == "mine" else (0.95 if tool_action == "gather" else 0.55)))))
    var progress := clampf(1.0 - tool_action_time / action_duration, 0.0, 1.0)
    if tool_action == "attack_hatchet" or tool_action == "attack_spear":
        var swing := sin(progress * PI)
        var blend := 1.0 - exp(-delta * 22.0)
        left_leg.rotation.x = lerp_angle(left_leg.rotation.x, -0.30, blend)
        right_leg.rotation.x = lerp_angle(right_leg.rotation.x, -0.42, blend)
        right_arm.rotation.x = lerp_angle(right_arm.rotation.x, (-1.10 + swing * 1.55) if tool_action == "attack_hatchet" else (-0.72 - swing * 0.72), blend)
        right_arm.rotation.z = lerp_angle(right_arm.rotation.z, -0.20, blend)
        left_arm.rotation.x = lerp_angle(left_arm.rotation.x, -0.62 - swing * 0.20, blend)
        torso.rotation.x = lerp_angle(torso.rotation.x, -0.16 + swing * 0.24, blend)
        torso.rotation.y = lerp_angle(torso.rotation.y, -0.18 if tool_action == "attack_hatchet" else 0.0, blend)
    elif tool_action == "hit":
        var recoil := sin(progress * PI)
        var blend := 1.0 - exp(-delta * 18.0)
        torso.rotation.x = lerp_angle(torso.rotation.x, -0.20 * recoil, blend)
        torso.rotation.z = lerp_angle(torso.rotation.z, 0.16 * recoil, blend)
        left_arm.rotation.x = lerp_angle(left_arm.rotation.x, -0.90 * recoil, blend)
        right_arm.rotation.x = lerp_angle(right_arm.rotation.x, -0.82 * recoil, blend)
        head.rotation.x = lerp_angle(head.rotation.x, 0.18 * recoil, blend)
    elif tool_action == "dodge":
        var roll := sin(progress * PI)
        var blend := 1.0 - exp(-delta * 20.0)
        torso.rotation.z = lerp_angle(torso.rotation.z, 0.38 * roll, blend)
        torso.rotation.x = lerp_angle(torso.rotation.x, 0.28 * roll, blend)
        left_leg.rotation.x = lerp_angle(left_leg.rotation.x, -0.82 * roll, blend)
        right_leg.rotation.x = lerp_angle(right_leg.rotation.x, 0.72 * roll, blend)
        left_arm.rotation.x = lerp_angle(left_arm.rotation.x, -0.72 * roll, blend)
        right_arm.rotation.x = lerp_angle(right_arm.rotation.x, -0.72 * roll, blend)
    elif tool_action == "fish_cast":
        var cast_swing := sin(progress * PI)
        var anticipation := sin(progress * PI * 0.5)
        right_arm.rotation.x = lerpf(right_arm.rotation.x, -0.82 + cast_swing * 1.32, delta * 16.0)
        right_arm.rotation.z = lerpf(right_arm.rotation.z, -0.18, delta * 12.0)
        left_arm.rotation.x = lerpf(left_arm.rotation.x, -0.62 + cast_swing * 0.34, delta * 13.0)
        left_arm.rotation.z = lerpf(left_arm.rotation.z, 0.42, delta * 12.0)
        torso.rotation.x = lerpf(torso.rotation.x, -0.16 * anticipation + 0.10 * cast_swing, delta * 10.0)
        head.rotation.x = lerpf(head.rotation.x, 0.08 * anticipation - 0.05 * cast_swing, delta * 10.0)
    elif tool_action == "fish_spear":
        var thrust := sin(progress * PI)
        right_arm.rotation.x = lerpf(right_arm.rotation.x, (-0.82 if swimming else -0.65) - thrust * 0.42, delta * 18.0)
        left_arm.rotation.x = lerpf(left_arm.rotation.x, -0.98 - thrust * 0.24, delta * 16.0)
        left_arm.rotation.z = lerpf(left_arm.rotation.z, 0.34, delta * 12.0)
        right_arm.rotation.z = lerpf(right_arm.rotation.z, -0.08, delta * 12.0)
        torso.rotation.x = lerpf(torso.rotation.x, -0.12 - thrust * 0.08, delta * 12.0)
    elif tool_action == "gather":
        var crouch := sin(progress * PI)
        var blend := 1.0 - exp(-delta * 15.0)
        left_leg.rotation.x = lerp_angle(left_leg.rotation.x, -0.92 * crouch, blend)
        right_leg.rotation.x = lerp_angle(right_leg.rotation.x, -0.78 * crouch, blend)
        left_arm.rotation.x = lerp_angle(left_arm.rotation.x, -1.05 * crouch, blend)
        right_arm.rotation.x = lerp_angle(right_arm.rotation.x, -1.18 * crouch, blend)
        left_arm.rotation.z = lerp_angle(left_arm.rotation.z, 0.22, blend)
        right_arm.rotation.z = lerp_angle(right_arm.rotation.z, -0.12, blend)
        torso.rotation.x = lerp_angle(torso.rotation.x, 0.38 * crouch, blend)
        head.rotation.x = lerp_angle(head.rotation.x, -0.18 * crouch, blend)
        position.y = lerpf(position.y, -0.12 * crouch, blend)
    elif tool_action == "chop" or tool_action == "mine":
        var strike := absf(sin(progress * PI * 2.0))
        var anticipation := sin(progress * PI)
        var blend := 1.0 - exp(-delta * 18.0)
        left_leg.rotation.x = lerp_angle(left_leg.rotation.x, -0.34, blend)
        right_leg.rotation.x = lerp_angle(right_leg.rotation.x, -0.48, blend)
        left_arm.rotation.x = lerp_angle(left_arm.rotation.x, -0.72 - strike * 0.16, blend)
        left_arm.rotation.z = lerp_angle(left_arm.rotation.z, 0.32, blend)
        right_arm.rotation.x = lerp_angle(right_arm.rotation.x, -1.05 + strike * 1.12, blend)
        right_arm.rotation.z = lerp_angle(right_arm.rotation.z, -0.10, blend)
        torso.rotation.x = lerp_angle(torso.rotation.x, -0.12 + anticipation * 0.22, blend)
        head.rotation.x = lerp_angle(head.rotation.x, 0.08, blend)
        position.y = lerpf(position.y, -0.035, blend)
    elif tool_action == "chest_open" or tool_action == "chest_close" or tool_action == "store" or tool_action == "withdraw":
        var reach := sin(progress * PI)
        var blend := 1.0 - exp(-delta * 13.0)
        left_leg.rotation.x = lerp_angle(left_leg.rotation.x, -0.42 * reach, blend)
        right_leg.rotation.x = lerp_angle(right_leg.rotation.x, -0.38 * reach, blend)
        torso.rotation.x = lerp_angle(torso.rotation.x, 0.32 * reach, blend)
        left_arm.rotation.x = lerp_angle(left_arm.rotation.x, -0.88 * reach, blend)
        right_arm.rotation.x = lerp_angle(right_arm.rotation.x, -1.02 * reach, blend)
        left_arm.rotation.z = lerp_angle(left_arm.rotation.z, 0.24, blend)
        right_arm.rotation.z = lerp_angle(right_arm.rotation.z, -0.20, blend)
        head.rotation.x = lerp_angle(head.rotation.x, -0.12 * reach, blend)
        position.y = lerpf(position.y, -0.08 * reach, blend)
    elif tool_action == "build" or tool_action == "campfire" or tool_action == "carry" or tool_action == "place":
        var work := sin(progress * PI)
        var lift := sin(progress * PI * 2.0)
        var blend := 1.0 - exp(-delta * 14.0)
        left_leg.rotation.x = lerp_angle(left_leg.rotation.x, -0.28 * work, blend)
        right_leg.rotation.x = lerp_angle(right_leg.rotation.x, -0.34 * work, blend)
        torso.rotation.x = lerp_angle(torso.rotation.x, 0.24 * work, blend)
        left_arm.rotation.x = lerp_angle(left_arm.rotation.x, -0.85 * work + lift * 0.12, blend)
        right_arm.rotation.x = lerp_angle(right_arm.rotation.x, -0.92 * work - lift * 0.12, blend)
        left_arm.rotation.z = lerp_angle(left_arm.rotation.z, 0.18, blend)
        right_arm.rotation.z = lerp_angle(right_arm.rotation.z, -0.18, blend)
        head.rotation.x = lerp_angle(head.rotation.x, -0.10 * work, blend)
        position.y = lerpf(position.y, -0.045 * work, blend)
    if tool_action_time <= 0.0:
        tool_action = ""

func _animate_swimming(delta: float, horizontal_speed: float) -> void:
    var swim_phase := time_passed * (7.0 if horizontal_speed > 0.2 else 3.5) * animation_rate
    rotation.x = lerpf(rotation.x, -0.92, delta * 4.5)
    position.y = 0.18 + sin(swim_phase * 1.4) * 0.045
    var arm_stroke := sin(swim_phase) * 0.62
    left_arm.rotation.x = lerpf(left_arm.rotation.x, -0.65 + arm_stroke, delta * 9.0)
    right_arm.rotation.x = lerpf(right_arm.rotation.x, -0.65 - arm_stroke, delta * 9.0)
    left_arm.rotation.z = lerpf(left_arm.rotation.z, -0.18, delta * 7.0)
    right_arm.rotation.z = lerpf(right_arm.rotation.z, 0.18, delta * 7.0)
    var kick := sin(swim_phase * 1.7) * 0.48
    left_leg.rotation.x = lerpf(left_leg.rotation.x, kick, delta * 8.0)
    right_leg.rotation.x = lerpf(right_leg.rotation.x, -kick, delta * 8.0)
    torso.rotation.x = lerpf(torso.rotation.x, 0.08, delta * 6.0)
    head.rotation.x = lerpf(head.rotation.x, -0.08, delta * 6.0)

func _build_character() -> void:
    var skin := _material(Color(0.72, 0.48, 0.32), 0.82)
    var shirt := _material(Color(0.16, 0.24, 0.20), 0.9)
    var pants := _material(Color(0.12, 0.15, 0.18), 0.95)
    var boots := _material(Color(0.075, 0.055, 0.04), 0.9)
    var hair := _material(Color(0.10, 0.075, 0.055), 0.95)
    var detail := _material(Color(0.82, 0.72, 0.55), 0.7)

    torso = _capsule("Torso", Vector3(0, 1.12, 0), 0.27, 0.72, shirt)
    _capsule("Neck", Vector3(0, 1.53, 0), 0.095, 0.20, skin)
    head = _sphere("Head", Vector3(0, 1.70, 0), Vector3(0.22, 0.26, 0.21), skin)
    _sphere("Hair", Vector3(0, 1.84, 0.015), Vector3(0.225, 0.12, 0.22), hair)
    _box("Belt", Vector3(0, 0.79, 0), Vector3(0.48, 0.09, 0.30), boots)
    _box("Chest strap", Vector3(0.13, 1.20, -0.012), Vector3(0.055, 0.55, 0.31), detail)

    left_arm = _pivot("LeftArm", Vector3(-0.34, 1.39, 0))
    _capsule("UpperArm", Vector3(0, -0.22, 0), 0.105, 0.46, shirt, left_arm)
    _capsule("LeftHand", Vector3(0, -0.49, 0), 0.085, 0.18, skin, left_arm)
    right_arm = _pivot("RightArm", Vector3(0.34, 1.39, 0))
    _capsule("UpperArm", Vector3(0, -0.22, 0), 0.105, 0.46, shirt, right_arm)
    _capsule("RightHand", Vector3(0, -0.49, 0), 0.085, 0.18, skin, right_arm)
    _build_hand_tools()

    left_leg = _pivot("LeftLeg", Vector3(-0.14, 0.77, 0))
    _capsule("Thigh", Vector3(0, -0.20, 0), 0.13, 0.43, pants, left_leg)
    _capsule("Shin", Vector3(0, -0.49, 0), 0.105, 0.38, pants, left_leg)
    _box("Boot", Vector3(0, -0.70, -0.055), Vector3(0.22, 0.14, 0.34), boots, left_leg)

    right_leg = _pivot("RightLeg", Vector3(0.14, 0.77, 0))
    _capsule("Thigh", Vector3(0, -0.20, 0), 0.13, 0.43, pants, right_leg)
    _capsule("Shin", Vector3(0, -0.49, 0), 0.105, 0.38, pants, right_leg)
    _box("Boot", Vector3(0, -0.70, -0.055), Vector3(0.22, 0.14, 0.34), boots, right_leg)

func _build_hand_tools() -> void:
    var wood_material := _material(Color(0.36, 0.22, 0.11), 0.78)
    var dark_material := _material(Color(0.12, 0.13, 0.14), 0.65)
    var metal_material := _material(Color(0.58, 0.62, 0.66), 0.32)

    fishing_rod_model = Node3D.new()
    fishing_rod_model.name = "FishingRodModel"
    fishing_rod_model.position = Vector3(0.0, -0.50, -0.10)
    fishing_rod_model.rotation.x = deg_to_rad(62.0)
    right_arm.add_child(fishing_rod_model)
    var rod_shaft := MeshInstance3D.new()
    var rod_mesh := CylinderMesh.new()
    rod_mesh.top_radius = 0.012
    rod_mesh.bottom_radius = 0.035
    rod_mesh.height = 1.25
    rod_shaft.mesh = rod_mesh
    rod_shaft.position.y = -0.53
    rod_shaft.material_override = wood_material
    fishing_rod_model.add_child(rod_shaft)
    var rod_grip := MeshInstance3D.new()
    var grip_mesh := CylinderMesh.new()
    grip_mesh.top_radius = 0.045
    grip_mesh.bottom_radius = 0.045
    grip_mesh.height = 0.28
    rod_grip.mesh = grip_mesh
    rod_grip.position.y = -0.98
    rod_grip.material_override = dark_material
    fishing_rod_model.add_child(rod_grip)
    var fishing_line := MeshInstance3D.new()
    var line_mesh := CylinderMesh.new()
    line_mesh.top_radius = 0.003
    line_mesh.bottom_radius = 0.003
    line_mesh.height = 0.42
    fishing_line.mesh = line_mesh
    fishing_line.position = Vector3(0.0, 0.16, -0.16)
    fishing_line.rotation.x = deg_to_rad(-24.0)
    fishing_line.material_override = metal_material
    fishing_rod_model.add_child(fishing_line)

    fish_spear_model = Node3D.new()
    fish_spear_model.name = "FishSpearModel"
    fish_spear_model.position = Vector3(0.0, -0.50, -0.10)
    fish_spear_model.rotation.x = deg_to_rad(70.0)
    right_arm.add_child(fish_spear_model)
    var spear_shaft := MeshInstance3D.new()
    var spear_mesh := CylinderMesh.new()
    spear_mesh.top_radius = 0.018
    spear_mesh.bottom_radius = 0.042
    spear_mesh.height = 1.42
    spear_shaft.mesh = spear_mesh
    spear_shaft.position.y = -0.58
    spear_shaft.material_override = wood_material
    fish_spear_model.add_child(spear_shaft)
    var spear_tip := MeshInstance3D.new()
    var tip_mesh := CylinderMesh.new()
    tip_mesh.top_radius = 0.0
    tip_mesh.bottom_radius = 0.075
    tip_mesh.height = 0.24
    spear_tip.mesh = tip_mesh
    spear_tip.position.y = 0.25
    spear_tip.material_override = metal_material
    fish_spear_model.add_child(spear_tip)
    hatchet_model = Node3D.new()
    hatchet_model.name = "HatchetModel"
    hatchet_model.position = Vector3(0.0, -0.49, -0.10)
    hatchet_model.rotation.x = deg_to_rad(55.0)
    right_arm.add_child(hatchet_model)
    var hatchet_handle := MeshInstance3D.new()
    var handle_mesh := CylinderMesh.new()
    handle_mesh.top_radius = 0.025
    handle_mesh.bottom_radius = 0.035
    handle_mesh.height = 0.62
    hatchet_handle.mesh = handle_mesh
    hatchet_handle.position.y = -0.28
    hatchet_handle.material_override = wood_material
    hatchet_model.add_child(hatchet_handle)
    var hatchet_head := MeshInstance3D.new()
    var head_mesh := BoxMesh.new()
    head_mesh.size = Vector3(0.28, 0.16, 0.09)
    hatchet_head.mesh = head_mesh
    hatchet_head.position = Vector3(0.0, 0.04, 0.0)
    hatchet_head.material_override = metal_material
    hatchet_model.add_child(hatchet_head)
    fishing_rod_model.visible = false
    fish_spear_model.visible = false
    hatchet_model.visible = false
    stowed_rod_model = _create_stowed_tool("StowedRod", 1.25, wood_material, dark_material)
    stowed_rod_model.position = Vector3(0.18, 1.12, 0.17)
    stowed_rod_model.rotation = Vector3(deg_to_rad(-18.0), deg_to_rad(0.0), deg_to_rad(-24.0))
    stowed_spear_model = _create_stowed_tool("StowedSpear", 1.42, wood_material, metal_material)
    stowed_spear_model.position = Vector3(-0.18, 1.10, 0.18)
    stowed_spear_model.rotation = Vector3(deg_to_rad(-12.0), deg_to_rad(0.0), deg_to_rad(20.0))
    stowed_rod_model.visible = false
    stowed_spear_model.visible = false

func _create_stowed_tool(node_name: String, length: float, shaft_material: Material, end_material: Material) -> Node3D:
    var holder := Node3D.new()
    holder.name = node_name
    add_child(holder)
    var shaft := MeshInstance3D.new()
    var shaft_mesh := CylinderMesh.new()
    shaft_mesh.top_radius = 0.014
    shaft_mesh.bottom_radius = 0.028
    shaft_mesh.height = length
    shaft.mesh = shaft_mesh
    shaft.position.y = -length * 0.5
    shaft.material_override = shaft_material
    holder.add_child(shaft)
    var end_piece := MeshInstance3D.new()
    var end_mesh := SphereMesh.new()
    end_mesh.radius = 0.045
    end_mesh.height = 0.09
    end_piece.mesh = end_mesh
    end_piece.position.y = length * 0.5
    end_piece.material_override = end_material
    holder.add_child(end_piece)
    return holder

func _apply_carry_pose(delta: float, has_rod: bool, has_spear: bool, moving: bool, phase: float, airborne: bool, sprinting: bool) -> void:
    if not has_rod and not has_spear:
        return

    var carry_bob := sin(phase * 2.0) * (0.045 if sprinting else 0.025) if moving else 0.0
    var jump_adjust := -0.12 if airborne else 0.0
    var blend := 1.0 - exp(-delta * (13.0 if sprinting or airborne else 9.0))
    if has_rod:
        # The left hand supports the middle of the rod while the right hand holds its grip.
        left_arm.rotation.x = lerp_angle(left_arm.rotation.x, -0.72 + carry_bob + jump_adjust, blend)
        left_arm.rotation.z = lerp_angle(left_arm.rotation.z, 0.48, blend)
        right_arm.rotation.x = lerp_angle(right_arm.rotation.x, -0.42 + carry_bob + jump_adjust, blend)
        right_arm.rotation.z = lerp_angle(right_arm.rotation.z, -0.12, blend)
        torso.rotation.x = lerp_angle(torso.rotation.x, -0.035 + (-0.10 if airborne else 0.0), blend * 0.7)
    elif has_spear:
        # Both arms brace the spear in front of the body while moving.
        left_arm.rotation.x = lerp_angle(left_arm.rotation.x, -0.92 + carry_bob + jump_adjust, blend)
        left_arm.rotation.z = lerp_angle(left_arm.rotation.z, 0.38, blend)
        right_arm.rotation.x = lerp_angle(right_arm.rotation.x, -0.78 + carry_bob + jump_adjust, blend)
        right_arm.rotation.z = lerp_angle(right_arm.rotation.z, -0.16, blend)
        torso.rotation.x = lerp_angle(torso.rotation.x, -0.07 + (-0.10 if airborne else 0.0), blend * 0.7)

func _material(color: Color, roughness: float) -> StandardMaterial3D:
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    material.roughness = roughness
    return material

func _pivot(node_name: String, at: Vector3) -> Node3D:
    var pivot := Node3D.new()
    pivot.name = node_name
    pivot.position = at
    add_child(pivot)
    return pivot

func _capsule(node_name: String, at: Vector3, radius: float, height: float, material: Material, parent: Node3D = null) -> MeshInstance3D:
    var target_parent: Node3D = self if parent == null else parent
    var mesh_instance := MeshInstance3D.new()
    mesh_instance.name = node_name
    var capsule := CapsuleMesh.new()
    capsule.radius = radius
    capsule.height = height
    mesh_instance.mesh = capsule
    mesh_instance.material_override = material
    mesh_instance.position = at
    target_parent.add_child(mesh_instance)
    return mesh_instance

func _sphere(node_name: String, at: Vector3, dimensions: Vector3, material: Material) -> MeshInstance3D:
    var mesh_instance := MeshInstance3D.new()
    mesh_instance.name = node_name
    var sphere := SphereMesh.new()
    sphere.radius = 0.5
    sphere.height = 1.0
    mesh_instance.mesh = sphere
    mesh_instance.scale = dimensions * 2.0
    mesh_instance.material_override = material
    mesh_instance.position = at
    add_child(mesh_instance)
    return mesh_instance

func _box(node_name: String, at: Vector3, dimensions: Vector3, material: Material, parent: Node3D = null) -> MeshInstance3D:
    var target_parent: Node3D = self if parent == null else parent
    var mesh_instance := MeshInstance3D.new()
    mesh_instance.name = node_name
    var box_mesh := BoxMesh.new()
    box_mesh.size = dimensions
    mesh_instance.mesh = box_mesh
    mesh_instance.material_override = material
    mesh_instance.position = at
    target_parent.add_child(mesh_instance)
    return mesh_instance
