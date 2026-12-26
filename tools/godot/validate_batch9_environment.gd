extends SceneTree

const MAIN_SCENE := "res://scenes/main.tscn"
const WEATHER_STATES := ["clear", "partly_cloudy", "overcast", "light_rain", "heavy_rain", "thunderstorm", "fog"]

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var packed := load(MAIN_SCENE) as PackedScene
    if packed == null:
        _fail("Main scene failed to load.")
        return
    var root := packed.instantiate()
    if root == null:
        _fail("Main scene failed to instantiate.")
        return
    root.name = "Batch9ValidationRoot"
    get_root().add_child(root)
    current_scene = root
    await process_frame
    await process_frame
    var world_environment := root.get_node_or_null("WorldEnvironment") as WorldEnvironment
    var sun := root.get_node_or_null("DirectionalLight3D") as DirectionalLight3D
    var simulation := get_first_node_in_group("environment_simulation")
    var world := get_first_node_in_group("city_world")
    var player := get_first_node_in_group("player")
    if world_environment == null or sun == null or simulation == null or world == null or player == null:
        _fail("Environment integration is missing WorldEnvironment, sun, simulation, city clock or player.")
        return
    var energies: Array[float] = []
    for hour in [0.0, 6.0, 12.0, 18.0]:
        world.call("set_city_time", hour)
        await process_frame
        energies.append(sun.light_energy)
    if energies[2] <= energies[0] or energies[2] <= energies[1] or energies[2] <= energies[3]:
        _fail("Solar lighting does not distinguish midday from dawn, dusk and night.")
        return
    var rain_particles := simulation.get_node_or_null("RainParticles") as GPUParticles3D
    if rain_particles == null:
        _fail("Weather particle system is missing.")
        return
    if simulation.find_children("SharedWeatherCloud_*", "MeshInstance3D", true, false).size() != 6:
        _fail("Moving cloud layer is incomplete.")
        return
    if get_nodes_in_group("environment_street_lights").is_empty():
        _fail("No switchable street lights are registered.")
        return
    if get_nodes_in_group("wind_vegetation").is_empty():
        _fail("No vegetation is registered for shared wind response.")
        return
    if get_nodes_in_group("city_road_surfaces").is_empty():
        _fail("Weather simulation cannot find the existing road surface group.")
        return
    if simulation.get_node_or_null("EnvironmentalRainAudio") == null or simulation.get_node_or_null("ThunderAudio") == null:
        _fail("Original weather audio players are missing.")
        return
    var wildlife := get_nodes_in_group("wildlife_actors")
    if wildlife.size() < 5:
        _fail("Rural livestock are not registered as proximity-activated wildlife actors.")
        return
    for animal in wildlife:
        if not animal is CharacterBody3D or animal.get_node_or_null("WildlifeCollision") == null:
            _fail("A wildlife actor is missing its efficient collision body.")
            return
    simulation.set("weather_transition_seconds", 0.1)
    for state in WEATHER_STATES:
        if not simulation.call("set_weather", state, 0.8):
            _fail("Weather state rejected: " + state)
            return
        await create_timer(0.15).timeout
        await process_frame
    var saved: Dictionary = simulation.call("get_save_state")
    if saved.get("target_weather", "") != "fog":
        _fail("Weather transition state was not retained for saving.")
        return
    simulation.call("restore_save_state", saved)
    if str(simulation.get("target_weather")) != "fog":
        _fail("Weather state did not restore.")
        return
    var camera := player.get_node_or_null("CameraPivot/Camera3D") as Camera3D
    var pivot := player.get_node_or_null("CameraPivot") as Node3D
    if camera == null or pivot == null or camera.near > 0.1 or camera.far < 1000.0:
        _fail("Camera clipping planes are outside the established safe range.")
        return
    for pitch_degrees in [-70.0, -45.0, 0.0, 45.0, 70.0]:
        pivot.rotation.x = deg_to_rad(pitch_degrees)
        player.call("_update_camera_collision")
        camera.force_update_transform()
        if not camera.global_position.is_finite():
            _fail("Camera position became invalid at pitch " + str(pitch_degrees))
            return
        if camera.global_position.y < player.global_position.y + 0.30:
            _fail("Camera crossed the player ground-clearance plane at pitch " + str(pitch_degrees))
            return
        await process_frame
        await process_frame
        var frame_image := get_root().get_texture().get_image()
        if frame_image == null or frame_image.is_empty():
            _fail("Camera rendered no frame at pitch " + str(pitch_degrees))
            return
        var visible_samples := 0
        var sample_step_x := maxi(1, int(frame_image.get_width() / 18))
        var sample_step_y := maxi(1, int(frame_image.get_height() / 12))
        for y in range(int(frame_image.get_height() * 0.20), int(frame_image.get_height() * 0.80), sample_step_y):
            for x in range(int(frame_image.get_width() * 0.20), int(frame_image.get_width() * 0.80), sample_step_x):
                var pixel := frame_image.get_pixel(x, y)
                if pixel.r + pixel.g + pixel.b > 0.12:
                    visible_samples += 1
        if visible_samples < 5:
            _fail("Rendered view is effectively black at pitch " + str(pitch_degrees))
            return
    print("BATCH 9 ENVIRONMENT ACCEPTANCE PASSED: persistent world clock, solar lighting, seven weather states, rain particles, weather save/restore and camera pitch clearance verified.")
    quit(0)

func _fail(message: String) -> void:
    push_error("BATCH 9 ENVIRONMENT ACCEPTANCE FAILED: " + message)
    quit(1)
