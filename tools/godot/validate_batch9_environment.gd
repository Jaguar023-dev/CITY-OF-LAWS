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
    var player := get_first_node_in_group("player") as Node3D
    if world_environment == null or sun == null or simulation == null or world == null or player == null:
        _fail("Environment integration is missing WorldEnvironment, sun, simulation, city clock or player.")
        return

    # Day/night and actual street-light state.
    var energies: Array[float] = []
    var street_lights := get_nodes_in_group("environment_street_lights")
    if street_lights.is_empty():
        _fail("No switchable street lights are registered.")
        return
    for hour in [0.0, 6.0, 12.0, 18.0]:
        world.call("set_city_time", hour)
        await process_frame
        energies.append(sun.light_energy)
        if hour == 0.0 and not _any_light_visible(street_lights):
            _fail("Street lights did not switch on at night.")
            return
        if hour == 12.0 and _any_light_visible(street_lights):
            _fail("Street lights remained on at midday.")
            return
    if energies[2] <= energies[0] or energies[2] <= energies[1] or energies[2] <= energies[3]:
        _fail("Solar lighting does not distinguish midday from dawn, dusk and night.")
        return

    # Weather states and valid rain particle pool in both wet and dry states.
    var rain_particles := simulation.get_node_or_null("RainParticles") as GPUParticles3D
    if rain_particles == null:
        _fail("Weather particle system is missing.")
        return
    if simulation.find_children("SharedWeatherCloud_*", "MeshInstance3D", true, false).size() != 6:
        _fail("Moving cloud layer is incomplete.")
        return
    simulation.set("weather_transition_seconds", 0.1)
    for state in WEATHER_STATES:
        if not simulation.call("set_weather", state, 0.8):
            _fail("Weather state rejected: " + state)
            return
        await create_timer(0.18).timeout
        await process_frame
        if rain_particles.amount < 1:
            _fail("Rain particle pool became invalid in " + state + ".")
            return
        if state in ["heavy_rain", "thunderstorm"] and not rain_particles.emitting:
            _fail("Rain particles did not emit during " + state + ".")
            return
        if state == "clear" and rain_particles.emitting:
            _fail("Rain particles continued emitting in clear weather.")
            return

    # Wet-road appearance and real player-vehicle wheel grip response.
    var road_group := get_nodes_in_group("city_road_surfaces")
    if road_group.is_empty():
        _fail("Weather simulation cannot find the existing road surface group.")
        return
    var vehicles := get_nodes_in_group("drivable_vehicles")
    if vehicles.is_empty():
        _fail("No drivable vehicles available for wet-grip acceptance.")
        return
    var vehicle := vehicles[0]
    var wheels := vehicle.find_children("*", "VehicleWheel3D", true, false)
    if wheels.is_empty():
        _fail("Drivable vehicle has no physical wheels.")
        return
    var test_wheel := wheels[0] as VehicleWheel3D
    var dry_grip := test_wheel.wheel_friction_slip
    simulation.call("set_weather", "heavy_rain", 1.0)
    await create_timer(0.2).timeout
    await process_frame
    var wet_grip := test_wheel.wheel_friction_slip
    if wet_grip >= dry_grip or wet_grip < dry_grip * 0.85:
        _fail("Wet weather did not apply the expected conservative wheel-grip reduction.")
        return
    simulation.call("set_weather", "clear", 1.0)
    await create_timer(0.2).timeout
    await process_frame
    if test_wheel.wheel_friction_slip < dry_grip * 0.98:
        _fail("Wheel grip did not recover after rain cleared.")
        return

    # Wind must visibly affect registered vegetation rather than merely having a group.
    var vegetation := get_nodes_in_group("wind_vegetation")
    if vegetation.is_empty() or not vegetation[0] is Node3D:
        _fail("No wind-responsive vegetation is registered.")
        return
    var wind_tree := vegetation[0] as Node3D
    simulation.set("wind_clock", 1.7)
    simulation.call("_update_wind", 0.35)
    var wind_before := wind_tree.rotation.z
    simulation.set("wind_clock", 3.4)
    simulation.call("_update_wind", 0.35)
    var wind_after := wind_tree.rotation.z
    if is_equal_approx(wind_before, wind_after):
        _fail("Wind simulation did not change a vegetation transform.")
        return

    # Wildlife movement and proximity activation.
    var wildlife := get_nodes_in_group("wildlife_actors")
    if wildlife.size() < 5:
        _fail("Expected five rural livestock wildlife actors.")
        return
    var animal := wildlife[0] as CharacterBody3D
    if animal == null or animal.get_node_or_null("WildlifeCollision") == null:
        _fail("Wildlife actor lacks its physical collision body.")
        return
    var saved_animal_transform := animal.global_transform
    animal.global_position = player.global_position + Vector3(3.0, 0.0, 0.0)
    animal.set("destination", animal.global_position + Vector3(3.0, 0.0, 0.0))
    animal.set("idle_left", 0.0)
    var animal_start := animal.global_position
    await create_timer(1.0).timeout
    if not bool(animal.get("active_near_player")) or animal.global_position.distance_to(animal_start) < 0.12:
        _fail("Nearby wildlife did not activate and move.")
        return
    animal.global_transform = saved_animal_transform

    # NPC weather reaction: select an eligible outdoor worker and verify shelter intent.
    var shelter_citizen: Node
    for citizen in get_nodes_in_group("ambient_citizens"):
        if citizen is Node and str(citizen.get("occupation")) in ["Construction worker", "Road worker", "Delivery rider", "Market vendor", "Trader"] and posmod(hash(str(citizen.get("citizen_name"))), 3) == 0:
            shelter_citizen = citizen
            break
    if shelter_citizen == null:
        _fail("No eligible outdoor worker is available for shelter-response testing.")
        return
    var outside_door: Node3D
    var nearest_door_distance := INF
    for door in get_nodes_in_group("core_building_doors"):
        if door is Node3D and not bool(door.get("inside_door")):
            var door_outside_position: Vector3 = (door as Node3D).get("outside_position") as Vector3
            var distance: float = shelter_citizen.global_position.distance_to(door_outside_position)
            if distance < nearest_door_distance:
                nearest_door_distance = distance
                outside_door = door as Node3D
    if outside_door == null:
        _fail("No public building entrance is available for NPC shelter response.")
        return
    var saved_citizen_position: Vector3 = shelter_citizen.global_position
    shelter_citizen.global_position = outside_door.get("outside_position")
    shelter_citizen.set_meta("environment_rain_intensity", 0.9)
    shelter_citizen.call("_update_weather_shelter")
    var shelter_reaction := str(shelter_citizen.get_meta("weather_reaction", ""))
    if shelter_reaction not in ["seeking_shelter", "sheltered_from_rain"] or not bool(shelter_citizen.get("weather_sheltering")):
        _fail("Outdoor NPC did not begin a heavy-rain shelter response.")
        return
    if shelter_reaction == "sheltered_from_rain" and not bool(shelter_citizen.get("inside_building")):
        _fail("NPC reported sheltering without entering the building.")
        return
    shelter_citizen.global_position = saved_citizen_position
    shelter_citizen.set_meta("environment_rain_intensity", 0.0)
    shelter_citizen.call("_update_weather_shelter")

    # Real light nodes on player vehicles and AI traffic.
    var test_vehicle := vehicle as Node
    test_vehicle.call("set_environment_night", true)
    if not _all_named_lights_visible(test_vehicle, "Headlight_*"):
        _fail("Player vehicle headlights did not illuminate at night.")
        return
    test_vehicle.call("set_environment_night", false)
    if _any_named_lights_visible(test_vehicle, "Headlight_*"):
        _fail("Player vehicle headlights did not switch off during daytime.")
        return
    var traffic := get_nodes_in_group("ai_traffic_vehicles")
    if traffic.is_empty():
        _fail("No AI traffic vehicle is available for headlight acceptance.")
        return
    if not traffic[0].has_method("set_environment_night"):
        _fail("AI traffic vehicle does not expose its environment-night light control.")
        return
    traffic[0].call("set_environment_night", true)
    if not _all_named_lights_visible(traffic[0], "TrafficHeadlight_*"):
        _fail("AI traffic headlights did not illuminate at night.")
        return
    traffic[0].call("set_environment_night", false)
    if _any_named_lights_visible(traffic[0], "TrafficHeadlight_*"):
        _fail("AI traffic headlights remained on during daytime.")
        return

    # Actual offline environmental audio streams and playback state.
    var rain_audio := simulation.get_node_or_null("EnvironmentalRainAudio") as AudioStreamPlayer3D
    var wind_audio := simulation.get_node_or_null("EnvironmentalWindAudio") as AudioStreamPlayer3D
    var river_audio := simulation.get_node_or_null("RiverAmbienceAudio") as AudioStreamPlayer3D
    var birds_audio := simulation.get_node_or_null("BirdAmbienceAudio") as AudioStreamPlayer3D
    var insects_audio := simulation.get_node_or_null("NightInsectsAudio") as AudioStreamPlayer3D
    var thunder_audio := simulation.get_node_or_null("ThunderAudio") as AudioStreamPlayer3D
    for audio_player in [rain_audio, wind_audio, river_audio, birds_audio, insects_audio, thunder_audio]:
        if audio_player == null or audio_player.stream == null:
            _fail("An original offline environment audio stream is missing.")
            return
    simulation.call("set_weather", "heavy_rain", 1.0)
    await create_timer(0.2).timeout
    simulation.call("_update_environment_audio", 0.1)
    if not rain_audio.playing or not wind_audio.playing:
        _fail("Rain and wind ambience did not start during outdoor rain.")
        return
    world.call("set_city_time", 22.0)
    await process_frame
    simulation.call("_update_environment_audio", 0.1)
    if not insects_audio.playing:
        _fail("Night insect ambience did not start after sunset.")
        return
    world.call("set_city_time", 12.0)
    simulation.call("set_weather", "clear", 1.0)

    # Real SaveManager file round-trip, including world clock and environment state.
    var save_manager := get_root().get_node_or_null("SaveManager")
    if save_manager == null:
        _fail("SaveManager autoload is unavailable.")
        return
    world.call("set_city_time", 16.25)
    simulation.call("set_weather", "fog", 0.83)
    await create_timer(0.2).timeout
    # The live city clock advances continuously; capture its exact value at save time
    # instead of comparing the serialized value to the earlier requested hour.
    var expected_city_hour := float(world.get("city_time_hours"))
    var expected_environment: Dictionary = simulation.call("get_save_state")
    if not save_manager.call("save_game", player):
        _fail("SaveManager failed to write a local save file.")
        return
    var loaded: Dictionary = save_manager.call("load_game")
    var loaded_environment: Dictionary = loaded.get("environment_state", {})
    if loaded_environment.get("target_weather", "") != expected_environment.get("target_weather", ""):
        _fail("Save file weather mismatch: expected " + str(expected_environment.get("target_weather", "<missing>")) + ", loaded " + str(loaded_environment.get("target_weather", "<missing>")) + ".")
        return
    var loaded_city_hour := float(loaded.get("city_time_hours", -1.0))
    if not is_equal_approx(loaded_city_hour, expected_city_hour):
        _fail("Save file city clock mismatch: expected " + str(expected_city_hour) + ", loaded " + str(loaded_city_hour) + ".")
        return
    simulation.call("set_weather", "clear", 0.0)
    world.call("set_city_time", 9.0)
    # SaveManager restores the world through call_deferred(). Pause only the
    # continuously advancing city clock while asserting the exact restored hour;
    # otherwise normal frame progression makes this deterministic test flaky.
    var world_was_processing := world.is_processing()
    world.set_process(false)
    save_manager.call("apply_saved_mission", loaded)
    await process_frame
    await process_frame
    var restored_city_hour := float(world.get("city_time_hours"))
    var restored_weather := str(simulation.get("target_weather"))
    world.set_process(world_was_processing)
    if restored_weather != str(expected_environment.get("target_weather", "")) or not is_equal_approx(restored_city_hour, expected_city_hour):
        _fail("SaveManager restoration mismatch: expected weather " + str(expected_environment.get("target_weather", "")) + ", got " + restored_weather + "; expected city hour " + str(expected_city_hour) + ", got " + str(restored_city_hour) + ".")
        return

    # Player, vehicle and aircraft camera contexts must each present a live rendered frame.
    var player_camera := player.get_node_or_null("CameraPivot/Camera3D") as Camera3D
    var player_pivot := player.get_node_or_null("CameraPivot") as Node3D
    if player_camera == null or player_pivot == null or player_camera.near > 0.1 or player_camera.far < 1000.0:
        _fail("Player camera clipping planes are outside the safe range.")
        return
    for pitch_degrees in [-70.0, -45.0, 0.0, 45.0, 70.0]:
        player_pivot.rotation.x = deg_to_rad(pitch_degrees)
        player.call("_update_camera_collision")
        if not await _check_rendered_camera("on-foot pitch " + str(pitch_degrees)):
            return
    player_pivot.rotation.x = 0.0

    # Enter a drivable vehicle and verify its active camera renders.
    var vehicle_node := vehicle as Node
    if vehicle_node.has_method("enter_vehicle") and vehicle_node.call("enter_vehicle", player):
        await process_frame
        var driving_camera := vehicle_node.get_node_or_null("DrivingCameraPivot/DrivingCamera") as Camera3D
        if driving_camera == null or not await _check_rendered_camera("driving"):
            _fail("Driving camera did not render a usable frame.")
            return
        vehicle_node.call("exit_vehicle")
        await process_frame
    else:
        _fail("Could not enter the test vehicle for camera acceptance.")
        return

    # Aircraft are streamed in by the airport when the player approaches it.
    # The normal spawn point is outside that activation radius, so explicitly
    # visit the airport in this test instead of assuming aircraft exist at startup.
    var airport_nodes := get_nodes_in_group("airport_system")
    if airport_nodes.is_empty():
        _fail("Airport aviation system is missing; cannot activate aircraft for camera acceptance.")
        return
    var airport_player_position := player.global_position
    player.global_position = Vector3(640.0, 1.0, -320.0)
    for _frame in range(4):
        await physics_frame
    var airport := airport_nodes[0]
    if not bool(airport.get("airport_active")):
        _fail("Airport did not activate when the camera test moved the player into its streaming radius.")
        return
    var aircrafts := get_nodes_in_group("playable_aircraft")
    if aircrafts.is_empty():
        _fail("Airport activated but did not provide a player-operated aircraft for camera acceptance.")
        return
    var aircraft := aircrafts[0]
    if not aircraft.has_method("enter_cockpit") or not aircraft.call("enter_cockpit", player):
        _fail("Could not enter the aircraft cockpit for camera acceptance.")
        return
    await process_frame
    var cockpit_camera := aircraft.get("cockpit_camera") as Camera3D
    if cockpit_camera == null or not cockpit_camera.current or not await _check_rendered_camera("aircraft cockpit"):
        _fail("Aircraft cockpit camera did not render a usable frame.")
        return
    aircraft.call("exit_cockpit")
    await process_frame
    player.global_position = airport_player_position

    print("BATCH 9 ENVIRONMENT ACCEPTANCE PASSED: day/night and street lights; seven weather states with valid rain particles; wet grip and recovery; wind-driven vegetation; moving wildlife; NPC shelter reaction; player/AI headlights; environmental audio playback; real save/load restoration; on-foot, vehicle and aircraft camera rendering.")
    quit(0)

func _any_light_visible(nodes: Array) -> bool:
    for node in nodes:
        if node is OmniLight3D and (node as OmniLight3D).visible:
            return true
    return false

func _all_named_lights_visible(node: Node, pattern: String) -> bool:
    var lights := node.find_children(pattern, "SpotLight3D", true, false)
    if lights.is_empty():
        return false
    for light in lights:
        if not (light as SpotLight3D).visible:
            return false
    return true

func _any_named_lights_visible(node: Node, pattern: String) -> bool:
    for light in node.find_children(pattern, "SpotLight3D", true, false):
        if (light as SpotLight3D).visible:
            return true
    return false

func _check_rendered_camera(context: String) -> bool:
    await process_frame
    await process_frame
    var camera := get_root().get_viewport().get_camera_3d()
    if camera == null or not camera.current:
        _fail("No current camera during " + context + " test.")
        return false
    var frame_image := get_root().get_texture().get_image()
    if frame_image == null or frame_image.is_empty():
        _fail("Camera rendered no frame during " + context + ".")
        return false
    var visible_samples := 0
    var sample_step_x := maxi(1, int(frame_image.get_width() / 18))
    var sample_step_y := maxi(1, int(frame_image.get_height() / 12))
    for y in range(int(frame_image.get_height() * 0.20), int(frame_image.get_height() * 0.80), sample_step_y):
        for x in range(int(frame_image.get_width() * 0.20), int(frame_image.get_width() * 0.80), sample_step_x):
            var pixel := frame_image.get_pixel(x, y)
            if pixel.r + pixel.g + pixel.b > 0.12:
                visible_samples += 1
    if visible_samples < 5:
        _fail("Rendered view is effectively black during " + context + ".")
        return false
    return true

func _fail(message: String) -> void:
    push_error("BATCH 9 ENVIRONMENT ACCEPTANCE FAILED: " + message)
    quit(1)
