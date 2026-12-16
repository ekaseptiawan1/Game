extends CharacterBody3D

@export var walk_speed: float = 5.0
@export var sprint_speed: float = 8.0
@export var jump_velocity: float = 4.5
@export var mouse_sensitivity: float = 0.0025
@export var look_sensitivity_touch: float = 0.004
@export var hunger_drain_rate: float = 0.12
@export var starvation_damage_rate: float = 3.0
@export var health_regen_rate: float = 1.5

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
var mobile_dive_active := false
var is_swimming := false
var stamina := 100.0
var oxygen := 100.0
var is_fully_submerged := false
var oxygen_warning_timer := 0.0
const WATER_LEVEL := -1.7
const ISLAND_EDGE_RADIUS := 30.2
const MAX_DIVE_DEPTH := 12.0
const PLAYER_HEAD_HEIGHT := 2.0
const OXYGEN_DRAIN_RATE := 3.4
const OXYGEN_REFILL_RATE := 22.0
var wood := 0
var stone := 0
var food := 0
var has_hatchet := false
var has_fishing_rod := false
var has_fish_spear := false
var health := 100.0
var hunger := 100.0
var respawn_countdown := -1.0
var spawn_position := Vector3.ZERO
var last_hunger_warning := -1.0
var building_system: Node3D
var active_chest: Node
var dismantle_mode := false
const SAVE_PATH_FORMAT := "user://save_slot_%d.json"
var active_save_slot := 1
var world_name := "Pulau Baru"
var total_playtime_seconds := 0.0
var session_start_msec := 0
var grass_footstep_audio: AudioStreamPlayer
var sand_footstep_audio: AudioStreamPlayer
var swim_bubble_particles: CPUParticles3D
var footstep_timer := 0.0
var footstep_rng := RandomNumberGenerator.new()
var combat_cooldown := 0.0
var dodge_cooldown := 0.0
var is_dodging := false
var dodge_time := 0.0
var dodge_direction := Vector3.ZERO

func _ready() -> void:
    add_to_group("player")
    spawn_position = global_position
    session_start_msec = Time.get_ticks_msec()
    _create_footstep_audio()
    _create_swim_bubbles()
    Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
    mobile_controls.connect("movement_changed", _on_mobile_movement_changed)
    mobile_controls.connect("look_changed", _on_mobile_look_changed)
    mobile_controls.connect("jump_requested", _on_mobile_jump_requested)
    mobile_controls.connect("dive_changed", _on_mobile_dive_changed)
    mobile_controls.connect("sprint_changed", _on_mobile_sprint_changed)
    mobile_controls.connect("camera_toggle_requested", _on_camera_toggle_requested)
    mobile_controls.connect("interact_requested", _gather_target)
    mobile_controls.connect("craft_requested", _craft_hatchet)
    mobile_controls.connect("inventory_requested", _toggle_inventory)
    mobile_controls.connect("attack_requested", _attack_target)
    mobile_controls.connect("dodge_requested", _dodge)
    survival_hud.connect("craft_requested", _craft_hatchet)
    survival_hud.connect("fishing_rod_requested", _craft_fishing_rod)
    survival_hud.connect("fish_spear_requested", _craft_fish_spear)
    survival_hud.connect("eat_requested", _eat_food)
    survival_hud.connect("build_selected", _select_building)
    survival_hud.connect("place_build_requested", _place_building)
    survival_hud.connect("chest_deposit_requested", _deposit_to_chest)
    survival_hud.connect("chest_withdraw_requested", _withdraw_from_chest)
    survival_hud.connect("chest_close_requested", _close_chest)
    survival_hud.connect("dismantle_toggle_requested", _toggle_dismantle_mode)
    survival_hud.connect("save_requested", _save_game)
    survival_hud.connect("load_requested", _load_game)
    survival_hud.connect("slot_selected", _select_save_slot)
    survival_hud.connect("world_name_changed", _set_world_name)
    survival_hud.connect("new_world_requested", _start_new_world)
    survival_hud.connect("delete_world_requested", _delete_active_world)
    building_system = Node3D.new()
    building_system.set_script(load("res://scripts/building_system.gd"))
    get_tree().current_scene.add_child(building_system)
    building_system.call("set_player", self)
    _update_inventory()
    _update_survival_hud()
    _apply_camera_mode()
    _refresh_active_slot_info()
    call_deferred("_load_game")

func _process(delta: float) -> void:
    if respawn_countdown >= 0.0:
        respawn_countdown -= delta
        if respawn_countdown <= 0.0:
            _respawn_player()
        return

    combat_cooldown = maxf(0.0, combat_cooldown - delta)
    dodge_cooldown = maxf(0.0, dodge_cooldown - delta)
    if is_dodging:
        dodge_time = maxf(0.0, dodge_time - delta)
        if dodge_time <= 0.0:
            is_dodging = false
    hunger = maxf(0.0, hunger - hunger_drain_rate * delta)
    if hunger <= 0.0:
        health = maxf(0.0, health - starvation_damage_rate * delta)
        if last_hunger_warning < 0.0:
            survival_hud.call("set_message", "Kelaparan! Cari buah liar secepatnya.")
            last_hunger_warning = 0.0
    else:
        last_hunger_warning = -1.0
        if hunger >= 60.0 and health < 100.0:
            health = minf(100.0, health + health_regen_rate * delta)

    if hunger > 0.0 and hunger <= 20.0 and int(Time.get_ticks_msec() / 4000.0) != int((Time.get_ticks_msec() - int(delta * 1000.0)) / 4000.0):
        survival_hud.call("set_message", "Lapar! Gerakanmu menjadi lebih lambat.")
    if health <= 0.0:
        respawn_countdown = 3.0
        velocity = Vector3.ZERO
        survival_hud.call("set_message", "Kondisi kritis! Kembali ke area awal...")
    _update_survival_hud()
    survival_hud.call("set_stamina", stamina, is_swimming)

func _unhandled_input(event: InputEvent) -> void:
    if event is InputEventKey and event.pressed and not event.echo:
        if event.keycode == KEY_V:
            _on_camera_toggle_requested()
        elif event.keycode == KEY_E:
            _gather_target()
        elif event.keycode == KEY_C:
            _craft_hatchet()
        elif event.keycode == KEY_R:
            _craft_fishing_rod()
        elif event.keycode == KEY_P:
            _craft_fish_spear()
        elif event.keycode == KEY_I or event.keycode == KEY_TAB:
            _toggle_inventory()
        elif event.keycode == KEY_F:
            _eat_food()
        elif event.keycode == KEY_B:
            survival_hud.call("toggle_build_menu")
        elif event.keycode == KEY_G:
            _place_building()
        elif event.keycode == KEY_X:
            _toggle_dismantle_mode()
        elif event.keycode == KEY_F5:
            _save_game()
        elif event.keycode == KEY_F9:
            _load_game()
        elif event.keycode == KEY_Q:
            _dodge()
    if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
        _attack_target()
        elif event.keycode == KEY_ESCAPE:
            Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
    if event is InputEventKey and event.keycode == KEY_CTRL:
        mobile_dive_active = event.pressed
    if event is InputEventMouseButton and event.pressed:
        Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
    if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
        _rotate_camera(event.relative * mouse_sensitivity)

func _physics_process(delta: float) -> void:
    if respawn_countdown >= 0.0:
        velocity = Vector3.ZERO
        return
    if is_dodging:
        velocity.x = dodge_direction.x * 9.0
        velocity.z = dodge_direction.z * 9.0
        if not is_swimming and not is_on_floor():
            velocity.y -= gravity * delta
        move_and_slide()
        return

    var distance_from_center := Vector2(global_position.x, global_position.z).length()
    if not is_swimming and distance_from_center > ISLAND_EDGE_RADIUS and global_position.y < WATER_LEVEL + 0.05:
        is_swimming = true
        survival_hud.call("set_message", "Kamu masuk ke laut. LOMPAT untuk berenang ke atas, tahan CTRL/SELAM untuk menyelam.")
    elif is_swimming and distance_from_center <= ISLAND_EDGE_RADIUS:
        is_swimming = false
        mobile_dive_active = false
        survival_hud.call("set_message", "Kamu kembali ke daratan.")

    var sprint_requested := mobile_sprint or Input.is_key_pressed(KEY_SHIFT)
    var dive_requested := mobile_dive_active or Input.is_key_pressed(KEY_CTRL)
    var swim_up_requested := Input.is_key_pressed(KEY_SPACE) or mobile_jump_requested
    mobile_jump_requested = false

    is_fully_submerged = is_swimming and global_position.y < WATER_LEVEL - PLAYER_HEAD_HEIGHT
    if is_fully_submerged:
        oxygen = maxf(0.0, oxygen - OXYGEN_DRAIN_RATE * delta)
        if oxygen <= 0.0:
            health = maxf(0.0, health - 6.0 * delta)
            velocity.y = maxf(velocity.y, 1.8)
            if oxygen_warning_timer <= 0.0:
                survival_hud.call("set_message", "Oksigen habis! Segera naik ke permukaan.")
                oxygen_warning_timer = 2.5
    else:
        oxygen = minf(100.0, oxygen + OXYGEN_REFILL_RATE * delta)
    oxygen_warning_timer = maxf(0.0, oxygen_warning_timer - delta)

    if is_swimming:
        var swim_speed := 2.7
        if sprint_requested and stamina > 0.0:
            swim_speed = 4.0
        if hunger <= 20.0:
            swim_speed *= 0.75
        if stamina <= 0.0:
            swim_speed *= 0.65
        if dive_requested and stamina > 0.0 and oxygen > 0.0:
            velocity.y = -2.4
        elif swim_up_requested and stamina > 0.0:
            velocity.y = 2.8
        else:
            var float_height := WATER_LEVEL - 1.15
            var vertical_error := float_height - global_position.y
            velocity.y = move_toward(velocity.y, clampf(vertical_error * 2.2, -1.2, 1.2), delta * 3.5)
        var input_vector := Vector2.ZERO
        input_vector.y -= float(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP))
        input_vector.y += float(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN))
        input_vector.x -= float(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT))
        input_vector.x += float(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT))
        input_vector = (input_vector + mobile_move).limit_length(1.0)
        var swim_direction := (transform.basis * Vector3(input_vector.x, 0.0, input_vector.y)).normalized()
        velocity.x = swim_direction.x * swim_speed
        velocity.z = swim_direction.z * swim_speed
        var stamina_cost := 7.0 if dive_requested else (5.0 if sprint_requested else 2.5)
        stamina = maxf(0.0, stamina - stamina_cost * delta)
        move_and_slide()
        var minimum_y := WATER_LEVEL - MAX_DIVE_DEPTH - PLAYER_HEAD_HEIGHT
        if global_position.y < minimum_y:
            global_position.y = minimum_y
            velocity.y = maxf(velocity.y, 0.0)
        _update_swim_bubbles()
        _update_swimming_hud()
        return

    if not is_on_floor():
        velocity.y -= gravity * delta
    if swim_up_requested and is_on_floor():
        velocity.y = jump_velocity
    var input_vector := Vector2.ZERO
    input_vector.y -= float(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP))
    input_vector.y += float(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN))
    input_vector.x -= float(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT))
    input_vector.x += float(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT))
    input_vector = (input_vector + mobile_move).limit_length(1.0)
    var direction := (transform.basis * Vector3(input_vector.x, 0.0, input_vector.y)).normalized()
    var speed := sprint_speed if sprint_requested and stamina > 0.0 else walk_speed
    if hunger <= 20.0:
        speed *= 0.65
    if direction.length_squared() > 0.001:
        velocity.x = direction.x * speed
        velocity.z = direction.z * speed
    else:
        velocity.x = move_toward(velocity.x, 0.0, walk_speed * 5.0 * delta)
        velocity.z = move_toward(velocity.z, 0.0, walk_speed * 5.0 * delta)
    if sprint_requested and direction.length_squared() > 0.001 and stamina > 0.0:
        stamina = maxf(0.0, stamina - 12.0 * delta)
    else:
        stamina = minf(100.0, stamina + 9.0 * delta)
    move_and_slide()
    _update_swim_bubbles()
    _update_footsteps(delta, direction, speed)
    _update_swimming_hud()

func _create_swim_bubbles() -> void:
    swim_bubble_particles = CPUParticles3D.new()
    swim_bubble_particles.name = "SwimBubbles"
    swim_bubble_particles.amount = 24
    swim_bubble_particles.lifetime = 1.25
    swim_bubble_particles.emitting = false
    swim_bubble_particles.local_coords = true
    swim_bubble_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
    swim_bubble_particles.emission_box_extents = Vector3(0.28, 0.18, 0.28)
    swim_bubble_particles.direction = Vector3(0.0, 1.0, 0.0)
    swim_bubble_particles.spread = 24.0
    swim_bubble_particles.gravity = Vector3(0.0, 0.28, 0.0)
    swim_bubble_particles.initial_velocity_min = 0.35
    swim_bubble_particles.initial_velocity_max = 0.9
    swim_bubble_particles.scale_amount_min = 0.55
    swim_bubble_particles.scale_amount_max = 1.15
    var bubble_mesh := SphereMesh.new()
    bubble_mesh.radius = 0.045
    bubble_mesh.height = 0.09
    swim_bubble_particles.mesh = bubble_mesh
    var bubble_material := StandardMaterial3D.new()
    bubble_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    bubble_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    bubble_material.albedo_color = Color(0.72, 0.92, 1.0, 0.62)
    bubble_material.roughness = 0.12
    swim_bubble_particles.material_override = bubble_material
    swim_bubble_particles.position = Vector3(0.0, 0.42, 0.0)
    add_child(swim_bubble_particles)

func _update_swim_bubbles() -> void:
    if swim_bubble_particles != null:
        swim_bubble_particles.emitting = is_swimming

func _update_swimming_hud() -> void:
    survival_hud.call("set_stamina", stamina, is_swimming)
    survival_hud.call("set_oxygen", oxygen, is_fully_submerged, maxf(0.0, WATER_LEVEL - (global_position.y + PLAYER_HEAD_HEIGHT)))

func _create_footstep_audio() -> void:
    footstep_rng.randomize()
    grass_footstep_audio = AudioStreamPlayer.new()
    grass_footstep_audio.name = "GrassFootsteps"
    grass_footstep_audio.stream = _make_footstep_stream("grass")
    grass_footstep_audio.volume_db = -8.0
    add_child(grass_footstep_audio)

    sand_footstep_audio = AudioStreamPlayer.new()
    sand_footstep_audio.name = "SandFootsteps"
    sand_footstep_audio.stream = _make_footstep_stream("sand")
    sand_footstep_audio.volume_db = -8.0
    add_child(sand_footstep_audio)

func _make_footstep_stream(surface: String) -> AudioStreamWAV:
    var sample_rate := 22050
    var frame_count := int(sample_rate * 0.16)
    var bytes := PackedByteArray()
    bytes.resize(frame_count * 2)
    var low_component := 0.0
    for index in range(frame_count):
        var progress := float(index) / float(frame_count)
        var envelope := pow(1.0 - progress, 3.0)
        var noise := footstep_rng.randf_range(-1.0, 1.0)
        var filter_amount := 0.16 if surface == "grass" else 0.72
        low_component = lerpf(low_component, noise, filter_amount)
        var thump := sin(progress * PI * (6.0 if surface == "grass" else 10.0)) * (0.24 if surface == "grass" else 0.08)
        var noise_mix := 0.32 if surface == "grass" else 0.78
        var sample := clampf((noise * noise_mix + low_component * (1.0 - noise_mix) + thump) * envelope * 0.48, -1.0, 1.0)
        bytes.encode_s16(index * 2, int(sample * 32767.0))
    var stream := AudioStreamWAV.new()
    stream.format = AudioStreamWAV.FORMAT_16_BITS
    stream.mix_rate = sample_rate
    stream.stereo = false
    stream.data = bytes
    return stream

func _update_footsteps(delta: float, direction: Vector3, speed: float) -> void:
    if not is_on_floor() or direction.length_squared() <= 0.001 or Vector2(velocity.x, velocity.z).length() < 0.7:
        footstep_timer = 0.0
        return
    footstep_timer -= delta
    if footstep_timer <= 0.0:
        var distance_from_center := Vector2(global_position.x, global_position.z).length()
        var on_sand := distance_from_center >= 24.0
        var active_audio := sand_footstep_audio if on_sand else grass_footstep_audio
        if active_audio != null:
            active_audio.pitch_scale = footstep_rng.randf_range(0.92, 1.08)
            active_audio.play()
        footstep_timer = 0.34 if speed > walk_speed + 0.5 else 0.48

func _gather_target() -> void:
    var center := camera.get_viewport().get_visible_rect().size * 0.5
    var origin := camera.project_ray_origin(center)
    var endpoint := origin + camera.project_ray_normal(center) * 9.0
    var query := PhysicsRayQueryParameters3D.create(origin, endpoint)
    query.collide_with_areas = true
    query.exclude = [get_rid()]
    var hit := get_world_3d().direct_space_state.intersect_ray(query)
    if hit.is_empty():
        survival_hud.call("set_message", "Tidak ada objek yang bisa dikumpulkan di depanmu.")
        return
    var target := hit.get("collider") as Node
    if target == null:
        return
    if target.is_in_group("base_buildings") and dismantle_mode:
        var refund: Dictionary = building_system.call("dismantle_piece", target)
        if refund.is_empty():
            survival_hud.call("set_message", "Bangunan ini tidak bisa dibongkar.")
            return
        wood += int(refund.get("wood", 0))
        stone += int(refund.get("stone", 0))
        wood += int(refund.get("stored_wood", 0))
        stone += int(refund.get("stored_stone", 0))
        food += int(refund.get("stored_food", 0))
        _update_inventory()
        active_chest = null
        survival_hud.call("close_chest")
        survival_hud.call("set_message", "Bangunan dibongkar. Bahan dan isi peti dikembalikan.")
        return
    if target.is_in_group("catchable_fish"):
        _catch_fish(target)
        return
    if target.is_in_group("storage_chests"):
        active_chest = target
        character_visual.call("play_tool_action", "chest_open")
        building_system.call("set_chest_open", active_chest, true)
        _refresh_chest_panel()
        survival_hud.call("open_chest")
        return
    if not target.is_in_group("harvestable"):
        survival_hud.call("set_message", "Tidak ada objek yang bisa dikumpulkan di depanmu.")
        return
    var multiplier := 2 if has_hatchet and str(target.get("resource_type")) != "food" else 1
    var gathered: Dictionary = target.call("harvest", multiplier)
    if gathered.is_empty():
        return
    var amount := int(gathered.get("amount", 0))
    var kind := str(gathered.get("type", ""))
    if kind == "wood":
        character_visual.call("play_tool_action", "chop")
        wood += amount
    elif kind == "stone":
        character_visual.call("play_tool_action", "mine")
        stone += amount
    elif kind == "food":
        character_visual.call("play_tool_action", "gather")
        food += amount
    _update_inventory()
    survival_hud.call("set_message", "Mendapatkan %d %s." % [amount, str(gathered.get("name", kind))])

func _attack_target() -> void:
    if combat_cooldown > 0.0 or is_swimming:
        return
    if not has_hatchet and not has_fish_spear:
        survival_hud.call("set_message", "Buat alat pengumpul atau tombak ikan untuk bertarung.")
        return
    combat_cooldown = 0.72
    var center := camera.get_viewport().get_visible_rect().size * 0.5
    var origin := camera.project_ray_origin(center)
    var endpoint := origin + camera.project_ray_normal(center) * 3.2
    var query := PhysicsRayQueryParameters3D.create(origin, endpoint)
    query.collide_with_areas = true
    query.exclude = [get_rid()]
    var hit := get_world_3d().direct_space_state.intersect_ray(query)
    if hit.is_empty():
        character_visual.call("play_tool_action", "attack_spear" if has_fish_spear and not has_hatchet else "attack_hatchet")
        survival_hud.call("set_message", "Serangan tidak mengenai sasaran.")
        return
    var target := hit.get("collider") as Node
    if target != null and target.is_in_group("wildlife"):
        var animal := target.get_parent()
        var damage := 34.0 if has_fish_spear else 24.0
        var attack_name := "attack_spear" if has_fish_spear and not has_hatchet else "attack_hatchet"
        character_visual.call("play_tool_action", attack_name)
        var direction := (animal.global_position - global_position).normalized()
        if animal.has_method("receive_hit"):
            animal.call("receive_hit", damage, direction)
        survival_hud.call("set_message", "Serangan berhasil! Daya serang: %d." % int(damage))
    else:
        survival_hud.call("set_message", "Tidak ada satwa liar dalam jangkauan.")

func _dodge() -> void:
    if dodge_cooldown > 0.0 or is_swimming or stamina < 18.0:
        survival_hud.call("set_message", "Menghindar belum siap atau stamina tidak cukup.")
        return
    var input_direction := Vector3(mobile_move.x, 0.0, mobile_move.y)
    if input_direction.length_squared() < 0.01:
        input_direction = -global_transform.basis.z
    else:
        input_direction = (global_transform.basis * input_direction).normalized()
    dodge_direction = input_direction.normalized()
    dodge_cooldown = 1.15
    dodge_time = 0.28
    is_dodging = true
    stamina = maxf(0.0, stamina - 18.0)
    character_visual.call("play_tool_action", "dodge")
    survival_hud.call("set_message", "Menghindar!")

func take_damage(amount: float) -> void:
    if is_dodging or respawn_countdown >= 0.0:
        return
    health = maxf(0.0, health - maxf(0.0, amount))
    character_visual.call("play_tool_action", "hit")
    survival_hud.call("set_message", "Kamu terkena serangan! -%d HP." % int(amount))
    _update_survival_hud()

func _catch_fish(target: Node) -> void:
    if is_swimming:
        if not has_fish_spear:
            survival_hud.call("set_message", "Buat tombak ikan terlebih dahulu untuk menangkap ikan di bawah air.")
            return
        survival_hud.call("set_message", "Ikan berhasil ditangkap! +1 makanan.")
        character_visual.call("play_tool_action", "fish_spear")
    else:
        if not has_fishing_rod:
            survival_hud.call("set_message", "Buat joran terlebih dahulu untuk memancing dari tepi pantai.")
            return
        survival_hud.call("set_message", "Umpan disambar! Kamu mendapatkan 1 ikan.")
        character_visual.call("play_tool_action", "fish_cast")
    food += 1
    _spawn_fish_catch_effect(target.global_position)
    var fish_school := target.get_parent()
    if fish_school != null and fish_school.has_method("schedule_fish_respawn"):
        fish_school.call("schedule_fish_respawn", target)
    else:
        target.queue_free()
    _update_inventory()

func _spawn_fish_catch_effect(world_position: Vector3) -> void:
    var sparkle := CPUParticles3D.new()
    sparkle.name = "FishCatchSparkle"
    sparkle.amount = 18
    sparkle.lifetime = 0.65
    sparkle.one_shot = true
    sparkle.explosiveness = 1.0
    sparkle.emitting = true
    sparkle.position = world_position
    var particle_mesh := SphereMesh.new()
    particle_mesh.radius = 0.045
    particle_mesh.height = 0.09
    sparkle.mesh = particle_mesh
    sparkle.direction = Vector3(0.0, 1.0, 0.0)
    sparkle.spread = 65.0
    sparkle.initial_velocity_min = 1.0
    sparkle.initial_velocity_max = 2.2
    sparkle.gravity = Vector3(0.0, -1.5, 0.0)
    get_tree().current_scene.add_child(sparkle)
    get_tree().create_timer(0.9).timeout.connect(sparkle.queue_free)
    var catch_label := Label3D.new()
    catch_label.text = "+1 IKAN"
    catch_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    catch_label.font_size = 42
    catch_label.modulate = Color(1.0, 0.92, 0.58, 1.0)
    catch_label.position = world_position + Vector3(0.0, 0.8, 0.0)
    get_tree().current_scene.add_child(catch_label)
    var catch_tween := get_tree().create_tween()
    catch_tween.set_parallel(true)
    catch_tween.tween_property(catch_label, "position:y", catch_label.position.y + 1.1, 0.8)
    catch_tween.tween_property(catch_label, "modulate:a", 0.0, 0.8)
    catch_tween.chain().tween_callback(catch_label.queue_free)

func _craft_fishing_rod() -> void:
    if has_fishing_rod:
        survival_hud.call("set_message", "Joran sudah tersedia.")
        return
    if wood < 4:
        survival_hud.call("set_message", "Butuh 4 kayu untuk membuat joran.")
        return
    wood -= 4
    has_fishing_rod = true
    _update_inventory()
    survival_hud.call("set_message", "Joran dibuat. Arahkan kamera ke ikan dari tepi pantai, lalu tekan AMBIL/E.")

func _craft_fish_spear() -> void:
    if has_fish_spear:
        survival_hud.call("set_message", "Tombak ikan sudah tersedia.")
        return
    if wood < 2 or stone < 3:
        survival_hud.call("set_message", "Butuh 2 kayu dan 3 batu untuk membuat tombak ikan.")
        return
    wood -= 2
    stone -= 3
    has_fish_spear = true
    _update_inventory()
    survival_hud.call("set_message", "Tombak ikan dibuat. Gunakan saat menyelam dan arahkan ke ikan.")

func _eat_food() -> void:
    if food <= 0:
        survival_hud.call("set_message", "Tidak ada buah. Cari semak buah liar.")
        return
    if hunger >= 100.0:
        survival_hud.call("set_message", "Kamu belum lapar.")
        return
    food -= 1
    hunger = minf(100.0, hunger + 30.0)
    _update_inventory()
    _update_survival_hud()
    survival_hud.call("set_message", "Kamu makan 1 buah. Rasa lapar berkurang.")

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
    survival_hud.call("set_message", "Alat pengumpul dibuat! Hasil kayu dan batu menjadi 2x.")

func _toggle_dismantle_mode() -> void:
    dismantle_mode = not dismantle_mode
    survival_hud.call("set_dismantle_mode", dismantle_mode)
    survival_hud.call("set_message", "Mode bongkar aktif: arahkan ke bangunan dan tekan AMBIL/E." if dismantle_mode else "Mode bongkar dinonaktifkan.")

func _refresh_chest_panel() -> void:
    if active_chest == null or not is_instance_valid(active_chest):
        return
    survival_hud.call("set_chest_inventory",
        int(active_chest.get_meta("stored_wood", 0)),
        int(active_chest.get_meta("stored_stone", 0)),
        int(active_chest.get_meta("stored_food", 0)),
        wood, stone, food
    )

func _deposit_to_chest() -> void:
    if active_chest == null or not is_instance_valid(active_chest):
        return
    character_visual.call("play_tool_action", "store")
    active_chest.set_meta("stored_wood", int(active_chest.get_meta("stored_wood", 0)) + wood)
    active_chest.set_meta("stored_stone", int(active_chest.get_meta("stored_stone", 0)) + stone)
    active_chest.set_meta("stored_food", int(active_chest.get_meta("stored_food", 0)) + food)
    wood = 0
    stone = 0
    food = 0
    _update_inventory()
    _refresh_chest_panel()
    survival_hud.call("set_message", "Semua bahan dan makanan disimpan di peti.")

func _withdraw_from_chest() -> void:
    if active_chest == null or not is_instance_valid(active_chest):
        return
    character_visual.call("play_tool_action", "carry")
    wood += int(active_chest.get_meta("stored_wood", 0))
    stone += int(active_chest.get_meta("stored_stone", 0))
    food += int(active_chest.get_meta("stored_food", 0))
    active_chest.set_meta("stored_wood", 0)
    active_chest.set_meta("stored_stone", 0)
    active_chest.set_meta("stored_food", 0)
    _update_inventory()
    _refresh_chest_panel()
    survival_hud.call("set_message", "Semua isi peti dipindahkan ke inventaris.")

func _close_chest() -> void:
    if active_chest != null and is_instance_valid(active_chest):
        character_visual.call("play_tool_action", "chest_close")
        building_system.call("set_chest_open", active_chest, false)
    active_chest = null
    survival_hud.call("close_chest")

func _select_building(piece_name: String) -> void:
    building_system.call("select_piece", piece_name)
    survival_hud.call("set_message", "Mode bangun: %s. Tekan G atau PASANG." % piece_name)

func _place_building() -> void:
    var selected_name := str(building_system.get("selected_piece"))
    var placed := bool(building_system.call("place_selected"))
    if placed:
        character_visual.call("play_tool_action", "campfire" if selected_name == "Api unggun" else "build")

func _update_inventory() -> void:
    survival_hud.call("set_inventory", wood, stone, food, has_hatchet, has_fishing_rod, has_fish_spear)

func _update_survival_hud() -> void:
    survival_hud.call("set_survival", health, hunger)

func _respawn_player() -> void:
    global_position = spawn_position
    velocity = Vector3.ZERO
    is_swimming = false
    stamina = 100.0
    oxygen = 100.0
    is_fully_submerged = false
    health = 60.0
    hunger = 40.0
    respawn_countdown = -1.0
    last_hunger_warning = -1.0
    _update_survival_hud()
    survival_hud.call("set_message", "Kamu kembali ke area awal. Cari makanan dan jaga kesehatan.")

func _toggle_inventory() -> void:
    survival_hud.call("toggle_inventory")

func _rotate_camera(relative_motion: Vector2) -> void:
    rotate_y(-relative_motion.x)
    camera_pivot.rotation.x = clampf(camera_pivot.rotation.x - relative_motion.y, deg_to_rad(-75.0), deg_to_rad(75.0))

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

func _on_mobile_dive_changed(active: bool) -> void:
    mobile_dive_active = active

func _on_mobile_sprint_changed(active: bool) -> void:
    mobile_sprint = active

func _on_camera_toggle_requested() -> void:
    first_person = not first_person
    _apply_camera_mode()

func _notification(what: int) -> void:
    if what == NOTIFICATION_WM_CLOSE_REQUEST:
        _save_game()

func _save_game() -> void:
    if building_system == null:
        return
    var buildings: Array[Dictionary] = []
    for piece in get_tree().get_nodes_in_group("base_buildings"):
        if not is_instance_valid(piece):
            continue
        buildings.append({
            "type": str(piece.get_meta("piece_type", "")),
            "position": [piece.global_position.x, piece.global_position.y, piece.global_position.z],
            "rotation": [piece.rotation.x, piece.rotation.y, piece.rotation.z],
            "stored_wood": int(piece.get_meta("stored_wood", 0)),
            "stored_stone": int(piece.get_meta("stored_stone", 0)),
            "stored_food": int(piece.get_meta("stored_food", 0))
        })
    total_playtime_seconds += float(Time.get_ticks_msec() - session_start_msec) / 1000.0
    session_start_msec = Time.get_ticks_msec()
    var save_data := {
        "version": 2,
        "world_name": world_name,
        "saved_at": Time.get_datetime_string_from_system(),
        "playtime_seconds": total_playtime_seconds,
        "player": {
            "position": [global_position.x, global_position.y, global_position.z],
            "rotation": [rotation.x, rotation.y, rotation.z],
            "health": health, "hunger": hunger,
            "wood": wood, "stone": stone, "food": food,
            "has_hatchet": has_hatchet,
            "has_fishing_rod": has_fishing_rod,
            "has_fish_spear": has_fish_spear,
            "oxygen": oxygen
        },
        "buildings": buildings
    }
    var save_path := SAVE_PATH_FORMAT % active_save_slot
    var file := FileAccess.open(save_path, FileAccess.WRITE)
    if file == null:
        survival_hud.call("set_message", "Gagal membuka berkas penyimpanan.")
        return
    file.store_string(JSON.stringify(save_data))
    file.close()
    survival_hud.call("set_world_details", world_name, save_data["saved_at"], total_playtime_seconds, active_save_slot)
    survival_hud.call("set_message", "Dunia \"%s\" berhasil disimpan di slot %d." % [world_name, active_save_slot])

func _load_game() -> void:
    var save_path := SAVE_PATH_FORMAT % active_save_slot
    if not FileAccess.file_exists(save_path):
        survival_hud.call("set_message", "Slot %d masih kosong. Mulai dunia baru atau pilih slot lain." % active_save_slot)
        return
    var file := FileAccess.open(save_path, FileAccess.READ)
    if file == null:
        survival_hud.call("set_message", "Berkas save tidak bisa dibaca.")
        return
    var parsed: Variant = JSON.parse_string(file.get_as_text())
    file.close()
    if typeof(parsed) != TYPE_DICTIONARY or not parsed.has("player"):
        survival_hud.call("set_message", "Data save rusak atau tidak dikenal.")
        return
    world_name = str(parsed.get("world_name", "Pulau Lama"))
    total_playtime_seconds = maxf(0.0, float(parsed.get("playtime_seconds", 0.0)))
    session_start_msec = Time.get_ticks_msec()
    var player_data: Dictionary = parsed["player"]
    var pos: Array = player_data.get("position", [0.0, 0.1, 0.0])
    if pos.size() >= 3:
        global_position = Vector3(float(pos[0]), float(pos[1]), float(pos[2]))
    var rot: Array = player_data.get("rotation", [0.0, 0.0, 0.0])
    if rot.size() >= 3:
        rotation = Vector3(float(rot[0]), float(rot[1]), float(rot[2]))
    health = clampf(float(player_data.get("health", 100.0)), 0.0, 100.0)
    hunger = clampf(float(player_data.get("hunger", 100.0)), 0.0, 100.0)
    wood = maxi(0, int(player_data.get("wood", 0)))
    stone = maxi(0, int(player_data.get("stone", 0)))
    food = maxi(0, int(player_data.get("food", 0)))
    has_hatchet = bool(player_data.get("has_hatchet", false))
    has_fishing_rod = bool(player_data.get("has_fishing_rod", false))
    has_fish_spear = bool(player_data.get("has_fish_spear", false))
    oxygen = clampf(float(player_data.get("oxygen", 100.0)), 0.0, 100.0)
    stamina = 100.0
    is_swimming = false
    is_fully_submerged = false
    for existing in get_tree().get_nodes_in_group("base_buildings"):
        existing.queue_free()
    await get_tree().process_frame
    for item in parsed.get("buildings", []):
        if typeof(item) != TYPE_DICTIONARY:
            continue
        var building_type := str(item.get("type", ""))
        var bp: Array = item.get("position", [0.0, 0.0, 0.0])
        var br: Array = item.get("rotation", [0.0, 0.0, 0.0])
        if bp.size() < 3 or br.size() < 3:
            continue
        building_system.call("restore_piece", building_type,
            Vector3(float(bp[0]), float(bp[1]), float(bp[2])),
            Vector3(float(br[0]), float(br[1]), float(br[2])),
            int(item.get("stored_wood", 0)),
            int(item.get("stored_stone", 0)),
            int(item.get("stored_food", 0)))
    _update_inventory()
    _update_survival_hud()
    survival_hud.call("set_world_name", world_name)
    survival_hud.call("set_world_details", world_name, str(parsed.get("saved_at", "Tanggal tidak tersedia")), total_playtime_seconds, active_save_slot)
    survival_hud.call("set_message", "Dunia \"%s\" berhasil dimuat. Markas dan inventaris dipulihkan." % world_name)

func _select_save_slot(slot_number: int) -> void:
    active_save_slot = clampi(slot_number, 1, 3)
    _refresh_active_slot_info()
    survival_hud.call("set_message", "Slot %d dipilih. Gunakan MUAT, SIMPAN, atau buat dunia baru." % active_save_slot)

func _set_world_name(new_name: String) -> void:
    var cleaned := new_name.strip_edges()
    if not cleaned.is_empty():
        world_name = cleaned
        survival_hud.call("set_world_details", world_name, "Belum disimpan", total_playtime_seconds, active_save_slot)

func _refresh_active_slot_info() -> void:
    var save_path := SAVE_PATH_FORMAT % active_save_slot
    if not FileAccess.file_exists(save_path):
        survival_hud.call("set_slot_empty", active_save_slot)
        return
    var file := FileAccess.open(save_path, FileAccess.READ)
    if file == null:
        survival_hud.call("set_slot_empty", active_save_slot)
        return
    var parsed: Variant = JSON.parse_string(file.get_as_text())
    file.close()
    if typeof(parsed) != TYPE_DICTIONARY:
        survival_hud.call("set_slot_empty", active_save_slot)
        return
    survival_hud.call("set_world_details",
        str(parsed.get("world_name", "Pulau Lama")),
        str(parsed.get("saved_at", "Tanggal tidak tersedia")),
        float(parsed.get("playtime_seconds", 0.0)),
        active_save_slot)

func _start_new_world() -> void:
    world_name = str(survival_hud.call("get_world_name")).strip_edges()
    if world_name.is_empty():
        world_name = "Pulau Baru"
    for existing in get_tree().get_nodes_in_group("base_buildings"):
        existing.queue_free()
    await get_tree().process_frame
    global_position = spawn_position
    rotation = Vector3.ZERO
    velocity = Vector3.ZERO
    health = 100.0
    hunger = 100.0
    stamina = 100.0
    oxygen = 100.0
    is_swimming = false
    is_fully_submerged = false
    wood = 0
    stone = 0
    food = 0
    has_hatchet = false
    has_fishing_rod = false
    has_fish_spear = false
    active_chest = null
    dismantle_mode = false
    respawn_countdown = -1.0
    total_playtime_seconds = 0.0
    session_start_msec = Time.get_ticks_msec()
    _update_inventory()
    _update_survival_hud()
    survival_hud.call("close_chest")
    survival_hud.call("set_dismantle_mode", false)
    survival_hud.call("set_world_name", world_name)
    survival_hud.call("set_world_details", world_name, "Belum disimpan", 0.0, active_save_slot)
    survival_hud.call("set_message", "Dunia baru siap. Tekan SIMPAN untuk menyimpannya ke slot %d." % active_save_slot)

func _delete_active_world() -> void:
    var save_path := SAVE_PATH_FORMAT % active_save_slot
    if not FileAccess.file_exists(save_path):
        survival_hud.call("set_message", "Slot %d sudah kosong." % active_save_slot)
        _refresh_active_slot_info()
        return
    var error := DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))
    if error == OK:
        survival_hud.call("set_slot_empty", active_save_slot)
        survival_hud.call("set_message", "Dunia di slot %d berhasil dihapus." % active_save_slot)
    else:
        survival_hud.call("set_message", "Gagal menghapus slot %d." % active_save_slot)
