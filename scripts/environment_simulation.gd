extends Node3D
class_name MwangazaEnvironmentSimulation
## Shared world environment controller. Uses the persistent city clock and existing road/vehicle/NPC groups.

const WEATHER_CLEAR := "clear"
const WEATHER_PARTLY_CLOUDY := "partly_cloudy"
const WEATHER_OVERCAST := "overcast"
const WEATHER_LIGHT_RAIN := "light_rain"
const WEATHER_HEAVY_RAIN := "heavy_rain"
const WEATHER_THUNDERSTORM := "thunderstorm"
const WEATHER_FOG := "fog"
const WEATHER_STATES := [WEATHER_CLEAR, WEATHER_PARTLY_CLOUDY, WEATHER_OVERCAST, WEATHER_LIGHT_RAIN, WEATHER_HEAVY_RAIN, WEATHER_THUNDERSTORM, WEATHER_FOG]

@export_range(120.0, 3600.0, 30.0) var weather_hold_seconds := 900.0
@export_range(30.0, 600.0, 10.0) var weather_transition_seconds := 150.0
@export_range(0.0, 1.0, 0.05) var wet_grip_loss_max := 0.12

var weather_state := WEATHER_CLEAR
var target_weather := WEATHER_CLEAR
var weather_intensity := 0.0
var target_intensity := 0.0
var weather_transition_left := 0.0
var weather_transition_elapsed := 0.0
var transition_start_weather := WEATHER_CLEAR
var transition_start_intensity := 0.0
var weather_clock := 0.0
var rng := RandomNumberGenerator.new()
var world_environment: WorldEnvironment
var sun: DirectionalLight3D
var moon_light: DirectionalLight3D
var moon_visual: MeshInstance3D
var cloud_nodes: Array[MeshInstance3D] = []
var cloud_clock := 0.0
var rain_particles: GPUParticles3D
var rain_audio: AudioStreamPlayer3D
var wind_audio: AudioStreamPlayer3D
var river_audio: AudioStreamPlayer3D
var birds_audio: AudioStreamPlayer3D
var insects_audio: AudioStreamPlayer3D
var thunder_audio: AudioStreamPlayer3D
var lightning_light: OmniLight3D
var lightning_clock := 0.0
var lightning_flash_left := 0.0
var sky_material: ProceduralSkyMaterial
var base_ambient_energy := 0.72
var base_fog_density := 0.0018
var base_sky_top := Color(0.12, 0.27, 0.43)
var base_sky_horizon := Color(0.66, 0.76, 0.82)
var road_original_materials: Dictionary = {}
var road_wet_materials: Dictionary = {}
var drainage_original_materials: Dictionary = {}
var drainage_wet_materials: Dictionary = {}
var vehicle_base_grip: Dictionary = {}
var last_wet_value := -1.0
var last_hour := -1.0
var daylight_factor := 1.0
var last_npc_weather := ""
var last_npc_rain := -1.0
var last_night_state := false
var last_street_lights_state := false
var wind_clock := 0.0
var wind_update_clock := 0.0

func _ready() -> void:
    add_to_group("environment_simulation")
    rng.seed = 20261226
    var root := get_tree().current_scene
    if root == null:
        root = get_tree().root
    world_environment = root.find_child("WorldEnvironment", true, false) as WorldEnvironment
    sun = root.find_child("DirectionalLight3D", true, false) as DirectionalLight3D
    if world_environment != null and world_environment.environment != null:
        # Keep the procedural sky resource shared; recursively duplicating it creates duplicate GL radiance textures.
        world_environment.environment = world_environment.environment.duplicate()
        var sky := world_environment.environment.sky
        if sky != null:
            sky_material = sky.sky_material as ProceduralSkyMaterial
        if sky_material != null:
            base_sky_top = sky_material.sky_top_color
            base_sky_horizon = sky_material.sky_horizon_color
        base_ambient_energy = world_environment.environment.ambient_light_energy
        base_fog_density = world_environment.environment.fog_density
    _build_moon()
    _build_clouds()
    _build_weather_effects()
    _apply_weather_visuals(0.0)
    set_process(true)

func _build_moon() -> void:
    moon_light = DirectionalLight3D.new()
    moon_light.name = "MwangazaMoonlight"
    moon_light.light_color = Color(0.48, 0.58, 0.82)
    moon_light.light_energy = 0.12
    moon_light.shadow_enabled = false
    moon_light.visible = false
    add_child(moon_light)
    moon_visual = MeshInstance3D.new()
    moon_visual.name = "MwangazaMoonDisc"
    var sphere := SphereMesh.new()
    sphere.radius = 5.0
    sphere.height = 10.0
    moon_visual.mesh = sphere
    var material := StandardMaterial3D.new()
    material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    material.albedo_color = Color(0.78, 0.82, 0.91)
    material.emission_enabled = true
    material.emission = Color(0.24, 0.30, 0.46)
    material.emission_energy_multiplier = 0.35
    moon_visual.material_override = material
    moon_visual.visible = false
    add_child(moon_visual)

func _process(delta: float) -> void:
    var world := get_tree().get_first_node_in_group("city_world")
    if world != null:
        var hour := float(world.get("city_time_hours"))
        if absf(hour - last_hour) > 0.0001:
            last_hour = hour
            _update_daylight(hour)
        _update_moon_position(hour)
    weather_clock += delta
    if weather_transition_left > 0.0:
        weather_transition_elapsed = minf(weather_transition_seconds, weather_transition_elapsed + delta)
        weather_transition_left = maxf(0.0, weather_transition_seconds - weather_transition_elapsed)
        var blend := clampf(weather_transition_elapsed / maxf(weather_transition_seconds, 0.01), 0.0, 1.0)
        weather_intensity = lerpf(transition_start_intensity, target_intensity, blend)
        if weather_transition_left <= 0.0:
            weather_state = target_weather
            weather_intensity = target_intensity
            transition_start_weather = weather_state
            transition_start_intensity = weather_intensity
    elif weather_clock >= weather_hold_seconds:
        weather_clock = 0.0
        var next: String = WEATHER_STATES[rng.randi_range(0, WEATHER_STATES.size() - 1)]
        if next == weather_state:
            next = WEATHER_STATES[(WEATHER_STATES.find(next) + 1) % WEATHER_STATES.size()]
        set_weather(next, rng.randf_range(0.35, 1.0))
    _apply_weather_visuals(delta)
    _update_clouds(delta)
    _update_wet_surfaces()
    _update_environment_audio(delta)
    _update_wind(delta)
    _update_wildlife_and_citizens()

func _update_moon_position(hour: float) -> void:
    if moon_visual == null or not moon_visual.visible:
        return
    var player := get_tree().get_first_node_in_group("player") as Node3D
    if player == null:
        return
    var moon_angle := (hour - 18.0) / 24.0 * TAU
    moon_visual.global_position = player.global_position + Vector3(cos(moon_angle) * 320.0, 165.0 + sin(moon_angle) * 55.0, -220.0)

func _update_daylight(hour: float) -> void:
    # Solar arc is continuous: sunrise 06:00, sunset 18:30, with a cool low moonlight phase.
    var solar_phase := (hour - 6.0) / 12.5 * PI
    var altitude := sin(solar_phase)
    var daylight := clampf((altitude + 0.12) / 0.82, 0.0, 1.0)
    daylight_factor = daylight
    var warmth := 1.0 - clampf(absf(hour - 7.0) / 2.0, 0.0, 1.0) * 0.24
    warmth = minf(warmth, 1.0 - clampf(absf(hour - 18.0) / 1.5, 0.0, 1.0) * 0.30)
    if sun != null:
        sun.rotation = Vector3(deg_to_rad(-maxf(4.0, altitude * 78.0)), deg_to_rad(25.0 + hour * 7.5), 0.0)
        sun.visible = daylight > 0.015
        sun.light_energy = lerpf(0.035, 1.18, daylight)
        sun.light_color = Color(0.48, 0.58, 0.82).lerp(Color(1.0, 0.91, 0.76), daylight * warmth)
        sun.shadow_enabled = daylight > 0.08
    var night_factor := 1.0 - daylight
    if moon_light != null:
        moon_light.visible = daylight < 0.22
        moon_light.light_energy = 0.13 * night_factor
        moon_light.rotation = Vector3(deg_to_rad(18.0), deg_to_rad(205.0 + hour * 7.5), 0.0)
    if moon_visual != null:
        moon_visual.visible = daylight < 0.28
        var player := get_tree().get_first_node_in_group("player") as Node3D
        if player != null:
            var moon_angle := (hour - 18.0) / 24.0 * TAU
            moon_visual.global_position = player.global_position + Vector3(cos(moon_angle) * 320.0, 165.0 + sin(moon_angle) * 55.0, -220.0)
    if world_environment != null and world_environment.environment != null:
        var env := world_environment.environment
        env.ambient_light_energy = lerpf(0.22, base_ambient_energy, daylight)
        env.ambient_light_color = Color(0.16, 0.22, 0.36).lerp(Color(0.62, 0.69, 0.78), daylight)
        env.background_energy_multiplier = lerpf(0.22, 0.82, daylight)
        if sky_material != null:
            sky_material.sky_top_color = Color(0.018, 0.035, 0.09).lerp(base_sky_top, daylight)
            sky_material.sky_horizon_color = Color(0.10, 0.13, 0.22).lerp(base_sky_horizon, daylight)
            sky_material.ground_bottom_color = Color(0.025, 0.03, 0.05).lerp(Color(0.12, 0.13, 0.12), daylight)
            sky_material.ground_horizon_color = Color(0.08, 0.10, 0.16).lerp(Color(0.49, 0.53, 0.49), daylight)
    var street_lights_on := daylight < 0.32
    if street_lights_on != last_street_lights_state:
        last_street_lights_state = street_lights_on
        for lamp in get_tree().get_nodes_in_group("environment_street_lights"):
            if lamp is OmniLight3D:
                (lamp as OmniLight3D).visible = street_lights_on
                (lamp as OmniLight3D).light_energy = 0.85 if street_lights_on else 0.0
    var is_night := daylight < 0.22
    if is_night != last_night_state:
        last_night_state = is_night
        for vehicle in get_tree().get_nodes_in_group("drivable_vehicles"):
            if vehicle.has_method("set_environment_night"):
                vehicle.call("set_environment_night", is_night)
        for vehicle in get_tree().get_nodes_in_group("ai_traffic_vehicles"):
            if vehicle.has_method("set_environment_night"):
                vehicle.call("set_environment_night", is_night)

func set_weather(next_state: String, intensity: float = 1.0) -> bool:
    if not WEATHER_STATES.has(next_state):
        return false
    target_weather = next_state
    target_intensity = clampf(intensity, 0.0, 1.0)
    if next_state in [WEATHER_CLEAR, WEATHER_PARTLY_CLOUDY]:
        target_intensity *= 0.35
    transition_start_weather = weather_state
    transition_start_intensity = weather_intensity
    weather_transition_elapsed = 0.0
    weather_transition_left = weather_transition_seconds
    weather_clock = 0.0
    return true

func get_save_state() -> Dictionary:
    return {
        "weather_state": weather_state,
        "target_weather": target_weather,
        "weather_intensity": weather_intensity,
        "target_intensity": target_intensity,
        "weather_transition_left": weather_transition_left,
        "weather_transition_elapsed": weather_transition_elapsed,
        "transition_start_weather": transition_start_weather,
        "transition_start_intensity": transition_start_intensity,
        "weather_clock": weather_clock
    }

func restore_save_state(data: Dictionary) -> void:
    var saved_state := str(data.get("weather_state", WEATHER_CLEAR))
    var saved_target := str(data.get("target_weather", saved_state))
    if not WEATHER_STATES.has(saved_state) or not WEATHER_STATES.has(saved_target):
        return
    weather_state = saved_state
    target_weather = saved_target
    weather_intensity = clampf(float(data.get("weather_intensity", 0.0)), 0.0, 1.0)
    target_intensity = clampf(float(data.get("target_intensity", weather_intensity)), 0.0, 1.0)
    weather_transition_left = clampf(float(data.get("weather_transition_left", 0.0)), 0.0, weather_transition_seconds)
    weather_transition_elapsed = clampf(float(data.get("weather_transition_elapsed", weather_transition_seconds - weather_transition_left)), 0.0, weather_transition_seconds)
    transition_start_weather = str(data.get("transition_start_weather", weather_state))
    if not WEATHER_STATES.has(transition_start_weather):
        transition_start_weather = weather_state
    transition_start_intensity = clampf(float(data.get("transition_start_intensity", weather_intensity)), 0.0, 1.0)
    weather_clock = maxf(0.0, float(data.get("weather_clock", 0.0)))

func _build_clouds() -> void:
    var cloud_material := StandardMaterial3D.new()
    cloud_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    cloud_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    cloud_material.cull_mode = BaseMaterial3D.CULL_DISABLED
    cloud_material.albedo_color = Color(0.72, 0.76, 0.82, 0.0)
    cloud_material.roughness = 1.0
    for index in range(6):
        var cloud := MeshInstance3D.new()
        cloud.name = "SharedWeatherCloud_%02d" % index
        var cloud_mesh := SphereMesh.new()
        cloud_mesh.radius = 1.0
        cloud_mesh.height = 1.0
        cloud_mesh.radial_segments = 12
        cloud_mesh.rings = 6
        cloud.mesh = cloud_mesh
        cloud.scale = Vector3(44.0 + float(index % 3) * 9.0, 3.5, 19.0 + float(index % 2) * 5.0)
        cloud.material_override = cloud_material
        cloud.visible = false
        add_child(cloud)
        cloud_nodes.append(cloud)

func _update_clouds(delta: float) -> void:
    cloud_clock += delta
    var cloudiness := _cloud_strength(weather_state, weather_intensity)
    if weather_transition_left > 0.0:
        var blend := clampf(weather_transition_elapsed / maxf(weather_transition_seconds, 0.01), 0.0, 1.0)
        cloudiness = lerpf(_cloud_strength(transition_start_weather, transition_start_intensity), _cloud_strength(target_weather, target_intensity), blend)
    var player := get_tree().get_first_node_in_group("player") as Node3D
    if player == null:
        return
    for index in range(cloud_nodes.size()):
        var cloud := cloud_nodes[index]
        cloud.visible = cloudiness > 0.08
        var material := cloud.material_override as StandardMaterial3D
        material.albedo_color = Color(0.72, 0.76, 0.82, 0.42 * cloudiness)
        var column := index % 3
        var row := int(index / 3)
        var drift := fposmod(cloud_clock * (1.0 + cloudiness * 2.0) + float(index) * 83.0, 420.0) - 210.0
        cloud.global_position = player.global_position + Vector3(float(column - 1) * 125.0 + drift, 112.0 + float(row) * 12.0, (float(row) - 0.5) * 185.0)

func _build_weather_effects() -> void:
    rain_particles = GPUParticles3D.new()
    rain_particles.name = "RainParticles"
    rain_particles.amount = 320
    rain_particles.lifetime = 1.6
    rain_particles.emitting = false
    rain_particles.visibility_aabb = AABB(Vector3(-24, -12, -24), Vector3(48, 30, 48))
    var process_material := ParticleProcessMaterial.new()
    process_material.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
    process_material.emission_box_extents = Vector3(22.0, 8.0, 22.0)
    process_material.direction = Vector3(0.08, -1.0, 0.0)
    process_material.spread = 5.0
    process_material.initial_velocity_min = 15.0
    process_material.initial_velocity_max = 21.0
    process_material.gravity = Vector3(0.0, -2.0, 0.0)
    rain_particles.process_material = process_material
    var rain_mesh := QuadMesh.new()
    rain_mesh.size = Vector2(0.025, 0.42)
    var rain_material := StandardMaterial3D.new()
    rain_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    rain_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    rain_material.albedo_color = Color(0.68, 0.78, 0.88, 0.58)
    rain_mesh.material = rain_material
    rain_particles.draw_pass_1 = rain_mesh
    add_child(rain_particles)
    rain_audio = _make_environment_player("EnvironmentalRainAudio", "res://assets/audio/rain.wav", -18.0, 55.0)
    wind_audio = _make_environment_player("EnvironmentalWindAudio", "res://assets/audio/wind.wav", -24.0, 75.0)
    river_audio = _make_environment_player("RiverAmbienceAudio", "res://assets/audio/river_ambience.wav", -20.0, 48.0)
    birds_audio = _make_environment_player("BirdAmbienceAudio", "res://assets/audio/birds_ambience.wav", -22.0, 65.0)
    insects_audio = _make_environment_player("NightInsectsAudio", "res://assets/audio/night_insects.wav", -25.0, 55.0)
    thunder_audio = _make_environment_player("ThunderAudio", "res://assets/audio/thunder.wav", -12.0, 90.0, false)
    lightning_light = OmniLight3D.new()
    lightning_light.name = "WeatherLightningFlash"
    lightning_light.light_color = Color(0.72, 0.82, 1.0)
    lightning_light.light_energy = 0.0
    lightning_light.omni_range = 150.0
    lightning_light.shadow_enabled = false
    lightning_light.visible = false
    add_child(lightning_light)

func _make_environment_player(player_name: String, path: String, volume: float, max_distance_value: float, loop_stream: bool = true) -> AudioStreamPlayer3D:
    var player := AudioStreamPlayer3D.new()
    player.name = player_name
    player.volume_db = volume
    player.max_distance = max_distance_value
    player.unit_size = 12.0
    if ResourceLoader.exists(path):
        var stream := load(path)
        player.stream = stream
        if loop_stream and stream is AudioStreamWAV:
            (stream as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_FORWARD
    add_child(player)
    return player

func _apply_weather_visuals(delta: float) -> void:
    var blend := 1.0
    if weather_transition_left > 0.0:
        blend = clampf(weather_transition_elapsed / maxf(weather_transition_seconds, 0.01), 0.0, 1.0)
    var start_rain := _rain_strength(transition_start_weather, transition_start_intensity)
    var target_rain := _rain_strength(target_weather, target_intensity)
    var rain_amount := lerpf(start_rain, target_rain, blend)
    if weather_transition_left <= 0.0:
        rain_amount = _rain_strength(weather_state, weather_intensity)
    # Godot 4.3 rejects particle amount 0 even while emission is disabled.
    # Keep a valid bounded pool and use `emitting` as the sole dry-weather switch.
    rain_particles.amount = maxi(1, int(round(lerpf(1.0, 420.0, rain_amount))))
    rain_particles.emitting = rain_amount > 0.03
    var player := get_tree().get_first_node_in_group("player") as Node3D
    if player != null:
        rain_particles.global_position = player.global_position + Vector3(0.0, 10.0, 0.0)
        rain_particles.emitting = rain_particles.emitting and not bool(player.get_meta("inside_building", false))
    if rain_audio != null and rain_audio.stream != null:
        if rain_amount > 0.08 and not rain_audio.playing:
            rain_audio.play()
        elif rain_amount <= 0.08 and rain_audio.playing:
            rain_audio.stop()
        rain_audio.volume_db = lerpf(-26.0, -9.0, rain_amount)
    if world_environment != null and world_environment.environment != null:
        var env := world_environment.environment
        var start_fog := _fog_strength(transition_start_weather, transition_start_intensity)
        var target_fog := _fog_strength(target_weather, target_intensity)
        var fog_factor := lerpf(start_fog, target_fog, blend)
        if weather_transition_left <= 0.0:
            fog_factor = _fog_strength(weather_state, weather_intensity)
        env.fog_density = lerpf(base_fog_density, 0.012, fog_factor)
        if sky_material != null:
            var cloud_factor := _cloud_strength(weather_state, weather_intensity)
            if weather_transition_left > 0.0:
                cloud_factor = lerpf(_cloud_strength(transition_start_weather, transition_start_intensity), _cloud_strength(target_weather, target_intensity), blend)
            var night_top := Color(0.018, 0.035, 0.09)
            var night_horizon := Color(0.10, 0.13, 0.22)
            var daylight_top := night_top.lerp(base_sky_top, daylight_factor)
            var daylight_horizon := night_horizon.lerp(base_sky_horizon, daylight_factor)
            sky_material.sky_top_color = daylight_top.lerp(Color(0.20, 0.23, 0.28), cloud_factor * 0.42)
            sky_material.sky_horizon_color = daylight_horizon.lerp(Color(0.43, 0.47, 0.50), cloud_factor * 0.42)
    if sun != null and rain_amount > 0.02:
        sun.light_energy = minf(sun.light_energy, 1.0 - 0.35 * rain_amount)

func _rain_strength(state: String, intensity: float) -> float:
    var factor := 0.0
    if state == WEATHER_LIGHT_RAIN:
        factor = 0.35
    elif state == WEATHER_HEAVY_RAIN:
        factor = 0.78
    elif state == WEATHER_THUNDERSTORM:
        factor = 1.0
    return factor * intensity

func _fog_strength(state: String, intensity: float) -> float:
    if state == WEATHER_FOG:
        return 0.72 * intensity
    if state in [WEATHER_OVERCAST, WEATHER_HEAVY_RAIN, WEATHER_THUNDERSTORM]:
        return 0.18 * intensity
    return 0.0

func _cloud_strength(state: String, intensity: float) -> float:
    if state == WEATHER_PARTLY_CLOUDY:
        return 0.28 * intensity
    if state in [WEATHER_OVERCAST, WEATHER_LIGHT_RAIN, WEATHER_HEAVY_RAIN, WEATHER_THUNDERSTORM]:
        return 0.72 * intensity
    return 0.0

func _update_wet_surfaces() -> void:
    var blend := 1.0
    if weather_transition_left > 0.0:
        blend = clampf(weather_transition_elapsed / maxf(weather_transition_seconds, 0.01), 0.0, 1.0)
    var wet := lerpf(_rain_strength(transition_start_weather, transition_start_intensity), _rain_strength(target_weather, target_intensity), blend)
    if weather_transition_left <= 0.0:
        wet = _rain_strength(weather_state, weather_intensity)
    wet *= 0.92
    if absf(wet - last_wet_value) >= 0.015:
        last_wet_value = wet
        for road in get_tree().get_nodes_in_group("city_road_surfaces"):
            var road_meshes: Array[Node] = []
            if road is MeshInstance3D:
                road_meshes.append(road)
            elif road is Node:
                road_meshes = (road as Node).find_children("*", "MeshInstance3D", true, false)
            for mesh_candidate in road_meshes:
                var mesh_node := mesh_candidate as MeshInstance3D
                if mesh_node == null:
                    continue
                var road_id := mesh_node.get_instance_id()
                if not road_original_materials.has(road_id):
                    road_original_materials[road_id] = mesh_node.material_override
                var original := road_original_materials[road_id] as Material
                if original is StandardMaterial3D:
                    if not road_wet_materials.has(road_id):
                        road_wet_materials[road_id] = (original as StandardMaterial3D).duplicate()
                    var material := road_wet_materials[road_id] as StandardMaterial3D
                    material.roughness = lerpf((original as StandardMaterial3D).roughness, 0.28, wet)
                    material.albedo_color = (original as StandardMaterial3D).albedo_color.lerp(Color(0.10, 0.12, 0.14), wet * 0.24)
                    mesh_node.material_override = material if wet > 0.01 else original
        for channel in get_tree().get_nodes_in_group("drainage_channels"):
            if not channel is MeshInstance3D:
                continue
            var channel_mesh := channel as MeshInstance3D
            var channel_id := channel_mesh.get_instance_id()
            if not drainage_original_materials.has(channel_id):
                drainage_original_materials[channel_id] = channel_mesh.material_override
            var channel_original := drainage_original_materials[channel_id] as Material
            if channel_original is StandardMaterial3D:
                if not drainage_wet_materials.has(channel_id):
                    drainage_wet_materials[channel_id] = (channel_original as StandardMaterial3D).duplicate()
                var runoff_material := drainage_wet_materials[channel_id] as StandardMaterial3D
                runoff_material.albedo_color = (channel_original as StandardMaterial3D).albedo_color.lerp(Color(0.035, 0.16, 0.21), wet * 0.85)
                runoff_material.roughness = lerpf((channel_original as StandardMaterial3D).roughness, 0.22, wet)
                channel_mesh.material_override = runoff_material if wet > 0.02 else channel_original
            channel.set_meta("runoff_intensity", wet)
    for vehicle in get_tree().get_nodes_in_group("drivable_vehicles"):
        if not vehicle is Node:
            continue
        var wheels := vehicle.find_children("*", "VehicleWheel3D", true, false)
        for wheel in wheels:
            if not wheel is VehicleWheel3D:
                continue
            var wheel_id := wheel.get_instance_id()
            if not vehicle_base_grip.has(wheel_id):
                vehicle_base_grip[wheel_id] = (wheel as VehicleWheel3D).wheel_friction_slip
            var base_grip := float(vehicle_base_grip[wheel_id])
            (wheel as VehicleWheel3D).wheel_friction_slip = base_grip * (1.0 - wet_grip_loss_max * wet)

func _update_environment_audio(delta: float) -> void:
    var player := get_tree().get_first_node_in_group("player") as Node3D
    if player == null:
        return
    var inside := bool(player.get_meta("inside_building", false))
    var audio_players: Array[AudioStreamPlayer3D] = [rain_audio, wind_audio, river_audio, birds_audio, insects_audio, thunder_audio]
    for audio_player in audio_players:
        if audio_player != null:
            audio_player.global_position = player.global_position
    var rain_active := rain_particles.emitting and not inside
    _set_loop_audio(rain_audio, rain_active, -25.0 + 15.0 * weather_intensity)
    var wind_strength := 0.12
    if weather_state in [WEATHER_OVERCAST, WEATHER_LIGHT_RAIN, WEATHER_HEAVY_RAIN, WEATHER_THUNDERSTORM]:
        wind_strength = maxf(wind_strength, weather_intensity * 0.75)
    _set_loop_audio(wind_audio, not inside and wind_strength > 0.08, -31.0 + wind_strength * 11.0)
    var near_water := false
    for water_area in get_tree().get_nodes_in_group("water_areas"):
        if water_area is Node3D and player.global_position.distance_to((water_area as Node3D).global_position) < 62.0:
            near_water = true
            break
    _set_loop_audio(river_audio, near_water and not inside, -24.0)
    var world := get_tree().get_first_node_in_group("city_world")
    var hour := float(world.get("city_time_hours")) if world != null else 12.0
    _set_loop_audio(birds_audio, not inside and hour >= 5.5 and hour < 19.0 and weather_state != WEATHER_THUNDERSTORM, -24.0)
    _set_loop_audio(insects_audio, not inside and (hour >= 19.0 or hour < 5.0), -27.0)
    if weather_state == WEATHER_THUNDERSTORM and not inside:
        lightning_clock += delta
        if lightning_clock >= rng.randf_range(8.0, 18.0):
            lightning_clock = 0.0
            lightning_flash_left = 0.22
            lightning_light.global_position = player.global_position + Vector3(0.0, 22.0, 0.0)
            lightning_light.visible = true
            lightning_light.light_energy = 5.5
            if thunder_audio.stream != null:
                thunder_audio.play()
    else:
        lightning_clock = 0.0
    if lightning_flash_left > 0.0:
        lightning_flash_left = maxf(0.0, lightning_flash_left - delta)
        lightning_light.light_energy = 5.5 * (lightning_flash_left / 0.22)
        if lightning_flash_left <= 0.0:
            lightning_light.visible = false
            lightning_light.light_energy = 0.0

func _set_loop_audio(player: AudioStreamPlayer3D, active: bool, volume: float) -> void:
    if player == null or player.stream == null:
        return
    player.volume_db = volume
    if active and not player.playing:
        player.play()
    elif not active and player.playing:
        player.stop()

func _update_wind(delta: float) -> void:
    wind_clock += delta
    wind_update_clock += delta
    if wind_update_clock < 0.12:
        return
    wind_update_clock = 0.0
    var strength := 0.004
    if weather_state in [WEATHER_OVERCAST, WEATHER_LIGHT_RAIN, WEATHER_HEAVY_RAIN, WEATHER_THUNDERSTORM]:
        strength += 0.012 * weather_intensity
    for vegetation in get_tree().get_nodes_in_group("wind_vegetation"):
        if vegetation is Node3D:
            (vegetation as Node3D).rotation.z = sin(wind_clock * 0.7 + float(vegetation.get_instance_id() % 17)) * strength

func _update_wildlife_and_citizens() -> void:
    var rain := _rain_strength(weather_state, weather_intensity)
    if weather_state == last_npc_weather and absf(rain - last_npc_rain) < 0.04:
        return
    last_npc_weather = weather_state
    last_npc_rain = rain
    for citizen in get_tree().get_nodes_in_group("ambient_citizens"):
        if citizen is Node:
            citizen.set_meta("environment_weather", weather_state)
            citizen.set_meta("environment_rain_intensity", rain)
    for traffic in get_tree().get_nodes_in_group("ai_traffic_vehicles"):
        if traffic is Node:
            traffic.set_meta("environment_weather", weather_state)
            traffic.set_meta("environment_rain_intensity", rain)
