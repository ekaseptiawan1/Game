extends Node3D

const ISLAND_RADIUS := 30.0
const TREE_POSITIONS := [
    Vector2(-15, -10), Vector2(-9, -17), Vector2(2, -18),
    Vector2(15, -12), Vector2(19, 2), Vector2(12, 17),
    Vector2(-2, 18), Vector2(-18, 12), Vector2(-21, 0),
    Vector2(-7, 7), Vector2(8, 8), Vector2(4, -5)
]

var player_scene: PackedScene = preload("res://scenes/player.tscn")
var resource_script: Script = preload("res://scripts/resource_node.gd")
var wildlife_script: Script = preload("res://scripts/wildlife.gd")
var underwater_ecosystem_script: Script = preload("res://scripts/underwater_ecosystem.gd")

@export var full_day_duration_seconds: float = 720.0
var day_time_seconds := 21600.0
var island_environment: Environment
var sun_light: DirectionalLight3D
var time_label: Label
var player_node: Node3D
var rain_particles: CPUParticles3D
var weather_label: Label
var lightning_light: OmniLight3D
var weather_rng := RandomNumberGenerator.new()
var weather_timer := 0.0
var weather_duration := 120.0
var weather_type := "CERAH"
var weather_light_factor := 1.0
var lightning_timer := 0.0
var lightning_cooldown := 0.0
var rain_audio: AudioStreamPlayer
var wind_audio: AudioStreamPlayer
var ocean_audio: AudioStreamPlayer
var thunder_audio: AudioStreamPlayer
var thunder_delay_timer := -1.0

func _ready() -> void:
    _create_environment()
    _create_ocean()
    _create_island()
    _create_trees()
    _create_rocks()
    _create_berry_bushes()
    _create_underwater_exploration()
    _create_underwater_ecosystem()
    _create_wildlife()
    _spawn_player()
    _create_time_hud()
    _create_weather_system()

func _create_environment() -> void:
    var world_environment := WorldEnvironment.new()
    island_environment = Environment.new()
    var environment := island_environment
    environment.background_mode = Environment.BG_SKY
    var sky := Sky.new()
    var sky_material := ProceduralSkyMaterial.new()
    sky_material.sky_top_color = Color(0.12, 0.28, 0.52)
    sky_material.sky_horizon_color = Color(0.55, 0.68, 0.82)
    sky_material.ground_bottom_color = Color(0.08, 0.10, 0.13)
    sky_material.ground_horizon_color = Color(0.34, 0.39, 0.43)
    sky.sky_material = sky_material
    environment.sky = sky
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
    sun_light = sun
    _update_day_night()

func _process(delta: float) -> void:
    day_time_seconds = fposmod(day_time_seconds + (86400.0 / maxf(full_day_duration_seconds, 60.0)) * delta, 86400.0)
    _update_day_night()
    weather_timer += delta
    if weather_timer >= weather_duration:
        _choose_next_weather()
    _update_weather(delta)
    _update_ambient_audio(delta)

func _create_time_hud() -> void:
    var layer := CanvasLayer.new()
    layer.name = "WorldTimeHUD"
    add_child(layer)
    time_label = Label.new()
    time_label.name = "ClockLabel"
    time_label.position = Vector2(0, 18)
    time_label.size = Vector2(260, 30)
    time_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
    time_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    time_label.add_theme_font_size_override("font_size", 20)
    time_label.add_theme_color_override("font_color", Color.WHITE)
    time_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
    layer.add_child(time_label)
    _update_day_night()

func _update_day_night() -> void:
    if sun_light == null or island_environment == null:
        return
    var hour := day_time_seconds / 3600.0
    var phase := (hour - 6.0) / 24.0 * TAU
    var daylight := maxf(0.0, sin(phase))
    var sun_elevation := sin(phase)
    sun_light.rotation_degrees = Vector3(-sun_elevation * 75.0, -30.0, 0.0)
    sun_light.light_energy = lerpf(0.035, 1.25, pow(daylight, 0.65)) * weather_light_factor
    sun_light.light_color = Color(1.0, 0.68, 0.43).lerp(Color(1.0, 0.96, 0.86), clampf(daylight * 2.0, 0.0, 1.0))
    island_environment.ambient_light_color = Color(0.055, 0.085, 0.16).lerp(Color(0.72, 0.82, 0.92), daylight)
    island_environment.ambient_light_energy = lerpf(0.16, 0.82, daylight) * lerpf(1.0, 0.68, 1.0 - weather_light_factor)
    var sky_material := island_environment.sky.sky_material as ProceduralSkyMaterial
    if sky_material != null:
        var night_top := Color(0.012, 0.025, 0.075)
        var day_top := Color(0.12, 0.28, 0.52)
        var dawn_top := Color(0.34, 0.19, 0.24)
        var night_horizon := Color(0.035, 0.055, 0.11)
        var day_horizon := Color(0.55, 0.68, 0.82)
        var dawn_horizon := Color(0.92, 0.43, 0.22)
        var twilight := clampf(1.0 - absf(daylight - 0.18) / 0.18, 0.0, 1.0)
        sky_material.sky_top_color = night_top.lerp(day_top, daylight).lerp(dawn_top, twilight * 0.45).lerp(Color(0.035, 0.055, 0.075), 1.0 - weather_light_factor)
        sky_material.sky_horizon_color = night_horizon.lerp(day_horizon, daylight).lerp(dawn_horizon, twilight).lerp(Color(0.12, 0.15, 0.17), 1.0 - weather_light_factor)
    if time_label != null:
        var hour_int := int(hour)
        var minute_int := int((day_time_seconds - float(hour_int * 3600)) / 60.0)
        var period := "MALAM" if hour < 5.0 or hour >= 19.0 else ("PAGI" if hour < 11.0 else ("SIANG" if hour < 16.0 else "SORE"))
        time_label.text = "%02d:%02d  |  %s" % [hour_int, minute_int, period]


func _create_weather_system() -> void:
    weather_rng.randomize()
    rain_particles = CPUParticles3D.new()
    rain_particles.name = "RainParticles"
    rain_particles.amount = 420
    rain_particles.lifetime = 1.25
    rain_particles.emitting = false
    rain_particles.local_coords = true
    rain_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
    rain_particles.emission_box_extents = Vector3(27.0, 1.0, 27.0)
    rain_particles.direction = Vector3(0.0, -1.0, 0.0)
    rain_particles.spread = 4.0
    rain_particles.gravity = Vector3(0.0, -9.8, 0.0)
    rain_particles.initial_velocity_min = 15.0
    rain_particles.initial_velocity_max = 19.0
    rain_particles.scale_amount_min = 0.75
    rain_particles.scale_amount_max = 1.1
    var rain_mesh := QuadMesh.new()
    rain_mesh.size = Vector2(0.025, 0.42)
    rain_particles.mesh = rain_mesh
    var rain_material := StandardMaterial3D.new()
    rain_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    rain_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    rain_material.albedo_color = Color(0.72, 0.84, 1.0, 0.58)
    rain_material.no_depth_test = false
    rain_particles.material_override = rain_material
    rain_particles.position = Vector3(0.0, 9.0, 0.0)
    add_child(rain_particles)

    lightning_light = OmniLight3D.new()
    lightning_light.name = "StormFlash"
    lightning_light.position = Vector3(0.0, 17.0, 0.0)
    lightning_light.light_color = Color(0.72, 0.82, 1.0)
    lightning_light.light_energy = 0.0
    lightning_light.omni_range = 48.0
    lightning_light.shadow_enabled = false
    add_child(lightning_light)

    weather_label = Label.new()
    weather_label.name = "WeatherLabel"
    weather_label.set_anchors_preset(Control.PRESET_TOP_RIGHT)
    weather_label.position = Vector2(-175.0, 20.0)
    weather_label.size = Vector2(160.0, 28.0)
    weather_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    weather_label.add_theme_font_size_override("font_size", 16)
    weather_label.add_theme_color_override("font_color", Color.WHITE)
    weather_label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.9))
    var hud_layer := get_node_or_null("WorldTimeHUD") as CanvasLayer
    if hud_layer != null:
        hud_layer.add_child(weather_label)
    _create_ambient_audio()
    _choose_next_weather(true)

func _create_ambient_audio() -> void:
    rain_audio = AudioStreamPlayer.new()
    rain_audio.name = "RainAmbience"
    rain_audio.stream = _make_looping_noise(22050, 3.0, 0.11, 0.72)
    rain_audio.volume_db = -80.0
    add_child(rain_audio)
    rain_audio.play()

    wind_audio = AudioStreamPlayer.new()
    wind_audio.name = "IslandWind"
    wind_audio.stream = _make_looping_noise(22050, 4.0, 0.075, 0.035)
    wind_audio.volume_db = -24.0
    add_child(wind_audio)
    wind_audio.play()

    ocean_audio = AudioStreamPlayer.new()
    ocean_audio.name = "OceanWaves"
    ocean_audio.stream = _make_wave_ambience()
    ocean_audio.volume_db = -19.0
    add_child(ocean_audio)
    ocean_audio.play()

    thunder_audio = AudioStreamPlayer.new()
    thunder_audio.name = "DistantThunder"
    thunder_audio.stream = _make_thunder_stream()
    thunder_audio.volume_db = -5.0
    add_child(thunder_audio)

func _make_wave_ambience() -> AudioStreamWAV:
    var sample_rate := 22050
    var frame_count := int(sample_rate * 6.0)
    var bytes := PackedByteArray()
    bytes.resize(frame_count * 2)
    var rng := RandomNumberGenerator.new()
    rng.randomize()
    var low_noise := 0.0
    var high_noise := 0.0
    for index in range(frame_count):
        var progress := float(index) / float(frame_count)
        var noise := rng.randf_range(-1.0, 1.0)
        low_noise = lerpf(low_noise, noise, 0.012)
        high_noise = lerpf(high_noise, noise, 0.32)
        var swell := 0.42 + 0.58 * pow(0.5 + 0.5 * sin(progress * TAU * 2.0), 2.0)
        var sample := clampf((low_noise * 0.72 + high_noise * 0.28) * swell * 0.2, -1.0, 1.0)
        bytes.encode_s16(index * 2, int(sample * 32767.0))
    var stream := AudioStreamWAV.new()
    stream.format = AudioStreamWAV.FORMAT_16_BITS
    stream.mix_rate = sample_rate
    stream.stereo = false
    stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
    stream.loop_begin = 0
    stream.loop_end = frame_count
    stream.data = bytes
    return stream

func _make_thunder_stream() -> AudioStreamWAV:
    var sample_rate := 22050
    var frame_count := int(sample_rate * 2.8)
    var bytes := PackedByteArray()
    bytes.resize(frame_count * 2)
    var rng := RandomNumberGenerator.new()
    rng.randomize()
    var rumble := 0.0
    for index in range(frame_count):
        var progress := float(index) / float(frame_count)
        var noise := rng.randf_range(-1.0, 1.0)
        rumble = lerpf(rumble, noise, 0.018)
        var attack := clampf(progress * 18.0, 0.0, 1.0)
        var decay := exp(-progress * 3.2)
        var crack := rng.randf_range(-1.0, 1.0) * exp(-progress * 24.0)
        var low_wave := sin(progress * 92.0) * 0.35
        var sample := clampf((rumble * 0.8 + low_wave + crack * 0.7) * attack * decay * 0.72, -1.0, 1.0)
        bytes.encode_s16(index * 2, int(sample * 32767.0))
    var stream := AudioStreamWAV.new()
    stream.format = AudioStreamWAV.FORMAT_16_BITS
    stream.mix_rate = sample_rate
    stream.stereo = false
    stream.data = bytes
    return stream

func _make_looping_noise(sample_rate: int, duration: float, amplitude: float, smoothing: float) -> AudioStreamWAV:
    var frame_count := int(sample_rate * duration)
    var bytes := PackedByteArray()
    bytes.resize(frame_count * 2)
    var rng := RandomNumberGenerator.new()
    rng.randomize()
    var filtered := 0.0
    for index in range(frame_count):
        var noise := rng.randf_range(-1.0, 1.0)
        filtered = lerpf(filtered, noise, smoothing)
        var sample := clampf(filtered * amplitude * 2.0, -1.0, 1.0)
        bytes.encode_s16(index * 2, int(sample * 32767.0))
    var stream := AudioStreamWAV.new()
    stream.format = AudioStreamWAV.FORMAT_16_BITS
    stream.mix_rate = sample_rate
    stream.stereo = false
    stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
    stream.loop_begin = 0
    stream.loop_end = frame_count
    stream.data = bytes
    return stream

func _update_ambient_audio(delta: float) -> void:
    var rain_target := -80.0
    var wind_target := -25.0
    if weather_type == "HUJAN":
        rain_target = -18.0
        wind_target = -23.0
    elif weather_type == "BADAI":
        rain_target = -12.0
        wind_target = -16.0
    if rain_audio != null:
        rain_audio.volume_db = lerpf(rain_audio.volume_db, rain_target, clampf(delta * 0.8, 0.0, 1.0))
    if wind_audio != null:
        wind_audio.volume_db = lerpf(wind_audio.volume_db, wind_target, clampf(delta * 0.45, 0.0, 1.0))
    if ocean_audio != null and player_node != null:
        var shore_distance := Vector2(player_node.global_position.x, player_node.global_position.z).length()
        var shore_factor := clampf((shore_distance - 8.0) / 18.0, 0.0, 1.0)
        var ocean_target := lerpf(-25.0, -15.0, shore_factor)
        ocean_audio.volume_db = lerpf(ocean_audio.volume_db, ocean_target, clampf(delta * 0.35, 0.0, 1.0))

func _choose_next_weather(initial: bool = false) -> void:
    weather_timer = 0.0
    weather_duration = weather_rng.randf_range(100.0, 180.0)
    var roll := weather_rng.randf()
    var next_weather := "CERAH"
    if roll >= 0.48 and roll < 0.88:
        next_weather = "HUJAN"
    elif roll >= 0.88:
        next_weather = "BADAI"
    if initial:
        weather_type = next_weather
        weather_light_factor = 1.0 if weather_type == "CERAH" else (0.82 if weather_type == "HUJAN" else 0.62)
    else:
        weather_type = next_weather
    if rain_particles != null:
        rain_particles.emitting = weather_type != "CERAH"
        rain_particles.amount = 260 if weather_type == "HUJAN" else 420
        rain_particles.initial_velocity_min = 13.0 if weather_type == "HUJAN" else 17.0
        rain_particles.initial_velocity_max = 16.0 if weather_type == "HUJAN" else 21.0
    if weather_label != null:
        weather_label.text = "CUACA: " + weather_type

func _update_weather(delta: float) -> void:
    if thunder_delay_timer >= 0.0:
        thunder_delay_timer -= delta
        if thunder_delay_timer <= 0.0:
            thunder_delay_timer = -1.0
            if thunder_audio != null and weather_type == "BADAI":
                thunder_audio.pitch_scale = weather_rng.randf_range(0.82, 1.08)
                thunder_audio.play()
    var target_factor := 1.0 if weather_type == "CERAH" else (0.82 if weather_type == "HUJAN" else 0.62)
    weather_light_factor = move_toward(weather_light_factor, target_factor, delta * 0.055)
    if rain_particles != null and player_node != null:
        rain_particles.global_position = player_node.global_position + Vector3(0.0, 9.0, 0.0)
    if lightning_cooldown > 0.0:
        lightning_cooldown -= delta
    if lightning_timer > 0.0:
        lightning_timer -= delta
        if lightning_light != null:
            lightning_light.light_energy = 3.5 if int(lightning_timer * 24.0) % 2 == 0 else 0.0
            if lightning_timer <= 0.0:
                lightning_light.light_energy = 0.0
    elif weather_type == "BADAI" and lightning_cooldown <= 0.0 and weather_rng.randf() < delta * 0.12:
        lightning_timer = 0.28
        thunder_delay_timer = weather_rng.randf_range(0.65, 1.8)
        lightning_cooldown = weather_rng.randf_range(3.0, 7.0)
        if lightning_light != null:
            lightning_light.global_position = (player_node.global_position if player_node != null else Vector3.ZERO) + Vector3(0.0, 16.0, 0.0)
    _update_day_night()

func _create_ocean() -> void:
    var ocean := MeshInstance3D.new()
    ocean.name = "Ocean"
    var plane := PlaneMesh.new()
    plane.size = Vector2(240.0, 240.0)
    ocean.mesh = plane
    ocean.position.y = -1.7
    var water_shader := Shader.new()
    water_shader.code = """
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back;

void vertex() {
    float wave_a = sin(VERTEX.x * 0.22 + TIME * 1.15) * 0.045;
    float wave_b = cos(VERTEX.z * 0.17 - TIME * 0.82) * 0.035;
    float wave_c = sin((VERTEX.x + VERTEX.z) * 0.11 + TIME * 0.55) * 0.025;
    VERTEX.y += wave_a + wave_b + wave_c;
}

void fragment() {
    vec2 flow_uv = UV * 8.0;
    float ripple_a = sin(flow_uv.x * 2.1 + TIME * 0.75) * 0.5 + 0.5;
    float ripple_b = cos(flow_uv.y * 1.7 - TIME * 0.62) * 0.5 + 0.5;
    float shimmer = smoothstep(0.68, 0.98, ripple_a * ripple_b);
    float fresnel = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 3.0);
    vec3 deep_color = vec3(0.012, 0.12, 0.22);
    vec3 shallow_color = vec3(0.035, 0.34, 0.43);
    vec3 water_color = mix(deep_color, shallow_color, 0.42 + shimmer * 0.22);
    water_color = mix(water_color, vec3(0.34, 0.68, 0.72), fresnel * 0.38);
    ALBEDO = water_color;
    METALLIC = 0.22;
    ROUGHNESS = 0.16;
    SPECULAR = 0.82;
    ALPHA = 0.94;
}
"""
    var water := ShaderMaterial.new()
    water.shader = water_shader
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
        tree.set_script(resource_script)
        tree.set("resource_type", "wood")
        tree.set("resource_amount", 3)
        tree.set("display_name", "kayu")
        tree.position = Vector3(point.x, 0.0, point.y)
        add_child(tree)
        var trunk_collision := CollisionShape3D.new()
        var trunk_shape := CylinderShape3D.new()
        trunk_shape.radius = 0.55
        trunk_shape.height = 3.2
        trunk_collision.shape = trunk_shape
        trunk_collision.position.y = 1.4
        tree.add_child(trunk_collision)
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

func _create_rocks() -> void:
    var rock_positions := [Vector2(-12, 3), Vector2(10, -13), Vector2(16, 10), Vector2(-5, -13), Vector2(-17, -3), Vector2(3, 13)]
    for point in rock_positions:
        var rock := StaticBody3D.new()
        rock.name = "StoneDeposit"
        rock.set_script(resource_script)
        rock.set("resource_type", "stone")
        rock.set("resource_amount", 2)
        rock.set("display_name", "batu")
        rock.position = Vector3(point.x, 0.0, point.y)
        add_child(rock)
        var rock_mesh := MeshInstance3D.new()
        var sphere := SphereMesh.new()
        sphere.radius = 0.7
        sphere.height = 1.0
        rock_mesh.mesh = sphere
        rock_mesh.position.y = 0.42
        rock_mesh.scale = Vector3(1.2, 0.8, 1.0)
        var stone_material := StandardMaterial3D.new()
        stone_material.albedo_color = Color(0.34, 0.36, 0.37)
        stone_material.roughness = 1.0
        rock_mesh.material_override = stone_material
        rock.add_child(rock_mesh)
        var rock_collision := CollisionShape3D.new()
        var rock_shape := SphereShape3D.new()
        rock_shape.radius = 0.72
        rock_collision.shape = rock_shape
        rock_collision.position.y = 0.42
        rock.add_child(rock_collision)

func _create_berry_bushes() -> void:
    var positions := [Vector2(-10, 5), Vector2(7, -9), Vector2(14, 5), Vector2(-4, 14), Vector2(3, 3)]
    for point in positions:
        var bush := StaticBody3D.new()
        bush.name = "BerryBush"
        bush.set_script(resource_script)
        bush.set("resource_type", "food")
        bush.set("resource_amount", 2)
        bush.set("display_name", "buah liar")
        bush.position = Vector3(point.x, 0.0, point.y)
        add_child(bush)
        var foliage := MeshInstance3D.new()
        var foliage_mesh := SphereMesh.new()
        foliage_mesh.radius = 0.72
        foliage_mesh.height = 0.9
        foliage.mesh = foliage_mesh
        foliage.position.y = 0.55
        foliage.scale = Vector3(1.25, 0.85, 1.0)
        var leaf_material := StandardMaterial3D.new()
        leaf_material.albedo_color = Color(0.12, 0.34, 0.15)
        foliage.material_override = leaf_material
        bush.add_child(foliage)
        for berry_offset in [Vector3(-0.35, 0.75, 0.2), Vector3(0.28, 0.72, 0.25), Vector3(0.0, 0.92, -0.25)]:
            var berry := MeshInstance3D.new()
            var berry_mesh := SphereMesh.new()
            berry_mesh.radius = 0.12
            berry_mesh.height = 0.2
            berry.mesh = berry_mesh
            berry.position = berry_offset
            var berry_material := StandardMaterial3D.new()
            berry_material.albedo_color = Color(0.72, 0.08, 0.12)
            berry.material_override = berry_material
            bush.add_child(berry)
        var bush_collision := CollisionShape3D.new()
        var bush_shape := SphereShape3D.new()
        bush_shape.radius = 0.8
        bush_collision.shape = bush_shape
        bush_collision.position.y = 0.55
        bush.add_child(bush_collision)


func _create_underwater_exploration() -> void:
    var coral_positions := [
        Vector3(38.0, -7.5, 4.0), Vector3(-39.0, -8.5, -7.0),
        Vector3(4.0, -9.0, 40.0), Vector3(42.0, -6.5, -24.0),
        Vector3(-43.0, -10.0, 21.0), Vector3(20.0, -8.0, 43.0)
    ]
    for index in range(coral_positions.size()):
        var coral := Node3D.new()
        coral.name = "UnderwaterCoral"
        coral.position = coral_positions[index]
        add_child(coral)
        var coral_material := StandardMaterial3D.new()
        coral_material.albedo_color = [Color(0.88, 0.34, 0.24), Color(0.92, 0.58, 0.22), Color(0.34, 0.62, 0.58)][index % 3]
        coral_material.roughness = 0.82
        for branch in range(3):
            var stem := MeshInstance3D.new()
            var stem_mesh := CylinderMesh.new()
            stem_mesh.top_radius = 0.08
            stem_mesh.bottom_radius = 0.19
            stem_mesh.height = 1.25 + float(branch) * 0.18
            stem.mesh = stem_mesh
            stem.material_override = coral_material
            stem.position = Vector3((branch - 1) * 0.28, 0.55, 0.0)
            stem.rotation.z = deg_to_rad(float(branch - 1) * 18.0)
            coral.add_child(stem)

    var pearl_positions := [
        Vector3(35.0, -5.8, -13.0), Vector3(-36.0, -6.2, 13.0),
        Vector3(13.0, -7.0, 37.0), Vector3(-14.0, -8.0, -39.0)
    ]
    for point in pearl_positions:
        var pearl_node := StaticBody3D.new()
        pearl_node.name = "PearlShell"
        pearl_node.set_script(resource_script)
        pearl_node.set("resource_type", "stone")
        pearl_node.set("resource_amount", 2)
        pearl_node.set("display_name", "mutiara")
        pearl_node.position = point
        add_child(pearl_node)

        var shell_mesh := MeshInstance3D.new()
        var shell := SphereMesh.new()
        shell.radius = 0.34
        shell.height = 0.22
        shell_mesh.mesh = shell
        shell_mesh.scale = Vector3(1.35, 0.55, 1.0)
        var shell_material := StandardMaterial3D.new()
        shell_material.albedo_color = Color(0.82, 0.78, 0.68)
        shell_material.metallic = 0.18
        shell_material.roughness = 0.28
        shell_mesh.material_override = shell_material
        pearl_node.add_child(shell_mesh)

        var pearl := MeshInstance3D.new()
        var pearl_mesh := SphereMesh.new()
        pearl_mesh.radius = 0.11
        pearl_mesh.height = 0.22
        pearl.mesh = pearl_mesh
        pearl.position = Vector3(0.0, 0.16, 0.0)
        var pearl_material := StandardMaterial3D.new()
        pearl_material.albedo_color = Color(0.94, 0.91, 0.82)
        pearl_material.metallic = 0.3
        pearl_material.roughness = 0.16
        pearl.material_override = pearl_material
        pearl_node.add_child(pearl)

        var shell_collision := CollisionShape3D.new()
        var shell_shape := SphereShape3D.new()
        shell_shape.radius = 0.48
        shell_collision.shape = shell_shape
        shell_collision.position.y = 0.08
        pearl_node.add_child(shell_collision)

func _create_underwater_ecosystem() -> void:
    var ecosystem := Node3D.new()
    ecosystem.name = "UnderwaterEcosystem"
    ecosystem.set_script(underwater_ecosystem_script)
    add_child(ecosystem)

func _create_wildlife() -> void:
    var positions := [Vector3(-8, 0, -5), Vector3(11, 0, 11), Vector3(-16, 0, 7), Vector3(4, 0, -14)]
    for animal_position in positions:
        var animal := Node3D.new()
        animal.name = "IslandWildlife"
        animal.set_script(wildlife_script)
        animal.position = animal_position
        add_child(animal)

func _spawn_player() -> void:
    var player := player_scene.instantiate()
    player.position = Vector3(0.0, 0.1, 0.0)
    add_child(player)
    player_node = player
