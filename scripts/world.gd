extends Node3D
class_name CityWorld

const WorldLayout = preload("res://scripts/mwangaza_world_layout.gd")
const MeshBoundsUtils = preload("res://scripts/mesh_bounds_utils.gd")
const TransportNetwork = preload("res://scripts/transport_network.gd")
const BLOCK_SPACING: float = 18.0
const ROAD_WIDTH: float = 8.0

var rng := RandomNumberGenerator.new()
var city_time_hours: float = 8.0
var city_time_accumulator: float = 0.0
var external_house_scene: PackedScene
var external_office_scene: PackedScene
var external_commercial_scene: PackedScene
var external_realistic_building_scene: PackedScene
var external_hospital_scene: PackedScene
var external_skyscraper_scene: PackedScene
var external_apartment_tower_scene: PackedScene
var external_small_apartment_scene: PackedScene
var external_grocery_scene: PackedScene
var external_supermarket_scene: PackedScene
var external_police_station_scene: PackedScene
var external_guard_tower_scene: PackedScene
var external_fire_station_scene: PackedScene
var external_army_base_scene: PackedScene
var external_barracks_scene: PackedScene

func _ready() -> void:
    add_to_group("city_world")
    rng.seed = 20261221
    var house_resource = load("res://assets/external/buildings/1-kanal-house.glb")
    if house_resource is PackedScene:
        external_house_scene = house_resource
    var office_resource = load("res://assets/external/buildings/modern-office-building.glb")
    if office_resource is PackedScene:
        external_office_scene = office_resource
    var commercial_resource = load("res://assets/external/buildings/modern-commercial-building.glb")
    if commercial_resource is PackedScene:
        external_commercial_scene = commercial_resource
    var realistic_resource = load("res://assets/external/buildings/realistic-city-building.glb")
    if realistic_resource is PackedScene:
        external_realistic_building_scene = realistic_resource
    var hospital_resource = load("res://assets/external/buildings/hospital-building.glb")
    if hospital_resource is PackedScene:
        external_hospital_scene = hospital_resource
    var skyscraper_resource = load("res://assets/external/buildings/modern-office-skyscraper.glb")
    if skyscraper_resource is PackedScene:
        external_skyscraper_scene = skyscraper_resource
    var apartment_tower_resource = load("res://assets/external/buildings/apartment-tower-block.glb")
    if apartment_tower_resource is PackedScene:
        external_apartment_tower_scene = apartment_tower_resource
    var small_apartment_resource = load("res://assets/external/buildings/small-apartment-building.glb")
    if small_apartment_resource is PackedScene:
        external_small_apartment_scene = small_apartment_resource
    var grocery_resource = load("res://assets/external/buildings/corner-grocery-store.glb")
    if grocery_resource is PackedScene:
        external_grocery_scene = grocery_resource
    var supermarket_resource = load("res://assets/external/buildings/supermarket-building.glb")
    if supermarket_resource is PackedScene:
        external_supermarket_scene = supermarket_resource
    var police_station_resource = load("res://assets/external/security/facilities/police-station-lod1.glb")
    if police_station_resource is PackedScene:
        external_police_station_scene = police_station_resource
    var guard_tower_resource = load("res://assets/external/security/facilities/military-guard-tower-lod1.glb")
    if guard_tower_resource is PackedScene:
        external_guard_tower_scene = guard_tower_resource
    var fire_station_resource = load("res://assets/external/security/facilities/fire-station-lod1.glb")
    if fire_station_resource is PackedScene:
        external_fire_station_scene = fire_station_resource
    var army_base_resource = load("res://assets/external/security/military/army-base.glb")
    if army_base_resource is PackedScene:
        external_army_base_scene = army_base_resource
    var barracks_resource = load("res://assets/external/security/military/military-barracks-building.glb")
    if barracks_resource is PackedScene:
        external_barracks_scene = barracks_resource
    _build_ground()
    _build_roads()
    _build_core_connectors()
    var highway_network := Node3D.new()
    highway_network.name = "HighwayInterchanges"
    highway_network.set_script(load("res://scripts/highway_network.gd"))
    add_child(highway_network)
    var transport_infrastructure := Node3D.new()
    transport_infrastructure.name = "TransportInfrastructure"
    transport_infrastructure.set_script(load("res://scripts/transport_infrastructure.gd"))
    add_child(transport_infrastructure)
    _build_city_blocks()
    _build_landmarks()
    _build_security_landmarks()
    _build_street_furniture()
    _create_pedestrian_navigation()
    _spawn_terminal_attendant()
    _spawn_ambient_population()
    _create_transit_passenger_manager()
    _create_crowd_performance_manager()
    _spawn_city_traffic()
    _spawn_player_vehicle_fleet()
    _create_population_simulation()
    _build_sunrise_guest_house()
    var six_category_layer := Node3D.new()
    six_category_layer.set_script(load("res://scripts/six_category_expansion.gd"))
    add_child(six_category_layer)
    var emergency_services := Node3D.new()
    emergency_services.name = "EmergencyServices"
    emergency_services.set_script(load("res://scripts/emergency_services.gd"))
    add_child(emergency_services)
    var institutional_operations := Node3D.new()
    institutional_operations.name = "InstitutionalOperations"
    institutional_operations.set_script(load("res://scripts/institutional_operations.gd"))
    add_child(institutional_operations)
    var city_audio := Node.new()
    city_audio.name = "CityAudioManager"
    city_audio.set_script(load("res://scripts/audio_manager.gd"))
    add_child(city_audio)

    # Batch 9 environment simulation shares the existing city clock, roads, vehicles and NPCs.
    var environment_simulation := Node3D.new()
    environment_simulation.name = "EnvironmentSimulation"
    environment_simulation.set_script(load("res://scripts/environment_simulation.gd"))
    add_child(environment_simulation)

    # Nearby outer districts are streamed from the single authoritative layout.
    var district_streamer := Node3D.new()
    district_streamer.name = "WorldDistrictStreamer"
    district_streamer.set_script(load("res://scripts/world_streamer.gd"))
    add_child(district_streamer)

    # The railway is a persistent world system, independent of district streaming.
    var railway_system := Node3D.new()
    railway_system.name = "MwangazaRailwaySystem"
    railway_system.set_script(load("res://scripts/railway_system.gd"))
    add_child(railway_system)

    # Batch 6 airport is placed in the existing airport district and shares the city world.
    var airport_system := Node3D.new()
    airport_system.name = "MwangazaInternationalAirport"
    airport_system.set_script(load("res://scripts/airport_aviation_system.gd"))
    add_child(airport_system)


func get_transport_map_data() -> Dictionary:
    # Batch 3's map reads this exact registry used by the constructed world.
    return TransportNetwork.get_map_data()


func set_city_time(hour: float) -> void:
    city_time_hours = fposmod(hour, 24.0)
    city_time_accumulator = 0.0
    for citizen in get_tree().get_nodes_in_group("ambient_citizens"):
        if citizen.has_method("set_city_hour"):
            citizen.call("set_city_hour", city_time_hours)

func _process(delta: float) -> void:
    # A complete local day passes in 72 real minutes. The clock advances smoothly,
    # while NPC schedules are refreshed at a low 15-second cadence for Android.
    city_time_hours = fposmod(city_time_hours + delta / 180.0, 24.0)
    city_time_accumulator += delta
    if city_time_accumulator >= 15.0:
        city_time_accumulator = fposmod(city_time_accumulator, 15.0)
        for citizen in get_tree().get_nodes_in_group("ambient_citizens"):
            citizen.set_city_hour(city_time_hours)

func _create_pedestrian_navigation() -> void:
    var navigation := Node.new()
    navigation.name = "PedestrianNavigation"
    navigation.set_script(load("res://scripts/pedestrian_navigation.gd"))
    add_child(navigation)

func _create_transit_passenger_manager() -> void:
    var transit_manager := Node.new()
    transit_manager.name = "TransitPassengerManager"
    transit_manager.set_script(load("res://scripts/transit_passenger_manager.gd"))
    add_child(transit_manager)

func _create_crowd_performance_manager() -> void:
    var crowd_manager := Node.new()
    crowd_manager.name = "CrowdPerformanceManager"
    crowd_manager.set_script(load("res://scripts/crowd_performance_manager.gd"))
    add_child(crowd_manager)

func _create_population_simulation() -> void:
    var population_system := Node.new()
    population_system.name = "PopulationSimulation"
    population_system.set_script(load("res://scripts/population_simulation.gd"))
    add_child(population_system)

func _spawn_city_traffic() -> void:
    var traffic := Node3D.new()
    traffic.name = "CityTraffic"
    traffic.set_script(load("res://scripts/traffic_manager.gd"))
    add_child(traffic)

func _spawn_player_vehicle_fleet() -> void:
    var fleet := Node3D.new()
    fleet.name = "PlayerVehicleFleet"
    fleet.set_script(load("res://scripts/vehicle_spawn_manager.gd"))
    add_child(fleet)

func _spawn_ambient_population() -> void:
    var citizen_script: Script = load("res://scripts/ambient_citizen.gd")
    var population := [
        {"name":"Amina","job":"Market vendor","home":Vector3(-50.0,0.0,-13.0),"work":Vector3(-27.0,0.0,4.6),"leisure":Vector3(-9.0,0.0,9.0),"skin":Color(0.34,0.20,0.13),"clothes":Color(0.55,0.20,0.12)},
        {"name":"Peter","job":"Delivery rider","home":Vector3(50.0,0.0,-13.0),"work":Vector3(45.0,0.0,4.6),"leisure":Vector3(9.0,0.0,9.0),"skin":Color(0.22,0.12,0.08),"clothes":Color(0.12,0.25,0.48)},
        {"name":"Grace","job":"Office clerk","home":Vector3(-50.0,0.0,-31.0),"work":Vector3(9.0,0.0,-13.5),"leisure":Vector3(9.0,0.0,-9.0),"skin":Color(0.40,0.25,0.17),"clothes":Color(0.28,0.31,0.38)},
        {"name":"Samuel","job":"Mechanic","home":Vector3(50.0,0.0,31.0),"work":Vector3(45.0,0.0,2.5),"leisure":Vector3(9.0,0.0,27.0),"skin":Color(0.29,0.16,0.10),"clothes":Color(0.25,0.34,0.20)},
        {"name":"Lydia","job":"Nurse","home":Vector3(-32.0,0.0,50.0),"work":Vector3(-9.0,0.0,40.5),"leisure":Vector3(-9.0,0.0,27.0),"skin":Color(0.36,0.21,0.14),"clothes":Color(0.72,0.75,0.78)},
        {"name":"Joseph","job":"Taxi operator","home":Vector3(32.0,0.0,-50.0),"work":Vector3(-27.0,0.0,22.5),"leisure":Vector3(9.0,0.0,-27.0),"skin":Color(0.25,0.14,0.09),"clothes":Color(0.64,0.52,0.22)},
        {"name":"Miriam","job":"Shop assistant","home":Vector3(-50.0,0.0,50.0),"work":Vector3(-27.0,0.0,2.8),"leisure":Vector3(-9.0,0.0,45.0),"skin":Color(0.43,0.27,0.18),"clothes":Color(0.38,0.19,0.35)},
        {"name":"David","job":"Construction worker","home":Vector3(50.0,0.0,-50.0),"work":Vector3(27.0,0.0,-45.0),"leisure":Vector3(9.0,0.0,-45.0),"skin":Color(0.31,0.18,0.12),"clothes":Color(0.70,0.39,0.12)},
        {"name":"Esther","job":"Student","home":Vector3(-45.0,0.0,-27.0),"work":Vector3(9.0,0.0,-31.5),"leisure":Vector3(-9.0,0.0,-9.0),"skin":Color(0.37,0.23,0.15),"clothes":Color(0.22,0.32,0.48)},
        {"name":"Michael","job":"Security guard","home":Vector3(45.0,0.0,27.0),"work":Vector3(27.0,0.0,22.5),"leisure":Vector3(9.0,0.0,27.0),"skin":Color(0.24,0.13,0.08),"clothes":Color(0.10,0.15,0.20)}
    ]
    for data in population:
        var citizen := CharacterBody3D.new()
        citizen.set_script(citizen_script)
        citizen.set("citizen_name", data.name)
        citizen.set("occupation", data.job)
        citizen.set("home_position", data.home)
        citizen.set("work_position", data.work)
        citizen.set("leisure_position", data.leisure)
        citizen.set("skin_color", data.skin)
        citizen.set("clothing_color", data.clothes)
        citizen.position = data.home
        add_child(citizen)

    # Add a larger, mixed population using the same licensed rigged humans.
    # Residents are placed on sidewalk strips and their daily routes stay on those strips.
    var sidewalk_x: Array[float] = [-59.0, -49.0, -41.0, -31.0, -23.0, -13.0, -5.0, 5.0, 13.0, 23.0, 31.0, 41.0, 49.0, 59.0]
    var sidewalk_z: Array[float] = [-45.0, -27.0, -9.0, 9.0, 27.0, 45.0]
    var extra_jobs: Array[String] = ["Nurse", "Doctor", "Shop assistant", "Office clerk", "Mechanic", "Student", "Security guard", "Market vendor", "Trader", "Delivery rider", "Teacher", "Driver", "Road worker", "Construction worker"]
    var extra_names: Array[String] = ["Wanjiku", "Brian", "Njeri", "Kevin", "Faith", "Daniel", "Zawadi", "Eric", "Mercy", "Collins", "Asha", "Noah", "Ruth", "Dennis", "Imani", "Victor", "Joy", "Hassan", "Alice", "Moses", "Beatrice", "Ethan", "Miriam", "Felix", "Naomi", "Patrick", "Leah", "George", "Diana", "Isaac"]
    var extra_skin: Array[Color] = [Color(0.25,0.14,0.09), Color(0.34,0.20,0.13), Color(0.42,0.27,0.18), Color(0.29,0.16,0.10), Color(0.37,0.23,0.15)]
    var extra_clothes: Array[Color] = [Color(0.18,0.30,0.46), Color(0.52,0.22,0.16), Color(0.24,0.36,0.25), Color(0.62,0.52,0.22), Color(0.34,0.25,0.43), Color(0.72,0.72,0.68)]
    for extra_index in range(30):
        var side_x := sidewalk_x[extra_index % sidewalk_x.size()]
        var side_z := sidewalk_z[int(extra_index / sidewalk_x.size()) % sidewalk_z.size()]
        var home := Vector3(side_x, 0.0, side_z)
        var work := Vector3(side_x, 0.0, clampf(side_z + 18.0, -55.0, 55.0))
        var leisure := Vector3(side_x, 0.0, clampf(side_z - 18.0, -55.0, 55.0))
        var citizen := CharacterBody3D.new()
        citizen.set_script(citizen_script)
        citizen.set("citizen_name", extra_names[extra_index])
        citizen.set("occupation", extra_jobs[extra_index % extra_jobs.size()])
        citizen.set("home_position", home)
        citizen.set("work_position", work)
        citizen.set("leisure_position", leisure)
        citizen.set("skin_color", extra_skin[extra_index % extra_skin.size()])
        citizen.set("clothing_color", extra_clothes[extra_index % extra_clothes.size()])
        citizen.position = home
        add_child(citizen)

    _spawn_district_citizens()

func _spawn_district_citizens() -> void:
    var citizen_script: Script = load("res://scripts/ambient_citizen.gd")
    var first_names: Array[String] = ["Amina", "Peter", "Grace", "Samuel", "Lydia", "Joseph", "Miriam", "David", "Esther", "Michael", "Nia", "Daniel", "Wanjiku", "Brian", "Njeri", "Kevin", "Faith", "Zawadi", "Eric", "Mercy", "Collins", "Asha", "Noah", "Ruth", "Dennis", "Imani", "Victor", "Joy", "Hassan", "Alice", "Moses", "Beatrice", "Ethan", "Naomi", "Patrick", "Leah"]
    var surnames: Array[String] = ["Okello", "Mwangi", "Kamau", "Achieng", "Kiptoo", "Wanjiru", "Otieno", "Njeri", "Barasa", "Mutua", "Omondi", "Kariuki", "Muthoni", "Abdi", "Maina", "Chebet"]
    var jobs: Array[String] = ["Market vendor", "Delivery rider", "Office clerk", "Mechanic", "Nurse", "Taxi operator", "Shop assistant", "Construction worker", "Student", "Security guard", "Teacher", "Doctor", "Trader", "Driver", "Road worker", "Engineer"]
    var skin_palette: Array[Color] = [Color(0.25,0.14,0.09), Color(0.34,0.20,0.13), Color(0.42,0.27,0.18), Color(0.29,0.16,0.10), Color(0.37,0.23,0.15), Color(0.46,0.30,0.20)]
    var clothing_palette: Array[Color] = [Color(0.18,0.30,0.46), Color(0.52,0.22,0.16), Color(0.24,0.36,0.25), Color(0.62,0.52,0.22), Color(0.34,0.25,0.43), Color(0.72,0.72,0.68), Color(0.20,0.38,0.42), Color(0.48,0.36,0.22)]
    var citizen_index: int = 0
    for district in WorldLayout.get_districts():
        var grid: Vector2i = district["grid"]
        var center := Vector3(float(grid.x) * WorldLayout.CHUNK_SIZE, 0.0, float(grid.y) * WorldLayout.CHUNK_SIZE)
        var sidewalk_offset: float = ROAD_WIDTH * 0.5 + 1.0 if str(district.get("kind", "")) == "core" else WorldLayout.PRIMARY_ROAD_WIDTH * 0.5 + 2.0
        for slot in range(8):
            var side: int = slot % 4
            var along: float = -82.0 if slot < 4 else 82.0
            var home := center
            if side == 0:
                home += Vector3(sidewalk_offset, 0.0, along)
            elif side == 1:
                home += Vector3(-sidewalk_offset, 0.0, along)
            elif side == 2:
                home += Vector3(along, 0.0, sidewalk_offset)
            else:
                home += Vector3(along, 0.0, -sidewalk_offset)
            var work := home
            var leisure := home
            if side < 2:
                work.z = center.z + clampf(along + 22.0, -132.0, 132.0)
                leisure.z = center.z + clampf(along - 22.0, -132.0, 132.0)
            else:
                work.x = center.x + clampf(along + 22.0, -132.0, 132.0)
                leisure.x = center.x + clampf(along - 22.0, -132.0, 132.0)
            var citizen := CharacterBody3D.new()
            citizen.set_script(citizen_script)
            citizen.set("citizen_name", "%s %s %03d" % [first_names[citizen_index % first_names.size()], surnames[(citizen_index * 7) % surnames.size()], citizen_index + 1])
            citizen.set_meta("crowd_generated", true)
            citizen.set_meta("district_id", str(district.get("id", "")))
            citizen.set("occupation", jobs[(citizen_index * 5) % jobs.size()])
            citizen.set("home_position", home)
            citizen.set("work_position", work)
            citizen.set("leisure_position", leisure)
            citizen.set("skin_color", skin_palette[citizen_index % skin_palette.size()])
            citizen.set("clothing_color", clothing_palette[(citizen_index * 3) % clothing_palette.size()])
            citizen.set("enable_conversations", false)
            citizen.set("use_low_detail_model", true)
            citizen.set("walking_speed", rng.randf_range(0.85, 1.25))
            citizen.position = home
            add_child(citizen)
            citizen_index += 1

    # Add 32 more residents to the central sidewalks, giving the core a denser
    # pedestrian presence while preserving the 8-per-district distribution.
    var core_center := Vector3.ZERO
    for extra_slot in range(32):
        var side: int = extra_slot % 4
        var along: float = -70.0 + float(extra_slot / 4) * 18.0
        var home := core_center
        if side == 0:
            home += Vector3(ROAD_WIDTH * 0.5 + 1.0, 0.0, along)
        elif side == 1:
            home += Vector3(-ROAD_WIDTH * 0.5 - 1.0, 0.0, along)
        elif side == 2:
            home += Vector3(along, 0.0, ROAD_WIDTH * 0.5 + 1.0)
        else:
            home += Vector3(along, 0.0, -ROAD_WIDTH * 0.5 - 1.0)
        var work := home
        var leisure := home
        if side < 2:
            work.z += 14.0
            leisure.z -= 14.0
        else:
            work.x += 14.0
            leisure.x -= 14.0
        var citizen := CharacterBody3D.new()
        citizen.set_script(citizen_script)
        citizen.set("citizen_name", "%s %s %03d" % [first_names[citizen_index % first_names.size()], surnames[(citizen_index * 7) % surnames.size()], citizen_index + 1])
        citizen.set_meta("crowd_generated", true)
        citizen.set_meta("district_id", "central_business_district")
        citizen.set("occupation", jobs[(citizen_index * 5) % jobs.size()])
        citizen.set("home_position", home)
        citizen.set("work_position", work)
        citizen.set("leisure_position", leisure)
        citizen.set("skin_color", skin_palette[citizen_index % skin_palette.size()])
        citizen.set("clothing_color", clothing_palette[(citizen_index * 3) % clothing_palette.size()])
        citizen.set("enable_conversations", false)
        citizen.set("use_low_detail_model", true)
        citizen.set("walking_speed", rng.randf_range(0.85, 1.25))
        citizen.position = home
        add_child(citizen)
        citizen_index += 1
    print("Spawned %d additional ready-made district citizens." % citizen_index)

func _build_ground() -> void:
    # One inexpensive continuous ground collider supports the streamed city.
    var world_size: Vector2 = WorldLayout.WORLD_BOUNDS.size
    # Deep safety floor: streamed districts now own their actual ground/terrain
    # collision, so this broad floor must never mask rolling valleys above it.
    var ground := StaticBody3D.new()
    ground.name = "Ground"
    ground.position.y = -8.0
    add_child(ground)
    var mesh := MeshInstance3D.new()
    var plane := PlaneMesh.new()
    plane.size = world_size
    mesh.mesh = plane
    mesh.material_override = _material(Color(0.16, 0.23, 0.18))
    ground.add_child(mesh)
    var collision := CollisionShape3D.new()
    collision.name = "CollisionShape3D"
    var shape := BoxShape3D.new()
    shape.size = Vector3(world_size.x, 0.4, world_size.y)
    collision.shape = shape
    collision.position.y = -0.2
    ground.add_child(collision)

    # The persistent central city is not streamed, so give it its own level floor.
    var core_ground := StaticBody3D.new()
    core_ground.name = "CoreGround"
    core_ground.collision_layer = 1
    core_ground.collision_mask = 1
    var core_mesh := MeshInstance3D.new()
    var core_plane := PlaneMesh.new()
    core_plane.size = Vector2(WorldLayout.CHUNK_SIZE, WorldLayout.CHUNK_SIZE)
    core_mesh.mesh = core_plane
    core_mesh.position.y = 0.012
    core_mesh.material_override = _material(Color(0.16, 0.23, 0.18))
    core_ground.add_child(core_mesh)
    var core_collision := CollisionShape3D.new()
    var core_shape := BoxShape3D.new()
    core_shape.size = Vector3(WorldLayout.CHUNK_SIZE, 0.4, WorldLayout.CHUNK_SIZE)
    core_collision.shape = core_shape
    core_collision.position.y = -0.2
    core_ground.add_child(core_collision)
    add_child(core_ground)

    # Invisible perimeter walls use the exact master world bounds.
    for side in [-1.0, 1.0]:
        var east_west_wall := StaticBody3D.new()
        east_west_wall.name = "WorldBoundaryEast" if side > 0.0 else "WorldBoundaryWest"
        east_west_wall.collision_layer = 1
        east_west_wall.collision_mask = 1
        east_west_wall.position = Vector3(side * (WorldLayout.WORLD_MAX.x - 5.0), 35.0, 0.0)
        var ew_shape := CollisionShape3D.new()
        var ew_box := BoxShape3D.new()
        ew_box.size = Vector3(10.0, 70.0, world_size.y)
        ew_shape.shape = ew_box
        east_west_wall.add_child(ew_shape)
        add_child(east_west_wall)

        var north_south_wall := StaticBody3D.new()
        north_south_wall.name = "WorldBoundarySouth" if side > 0.0 else "WorldBoundaryNorth"
        north_south_wall.collision_layer = 1
        north_south_wall.collision_mask = 1
        north_south_wall.position = Vector3(0.0, 35.0, side * (WorldLayout.WORLD_MAX.y - 5.0))
        var ns_shape := CollisionShape3D.new()
        var ns_box := BoxShape3D.new()
        ns_box.size = Vector3(world_size.x, 70.0, 10.0)
        ns_shape.shape = ns_box
        north_south_wall.add_child(ns_shape)
        add_child(north_south_wall)

func _build_core_connectors() -> void:
    # Bridge the original 320 m city core to the streamed district grid.
    for connector in WorldLayout.get_core_connectors():
        var from: Vector3 = connector["from"]
        var to: Vector3 = connector["to"]
        var direction := to - from
        var width := float(connector.get("width", 14.0))
        var dimensions := Vector3(width,0.16,direction.length())
        if absf(direction.x) > absf(direction.z):
            dimensions = Vector3(direction.length(),0.16,width)
        _road((from + to) * 0.5 + Vector3(0.0,0.055,0.0), dimensions, Color(0.065,0.075,0.082), "city_road_surfaces")

func _build_roads() -> void:
    var road_coordinates: Array[float] = []
    for i in range(-3, 4):
        var road_x: float = float(i) * BLOCK_SPACING
        var road_z: float = float(i) * BLOCK_SPACING
        road_coordinates.append(road_x)
        _road(Vector3(road_x, 0.02, 0.0), Vector3(ROAD_WIDTH, 0.08, 160.0))
        _road(Vector3(0.0, 0.03, road_z), Vector3(160.0, 0.08, ROAD_WIDTH))
    # The streamed districts place local streets at +/-105 m. The persistent
    # central cell is not streamed, so its southern local east-west street must
    # be built here as well. Without this live road deck, traffic entering from
    # the west district meets the exposed end face at x=-148 instead of a
    # continuous carriageway. Keep the same width, thickness and collision layer.
    _road(Vector3(0.0, 0.045, 105.0), Vector3(320.0, 0.14, 8.0), Color(0.095, 0.105, 0.108), "city_road_surfaces")
    # The hospital transfer route uses the matching northern local street.
    # The persistent core is not streamed, so this connection must be built here
    # just like the +105 m street above; keep standard road collision intact.
    _road(Vector3(0.0, 0.045, -105.0), Vector3(320.0, 0.14, 8.0), Color(0.095, 0.105, 0.108), "city_road_surfaces")
    # Complete the matching north-south local streets in the persistent core.
    # Streamed districts create both +/-105 m offsets, but grid ZERO is never
    # streamed; without these two decks vehicles hit the side of the east-west
    # street when following routes through the central junctions.
    _road(Vector3(-105.0, 0.045, 0.0), Vector3(8.0, 0.14, 320.0), Color(0.095, 0.105, 0.108), "city_road_surfaces")
    _road(Vector3(105.0, 0.045, 0.0), Vector3(8.0, 0.14, 320.0), Color(0.095, 0.105, 0.108), "city_road_surfaces")
    # Sidewalks stop at every perpendicular carriageway instead of covering
    # intersections and hiding the actual road collision.
    for road_coordinate in road_coordinates:
        for side_value in [-1.0,1.0]:
            var side: float = float(side_value)
            _build_core_sidewalk_line(true,road_coordinate + side * (ROAD_WIDTH * 0.5 + 1.0),road_coordinates)
            _build_core_sidewalk_line(false,road_coordinate + side * (ROAD_WIDTH * 0.5 + 1.0),road_coordinates)
    _build_core_pedestrian_crossings(road_coordinates)
    _build_divided_expressways()
    # Broken centre lines make the road network legible from street level.
    for lane in range(-3, 4):
        for segment in range(-7, 8):
            var mark_z := segment * 10.0
            _road(Vector3(lane * BLOCK_SPACING, 0.075, mark_z), Vector3(0.16, 0.025, 4.2), Color(0.82, 0.78, 0.60))
            var mark_x := segment * 10.0
            _road(Vector3(mark_x, 0.075, lane * BLOCK_SPACING), Vector3(4.2, 0.025, 0.16), Color(0.82, 0.78, 0.60))

func _build_core_pedestrian_crossings(road_coordinates: Array[float]) -> void:
    # Two MultiMeshes draw zebra crossings at every CBD junction without
    # creating hundreds of individual draw calls on Android.
    var horizontal_batch := MultiMesh.new()
    horizontal_batch.transform_format = MultiMesh.TRANSFORM_3D
    var horizontal_mesh := BoxMesh.new()
    horizontal_mesh.size = Vector3(ROAD_WIDTH, 0.025, 0.22)
    horizontal_batch.mesh = horizontal_mesh
    var vertical_batch := MultiMesh.new()
    vertical_batch.transform_format = MultiMesh.TRANSFORM_3D
    var vertical_mesh := BoxMesh.new()
    vertical_mesh.size = Vector3(0.22, 0.025, ROAD_WIDTH)
    vertical_batch.mesh = vertical_mesh
    var crossing_count := road_coordinates.size() * road_coordinates.size() * 2 * 3
    horizontal_batch.instance_count = crossing_count
    vertical_batch.instance_count = crossing_count
    var horizontal_index := 0
    var vertical_index := 0
    for road_x in road_coordinates:
        for road_z in road_coordinates:
            for side in [-1.0, 1.0]:
                for stripe in [-1.0, 0.0, 1.0]:
                    var z_position: float = float(road_z) + side * (ROAD_WIDTH * 0.5 + 1.0) + stripe * 0.48
                    horizontal_batch.set_instance_transform(horizontal_index, Transform3D(Basis(), Vector3(float(road_x), 0.15, z_position)))
                    horizontal_index += 1
                    var x_position: float = float(road_x) + side * (ROAD_WIDTH * 0.5 + 1.0) + stripe * 0.48
                    vertical_batch.set_instance_transform(vertical_index, Transform3D(Basis(), Vector3(x_position, 0.15, float(road_z))))
                    vertical_index += 1
    var material := _material(Color(0.91, 0.88, 0.76))
    var horizontal := MultiMeshInstance3D.new()
    horizontal.name = "CBDZebraCrossingsEastWest"
    horizontal.multimesh = horizontal_batch
    horizontal.material_override = material
    horizontal.add_to_group("pedestrian_crossing_markings")
    add_child(horizontal)
    var vertical := MultiMeshInstance3D.new()
    vertical.name = "CBDZebraCrossingsNorthSouth"
    vertical.multimesh = vertical_batch
    vertical.material_override = material
    vertical.add_to_group("pedestrian_crossing_markings")
    add_child(vertical)

func _build_core_sidewalk_line(vertical: bool, fixed_position: float, crossing_coordinates: Array[float]) -> void:
    var body := StaticBody3D.new()
    body.name = "CoreSidewalkCollision"
    body.position = Vector3(fixed_position,0.0,0.0) if vertical else Vector3(0.0,0.0,fixed_position)
    body.collision_layer = 1
    body.collision_mask = 1
    body.add_to_group("city_sidewalk_collision")
    var multimesh := MultiMesh.new()
    multimesh.transform_format = MultiMesh.TRANSFORM_3D
    var unit_box := BoxMesh.new()
    unit_box.size = Vector3.ONE
    multimesh.mesh = unit_box
    multimesh.instance_count = crossing_coordinates.size() + 1
    var visual := MultiMeshInstance3D.new()
    visual.name = "CoreSidewalkSegments"
    visual.multimesh = multimesh
    visual.add_to_group("city_sidewalks")
    visual.material_override = _material(Color(0.39,0.39,0.36))
    body.add_child(visual)
    var cursor: float = -80.0
    var instance_index: int = 0
    for crossing in crossing_coordinates:
        var segment_end: float = crossing - ROAD_WIDTH * 0.5
        if segment_end > cursor:
            _add_core_sidewalk_segment(body,multimesh,instance_index,vertical,(cursor + segment_end) * 0.5,segment_end - cursor)
            instance_index += 1
        cursor = maxf(cursor,crossing + ROAD_WIDTH * 0.5)
    if cursor < 80.0:
        _add_core_sidewalk_segment(body,multimesh,instance_index,vertical,(cursor + 80.0) * 0.5,80.0 - cursor)
    add_child(body)

func _add_core_sidewalk_segment(body: StaticBody3D, multimesh: MultiMesh, instance_index: int, vertical: bool, center: float, length: float) -> void:
    if length <= 0.1:
        return
    var dimensions := Vector3(2.0,0.12,length) if vertical else Vector3(length,0.12,2.0)
    var offset := Vector3(0.0,0.045,center) if vertical else Vector3(center,0.045,0.0)
    multimesh.set_instance_transform(instance_index,Transform3D(Basis.from_scale(dimensions),offset))
    var collision := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = dimensions
    collision.shape = shape
    collision.position = offset
    body.add_child(collision)

func _build_divided_expressways() -> void:
    # Four 160 m expressway legs, each with two independent 7 m carriageways.
    # The 1.5 m median and outer safety rails are physically collidable.
    var asphalt := Color(0.055, 0.065, 0.075)
    var lane_paint := Color(0.91, 0.89, 0.78)
    var edge_paint := Color(0.93, 0.78, 0.36)
    var concrete := Color(0.43, 0.46, 0.45)
    for side in [-1.0, 1.0]:
        var horizontal_center: float = float(side) * 70.0
        var vertical_center: float = float(side) * 70.0
        for direction in [-1.0, 1.0]:
            var horizontal_z: float = horizontal_center + float(direction) * 4.25
            var vertical_x: float = vertical_center + float(direction) * 4.25
            _road(Vector3(0.0, 0.045, horizontal_z), Vector3(160.0, 0.16, 7.0), asphalt, "expressway_surfaces")
            _road(Vector3(vertical_x, 0.045, 0.0), Vector3(7.0, 0.16, 160.0), asphalt, "expressway_surfaces")
            # Dashed lane divider and continuous outer/inner edge lines.
            for segment in range(-7, 8):
                var mark := float(segment) * 10.0
                _road(Vector3(mark, 0.137, horizontal_z), Vector3(4.5, 0.025, 0.13), lane_paint)
                _road(Vector3(vertical_x, 0.137, mark), Vector3(0.13, 0.025, 4.5), lane_paint)
            _road(Vector3(0.0, 0.139, horizontal_center + direction * 7.55), Vector3(160.0, 0.025, 0.16), edge_paint)
            _road(Vector3(vertical_center + direction * 7.55, 0.139, 0.0), Vector3(0.16, 0.025, 160.0), edge_paint)

        # Segmented median barriers and outer crash rails protect the
        # carriageways, but the perpendicular expressway arms are at-grade.
        # The end segments at +/-63 m crossed the other road's live lanes
        # (including the median), creating invisible walls across four of
        # the eight traffic paths. Leave the full junction throat open;
        # ramp guardrails protect the adjoining curved connectors.
        for segment in range(8):
            if segment == 0 or segment == 7:
                continue
            var along := -63.0 + float(segment) * 18.0
            _solid_barrier(Vector3(along, 0.48, horizontal_center), Vector3(12.0, 0.82, 0.32), concrete, "ExpresswayMedianBarrier")
            _solid_barrier(Vector3(horizontal_center, 0.48, along), Vector3(0.32, 0.82, 12.0), concrete, "ExpresswayMedianBarrier")
            for rail_side in [-1.0, 1.0]:
                _solid_barrier(Vector3(along, 0.38, horizontal_center + rail_side * 8.0), Vector3(12.0, 0.58, 0.20), concrete, "ExpresswayGuardrail")
                _solid_barrier(Vector3(horizontal_center + rail_side * 8.0, 0.38, along), Vector3(0.20, 0.58, 12.0), concrete, "ExpresswayGuardrail")

func _solid_barrier(pos: Vector3, dimensions: Vector3, color: Color, group_name: String) -> void:
    var body := StaticBody3D.new()
    body.name = group_name
    body.position = pos
    body.collision_layer = 1
    body.collision_mask = 1
    body.add_to_group("expressway_barriers")
    var mesh := MeshInstance3D.new()
    var box := BoxMesh.new()
    box.size = dimensions
    mesh.mesh = box
    mesh.material_override = _material(color)
    body.add_child(mesh)
    var collision := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = dimensions
    collision.shape = shape
    body.add_child(collision)
    add_child(body)

func _road(pos: Vector3, size: Vector3, color: Color = Color(0.075, 0.085, 0.095), group_name: String = "") -> void:
    var road := MeshInstance3D.new()
    var box := BoxMesh.new()
    box.size = size
    road.mesh = box
    road.material_override = _material(color)
    if group_name != "":
        road.add_to_group(group_name)
    var needs_physics := (size.x >= 6.0 and size.z >= 6.0 and size.y >= 0.07) or group_name == "city_sidewalks"
    if needs_physics:
        var road_body := StaticBody3D.new()
        road_body.name = "SidewalkCollision" if group_name == "city_sidewalks" else "RoadSurfaceCollision"
        if group_name == "city_sidewalks":
            road_body.add_to_group("city_sidewalk_collision")
        else:
            road_body.add_to_group("city_road_surfaces")
        if group_name != "":
            road_body.add_to_group(group_name)
        road_body.position = pos
        road_body.add_child(road)
        var road_collision := CollisionShape3D.new()
        var road_shape := BoxShape3D.new()
        road_shape.size = size
        road_collision.shape = road_shape
        road_body.add_child(road_collision)
        add_child(road_body)
    else:
        road.position = pos
        add_child(road)

func _build_city_blocks() -> void:
    for x in range(-3, 3):
        for z in range(-3, 3):
            # Keep dedicated plots clear for the central tower, civic buildings,
            # bus terminal and Sunrise Guest House.
            if (x == 0 and z == -1) or (x == 1 and z == 1) or (x == -2 and z == 1) or (x == 2 and z == 2) or (x == -2 and z == 0) or (x == -1 and z == 2) or (x == 0 and z == -2) or (x == 2 and z == 0):
                continue
            for n in range(1):
                var h := rng.randf_range(5.0, 25.0)
                var w := rng.randf_range(5.0, 8.0)
                var d := rng.randf_range(5.0, 8.0)
                var plot_position := Vector3(x * BLOCK_SPACING + BLOCK_SPACING * 0.5, 0.0, z * BLOCK_SPACING + BLOCK_SPACING * 0.5)
                var curated_scene: PackedScene = null
                var curated_name := ""
                var curated_height := 10.0
                if x == -3 and z == -3:
                    curated_scene = external_skyscraper_scene
                    curated_name = "Mwangaza Glass Office Tower"
                    curated_height = 15.0
                elif x == 1 and z == -3:
                    curated_scene = external_apartment_tower_scene
                    curated_name = "Mwangaza Apartment Tower"
                    curated_height = 15.0
                elif x == 2 and z == -2:
                    curated_scene = external_small_apartment_scene
                    curated_name = "Mwangaza Residential Apartments"
                    curated_height = 11.0
                elif x == -3 and z == 0:
                    curated_scene = external_hospital_scene
                    curated_name = "Mwangaza General Hospital"
                    curated_height = 10.0
                elif x == -3 and z == 2:
                    curated_scene = external_grocery_scene
                    curated_name = "Corner Grocery Market"
                    curated_height = 9.5
                elif x == 1 and z == 2:
                    curated_scene = external_supermarket_scene
                    curated_name = "Mwangaza Supermarket"
                    curated_height = 7.0
                if curated_scene != null:
                    _place_external_building(curated_scene, curated_name, plot_position, curated_height)
                    continue
                # Populate most remaining plots with varied textured CC0 architecture.
                var architecture_choices: Array[PackedScene] = []
                for candidate in [external_office_scene, external_commercial_scene, external_realistic_building_scene, external_apartment_tower_scene, external_small_apartment_scene, external_grocery_scene, external_supermarket_scene]:
                    if candidate != null:
                        architecture_choices.append(candidate)
                if not architecture_choices.is_empty() and rng.randf() < 0.90:
                    var selected_architecture := architecture_choices[rng.randi_range(0, architecture_choices.size() - 1)]
                    var selected_height := rng.randf_range(8.0, 13.0)
                    _place_external_building(selected_architecture, "Mwangaza Mixed-Use Building", plot_position, selected_height)
                    continue
                # Use a licensed, textured residential GLB for selected street-facing houses.
                # Keep the existing authored facade kit as a safe fallback for all other plots.
                if external_house_scene != null and n == 0 and rng.randf() < 0.35:
                    var imported_house := external_house_scene.instantiate() as Node3D
                    if imported_house != null:
                        imported_house.name = "MwangazaResidentialHouse"
                        imported_house.position = plot_position
                        imported_house.scale = Vector3.ONE * 4.2
                        add_child(imported_house)
                        var house_collision := StaticBody3D.new()
                        house_collision.name = "ResidentialHouseCollision"
                        house_collision.position = plot_position
                        var house_shape := CollisionShape3D.new()
                        var house_box := BoxShape3D.new()
                        house_box.size = Vector3(8.0, 5.2, 8.0)
                        house_shape.shape = house_box
                        house_shape.position.y = 2.6
                        house_collision.add_child(house_shape)
                        add_child(house_collision)
                        continue
                # A small curated share of blocks use imported CC0 textured architecture.
                # Mint's models are delivered as compact miniatures; scale uniformly to city size.
                var architecture_scene: PackedScene = null
                if n == 0 and external_office_scene != null and (x == 1 and z == -2 or x == -1 and z == -1):
                    architecture_scene = external_office_scene
                elif n == 0 and external_commercial_scene != null and (x == 2 and z == -1 or x == -2 and z == -1):
                    architecture_scene = external_commercial_scene
                if architecture_scene != null:
                    var imported_building := architecture_scene.instantiate() as Node3D
                    if imported_building != null:
                        imported_building.name = "ImportedTexturedArchitecture"
                        imported_building.position = plot_position
                        imported_building.scale = Vector3.ONE * 10.0
                        add_child(imported_building)
                        var imported_collision := StaticBody3D.new()
                        imported_collision.position = plot_position + Vector3(0.0, 9.5, 0.0)
                        var imported_shape := CollisionShape3D.new()
                        var imported_box := BoxShape3D.new()
                        imported_box.size = Vector3(18.0, 19.0, 16.0)
                        imported_shape.shape = imported_box
                        imported_collision.add_child(imported_shape)
                        add_child(imported_collision)
                        continue
                var building := StaticBody3D.new()
                building.position = Vector3(plot_position.x, h / 2.0, plot_position.z)
                add_child(building)
                var mesh := MeshInstance3D.new()
                var box := BoxMesh.new()
                box.size = Vector3(w, h, d)
                mesh.mesh = box
                mesh.material_override = _material(Color(rng.randf_range(0.22, 0.48), rng.randf_range(0.25, 0.48), rng.randf_range(0.28, 0.52)))
                building.add_child(mesh)
                var collision := CollisionShape3D.new()
                var shape := BoxShape3D.new()
                shape.size = box.size
                collision.shape = shape
                building.add_child(collision)
                _decorate_building(building, Vector3(w, h, d))

func _place_external_building(scene: PackedScene, label: String, plot_position: Vector3, target_height: float) -> void:
    var model_root := scene.instantiate() as Node3D
    if model_root == null:
        push_warning("Could not instantiate architecture model: " + label)
        return
    model_root.name = label.replace(" ", "") + "GLB"
    var bounds: AABB = MeshBoundsUtils.get_local_bounds(model_root)
    if bounds.size.y < 0.01:
        push_warning("Architecture model has no measurable mesh bounds: " + label)
        model_root.queue_free()
        return
    var factor := minf(target_height / bounds.size.y, 9.5 / maxf(bounds.size.x, bounds.size.z))
    model_root.scale = Vector3.ONE * factor
    model_root.position = plot_position + Vector3(0.0, -bounds.position.y * factor, 0.0)
    add_child(model_root)

    # One conservative static collider follows the imported model's measured footprint.
    var collider := StaticBody3D.new()
    collider.name = label.replace(" ", "") + "Collision"
    collider.position = plot_position + Vector3(
        (bounds.position.x + bounds.size.x * 0.5) * factor,
        bounds.size.y * factor * 0.5,
        (bounds.position.z + bounds.size.z * 0.5) * factor
    )
    var collision := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = Vector3(maxf(2.5, bounds.size.x * factor * 0.86), bounds.size.y * factor, maxf(2.5, bounds.size.z * factor * 0.86))
    collision.shape = shape
    collider.add_child(collision)
    add_child(collider)

    var footprint := Vector3(bounds.size.x * factor, bounds.size.y * factor, bounds.size.z * factor)
    _add_accessible_interior(label, plot_position, footprint)

func _decorate_building(building: StaticBody3D, dimensions: Vector3) -> void:
    var width := dimensions.x
    var height := dimensions.y
    var depth := dimensions.z
    # A restrained facade kit: window reveals, lintels, sills and floor bands.
    # Reuse a small number of meshes so the city remains practical on mobile.
    var floor_count := clampi(int(height / 3.2), 1, 5)
    var columns := clampi(int(width / 3.0), 1, 2)
    var glass := _material(Color(0.075, 0.17, 0.22), 0.2)
    glass.metallic = 0.28
    glass.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
    var frame := _material(Color(0.72, 0.68, 0.59), 0.78)
    var dark := _material(Color(0.10, 0.12, 0.13), 0.65)
    var sill := _material(Color(0.32, 0.34, 0.34), 0.88)

    for floor_index in range(floor_count):
        var y := -height * 0.5 + 1.65 + floor_index * 3.0
        if y > height * 0.5 - 0.55:
            continue
        for column in range(columns):
            var x := -width * 0.5 + (column + 0.5) * width / columns
            var window_width := minf(1.45, width / float(columns) * 0.58)
            var window_height := 1.35
            var z := -depth * 0.5 - 0.055
            _add_facade_panel(building, Vector3(x, y, z), Vector3(window_width, window_height, 0.045), glass)
            # Four-piece frame and a centre mullion create a recognisable glazed window.
            _add_facade_panel(building, Vector3(x - window_width * 0.5 - 0.045, y, z - 0.025), Vector3(0.09, window_height + 0.16, 0.09), frame)
            _add_facade_panel(building, Vector3(x + window_width * 0.5 + 0.045, y, z - 0.025), Vector3(0.09, window_height + 0.16, 0.09), frame)
            _add_facade_panel(building, Vector3(x, y - window_height * 0.5 - 0.045, z - 0.03), Vector3(window_width + 0.18, 0.09, 0.10), sill)
            _add_facade_panel(building, Vector3(x, y + window_height * 0.5 + 0.045, z - 0.025), Vector3(window_width + 0.18, 0.09, 0.09), frame)
            _add_facade_panel(building, Vector3(x, y, z - 0.055), Vector3(0.035, window_height, 0.025), frame)

        if floor_index > 0:
            _add_facade_panel(building, Vector3(0.0, -height * 0.5 + floor_index * 3.0 + 0.08, -depth * 0.5 - 0.035), Vector3(width * 0.96, 0.12, 0.10), frame)

    # Ground-floor glazing, a dark entrance and a projecting shop canopy.
    var storefront := MeshInstance3D.new()
    var storefront_mesh := BoxMesh.new()
    storefront_mesh.size = Vector3(minf(width * 0.72, 4.2), 1.8, 0.07)
    storefront.mesh = storefront_mesh
    storefront.position = Vector3(0.0, -height * 0.5 + 1.05, -depth * 0.5 - 0.06)
    storefront.material_override = glass
    building.add_child(storefront)

    var entrance := MeshInstance3D.new()
    var entrance_mesh := BoxMesh.new()
    entrance_mesh.size = Vector3(0.82, 1.85, 0.09)
    entrance.mesh = entrance_mesh
    entrance.position = Vector3(width * 0.28, -height * 0.5 + 0.95, -depth * 0.5 - 0.11)
    entrance.material_override = dark
    building.add_child(entrance)
    _add_facade_panel(building, Vector3(width * 0.28, -height * 0.5 + 1.92, -depth * 0.5 - 0.15), Vector3(1.05, 0.10, 0.12), frame)

    if width > 6.0:
        var canopy := MeshInstance3D.new()
        var canopy_mesh := BoxMesh.new()
        canopy_mesh.size = Vector3(minf(width * 0.82, 5.4), 0.16, 1.0)
        canopy.mesh = canopy_mesh
        canopy.position = Vector3(0.0, -height * 0.5 + 2.0, -depth * 0.5 - 0.45)
        canopy.material_override = _material(Color(0.12, 0.29, 0.23))
        building.add_child(canopy)
        _add_facade_panel(building, Vector3(0.0, -height * 0.5 + 1.48, -depth * 0.5 - 0.91), Vector3(minf(width * 0.82, 5.4), 0.07, 0.07), dark)

    # Parapet and compact rooftop service equipment.
    _add_facade_panel(building, Vector3(0.0, height * 0.5 + 0.22, -depth * 0.5), Vector3(width, 0.42, 0.22), frame)
    if height > 9.0:
        var rooftop_unit := MeshInstance3D.new()
        var unit_mesh := BoxMesh.new()
        unit_mesh.size = Vector3(1.3, 0.85, 1.0)
        rooftop_unit.mesh = unit_mesh
        rooftop_unit.position = Vector3(width * 0.22, height * 0.5 + 0.55, depth * 0.18)
        rooftop_unit.material_override = dark
        building.add_child(rooftop_unit)

func _add_facade_panel(parent: Node3D, panel_position: Vector3, panel_size: Vector3, material: Material) -> void:
    var panel := MeshInstance3D.new()
    var panel_mesh := BoxMesh.new()
    panel_mesh.size = panel_size
    panel.mesh = panel_mesh
    panel.position = panel_position
    panel.material_override = material
    parent.add_child(panel)

func _build_street_furniture() -> void:
    for index in range(-3, 4):
        for offset in [-1, 1]:
            var lamp_x: float = index * BLOCK_SPACING + offset * 6.0
            var lamp_z := -62.0
            _build_street_lamp(Vector3(lamp_x, 0.0, lamp_z))
            _build_street_lamp(Vector3(lamp_x, 0.0, 62.0))
        for offset in [-1, 1]:
            var tree_x: float = index * BLOCK_SPACING + offset * 6.5
            _build_tree(Vector3(tree_x, 0.0, -66.0))
            _build_tree(Vector3(tree_x, 0.0, 66.0))

func _build_street_lamp(position: Vector3) -> void:
    var pole := MeshInstance3D.new()
    var pole_mesh := CylinderMesh.new()
    pole_mesh.top_radius = 0.055
    pole_mesh.bottom_radius = 0.085
    pole_mesh.height = 5.2
    pole.mesh = pole_mesh
    pole.position = position + Vector3(0.0, 2.6, 0.0)
    pole.material_override = _material(Color(0.16, 0.18, 0.18), 0.48)
    add_child(pole)
    var arm := MeshInstance3D.new()
    var arm_mesh := BoxMesh.new()
    arm_mesh.size = Vector3(0.85, 0.07, 0.07)
    arm.mesh = arm_mesh
    arm.position = position + Vector3(0.35, 5.05, 0.0)
    arm.material_override = pole.material_override
    add_child(arm)
    var lamp := MeshInstance3D.new()
    var lamp_mesh := BoxMesh.new()
    lamp_mesh.size = Vector3(0.42, 0.16, 0.28)
    lamp.mesh = lamp_mesh
    lamp.position = position + Vector3(0.72, 4.98, 0.0)
    lamp.material_override = _material(Color(0.95, 0.78, 0.43))
    add_child(lamp)
    var street_light := OmniLight3D.new()
    street_light.name = "MwangazaStreetLight"
    street_light.position = position + Vector3(0.72, 4.82, 0.0)
    street_light.light_color = Color(1.0, 0.78, 0.48)
    street_light.light_energy = 0.0
    street_light.omni_range = 13.0
    street_light.shadow_enabled = false
    street_light.add_to_group("environment_street_lights")
    add_child(street_light)

func _build_tree(position: Vector3) -> void:
    var trunk := MeshInstance3D.new()
    var trunk_mesh := CylinderMesh.new()
    trunk_mesh.top_radius = 0.16
    trunk_mesh.bottom_radius = 0.24
    trunk_mesh.height = 2.2
    trunk.mesh = trunk_mesh
    trunk.position = position + Vector3(0.0, 1.1, 0.0)
    trunk.material_override = _material(Color(0.25, 0.16, 0.10))
    trunk.add_to_group("wind_vegetation")
    add_child(trunk)
    var crown := MeshInstance3D.new()
    var crown_mesh := SphereMesh.new()
    crown_mesh.radius = 1.25
    crown_mesh.height = 2.2
    crown.mesh = crown_mesh
    crown.position = position + Vector3(0.0, 2.65, 0.0)
    crown.material_override = _material(Color(0.13, 0.29, 0.16))
    crown.add_to_group("wind_vegetation")
    add_child(crown)

func _build_landmarks() -> void:
    _labelled_building("MWANGAZA CENTRAL", Vector3(9.0, 0.0, -9.0), Vector3(13.0, 30.0, 13.0), Color(0.48, 0.52, 0.57))
    if external_police_station_scene == null:
        _labelled_building("CITY POLICE STATION", Vector3(27.0, 0.0, 27.0), Vector3(12.0, 9.0, 10.0), Color(0.16, 0.25, 0.34))
    _labelled_building("BUS TERMINAL", Vector3(-27.0, 0.0, 27.0), Vector3(16.0, 7.0, 12.0), Color(0.52, 0.38, 0.2))
    _labelled_building("MWANGAZA MARKET", Vector3(-27.0, 0.0, 9.0), Vector3(13.0, 7.0, 12.0), Color(0.48, 0.34, 0.20))
    _labelled_building("MWANGAZA CLINIC", Vector3(-9.0, 0.0, 45.0), Vector3(12.0, 9.0, 12.0), Color(0.72, 0.73, 0.68))
    _labelled_building("MWANGAZA PRIMARY SCHOOL", Vector3(9.0, 0.0, -27.0), Vector3(15.0, 8.0, 12.0), Color(0.62, 0.49, 0.30))
    _labelled_building("CITY MOTOR WORKS", Vector3(45.0, 0.0, 9.0), Vector3(12.0, 6.0, 10.0), Color(0.34, 0.38, 0.40))
    _create_welcome_interaction()

func _build_security_landmarks() -> void:
    # Replace the placeholder police landmark with the real CC0 station model.
    if external_police_station_scene != null:
        _place_external_building(
            external_police_station_scene,
            "Mwangaza Central Police Station",
            Vector3(27.0, 0.0, 27.0),
            8.5
        )
    # Public emergency response facility at the southern edge of the core.
    if external_fire_station_scene != null:
        _place_external_building(
            external_fire_station_scene,
            "Mwangaza Fire and Rescue Station",
            # Keep the emergency station on a clear civic plot, away from the
            # south-west interchange ramp and its vehicle swept path.
            Vector3(-120.0, 0.0, 120.0),
            8.0
        )
    # A compact Republic Defence Force compound occupies the outer edge of the city.
    # The source is a small static CC0 diorama; uniform scaling preserves its proportions.
    if external_army_base_scene != null:
        var base_model := external_army_base_scene.instantiate() as Node3D
        if base_model != null:
            base_model.name = "KENIYAA_Defence_Force_Compound"
            base_model.position = Vector3(62.0, 0.0, 62.0)
            base_model.scale = Vector3.ONE * 13.0
            add_child(base_model)
    if external_barracks_scene != null:
        var barracks_model := external_barracks_scene.instantiate() as Node3D
        if barracks_model != null:
            barracks_model.name = "KENIYAA_Defence_Force_Barracks"
            barracks_model.position = Vector3(55.0, 0.0, 42.0)
            barracks_model.scale = Vector3.ONE * 8.0
            add_child(barracks_model)
    # Military perimeter observation post sits outside the dense city blocks.
    if external_guard_tower_scene != null:
        var tower := external_guard_tower_scene.instantiate() as Node3D
        if tower != null:
            tower.name = "KENIYAA_Defence_Perimeter_Guard_Tower"
            tower.position = Vector3(66.0, 0.0, -66.0)
            tower.scale = Vector3.ONE * 0.85
            add_child(tower)

func _create_welcome_interaction() -> void:
    var kiosk := StaticBody3D.new()
    kiosk.name = "BusTerminalInformationKiosk"
    kiosk.position = Vector3(-27.0, 1.2, 20.0)
    add_child(kiosk)
    var mesh := MeshInstance3D.new()
    var box := BoxMesh.new()
    box.size = Vector3(1.2, 2.4, 0.35)
    mesh.mesh = box
    mesh.material_override = _material(Color(0.08, 0.22, 0.18))
    kiosk.add_child(mesh)
    var collision := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = box.size
    collision.shape = shape
    kiosk.add_child(collision)
    kiosk.set_script(load("res://scripts/interactable.gd"))
    kiosk.set("interaction_title", "Mwangaza City Information Kiosk")
    kiosk.set("interaction_text", "Welcome to Mwangaza City. If you need somewhere to sleep, ask around the bus terminal. The city is big, but everyone starts somewhere.")
    kiosk.set("mission_update", "Ask around the bus terminal for a place to stay.")

func _spawn_terminal_attendant() -> void:
    var attendant_script: Script = load("res://scripts/terminal_attendant.gd")
    var attendant := StaticBody3D.new()
    attendant.set_script(attendant_script)
    attendant.position = Vector3(-30.0, 0.0, 20.0)
    add_child(attendant)

func _labelled_building(label: String, pos: Vector3, size: Vector3, color: Color) -> void:
    var body := StaticBody3D.new()
    body.position = pos + Vector3(0.0, size.y / 2.0, 0.0)
    body.name = label
    add_child(body)

    var mesh := MeshInstance3D.new()
    var box := BoxMesh.new()
    box.size = size
    mesh.mesh = box
    mesh.material_override = _material(color)
    body.add_child(mesh)

    var collision := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = size
    collision.shape = shape
    body.add_child(collision)
    _decorate_building(body, size)

    # Give civic landmarks a recognisable street-facing entrance instead of
    # leaving the generic facade as an uninterrupted box.
    var front_z := -size.z * 0.5
    var ground_y := -size.y * 0.5
    var trim_material := _material(Color(0.78, 0.72, 0.60))
    var dark_material := _material(Color(0.055, 0.085, 0.105), 0.32)
    var glass_material := _material(Color(0.12, 0.28, 0.36), 0.22)
    glass_material.metallic = 0.18

    var door_width := minf(2.0, size.x * 0.22)
    var door_height := minf(2.5, size.y * 0.48)
    _add_facade_panel(body, Vector3(0.0, ground_y + door_height * 0.5, front_z - 0.09), Vector3(door_width, door_height, 0.10), dark_material)
    _add_facade_panel(body, Vector3(-door_width * 0.5 - 0.09, ground_y + door_height * 0.5, front_z - 0.14), Vector3(0.14, door_height + 0.22, 0.18), trim_material)
    _add_facade_panel(body, Vector3(door_width * 0.5 + 0.09, ground_y + door_height * 0.5, front_z - 0.14), Vector3(0.14, door_height + 0.22, 0.18), trim_material)
    _add_facade_panel(body, Vector3(0.0, ground_y + door_height + 0.12, front_z - 0.14), Vector3(door_width + 0.34, 0.16, 0.18), trim_material)
    _add_facade_panel(body, Vector3(0.0, ground_y + 0.10, front_z - 0.40), Vector3(door_width + 0.9, 0.20, 0.9), trim_material)

    # A mounted signboard keeps the lettering attached to the building facade.
    var board_width := minf(size.x * 0.82, 10.0)
    var board_y := minf(size.y * 0.5 - 0.45, maxf(door_height + ground_y + 1.0, 2.7))
    _add_facade_panel(body, Vector3(0.0, board_y, front_z - 0.16), Vector3(board_width, 0.72, 0.20), dark_material)
    var sign := Label3D.new()
    sign.name = "StreetFacingSign"
    sign.text = label
    sign.rotation.y = PI
    sign.position = Vector3(0.0, board_y, front_z - 0.285)
    sign.font_size = 28 if label.length() > 18 else 34
    sign.pixel_size = 0.006
    sign.modulate = Color(0.96, 0.90, 0.72)
    sign.outline_size = 6
    sign.outline_modulate = Color(0.025, 0.035, 0.045)
    body.add_child(sign)

    # Civic and commercial entrances receive a shallow canopy and paired supports.
    if size.x >= 10.0:
        _add_facade_panel(body, Vector3(0.0, ground_y + door_height + 0.52, front_z - 0.62), Vector3(minf(size.x * 0.62, 5.8), 0.16, 1.15), trim_material)
        for side in [-1.0, 1.0]:
            _add_facade_panel(body, Vector3(side * minf(size.x * 0.30, 2.7), ground_y + 1.25, front_z - 0.58), Vector3(0.16, 2.5, 0.18), trim_material)

    _add_accessible_interior(label, pos, size)

func _add_accessible_interior(label: String, outside_origin: Vector3, building_size: Vector3) -> void:
    var room_origin := Vector3(outside_origin.x + 230.0, -24.0, outside_origin.z)
    var room := StaticBody3D.new()
    room.name = label.replace(" ", "") + "Interior"
    room.add_to_group("core_building_interiors")
    room.position = room_origin
    add_child(room)
    var wall_material := _material(Color(0.72, 0.70, 0.64), 0.86)
    var floor_material := _material(Color(0.31, 0.29, 0.25), 0.92)
    var trim_material := _material(Color(0.17, 0.22, 0.23), 0.7)
    _interior_box(room, "InteriorFloor", Vector3(0.0, -0.12, 0.0), Vector3(9.0, 0.24, 9.0), floor_material, true)
    _interior_box(room, "InteriorCeiling", Vector3(0.0, 4.9, 0.0), Vector3(9.0, 0.2, 9.0), wall_material, true)
    _interior_box(room, "InteriorBackWall", Vector3(0.0, 2.3, -4.4), Vector3(9.0, 4.8, 0.2), wall_material, true)
    _interior_box(room, "InteriorLeftWall", Vector3(-4.4, 2.3, 0.0), Vector3(0.2, 4.8, 9.0), wall_material, true)
    _interior_box(room, "InteriorRightWall", Vector3(4.4, 2.3, 0.0), Vector3(0.2, 4.8, 9.0), wall_material, true)
    _interior_box(room, "InteriorFrontLeft", Vector3(-2.65, 2.3, 4.4), Vector3(3.5, 4.8, 0.2), wall_material, true)
    _interior_box(room, "InteriorFrontRight", Vector3(2.65, 2.3, 4.4), Vector3(3.5, 4.8, 0.2), wall_material, true)
    var is_shop := _is_shop_label(label)
    if not is_shop:
        _interior_box(room, "ReceptionDesk", Vector3(0.2, 0.58, -1.0), Vector3(2.6, 1.0, 0.85), trim_material, true)
        _interior_box(room, "InteriorDeskChairCollision", Vector3(0.2, 0.5, -2.0), Vector3(0.9, 1.0, 0.9), trim_material, true)
        _interior_box(room, "InteriorBookcaseCollision", Vector3(3.3, 0.9, -2.8), Vector3(1.3, 1.8, 0.55), trim_material, true)
        _interior_box(room, "InteriorSofaCollision", Vector3(1.0, 0.5, 1.8), Vector3(2.4, 1.0, 1.0), trim_material, true)
        if _place_interior_asset(room, "res://assets/external/packs/bedroom-and-living-room-furniture/bedroom-and-living-room-furniture-desk-writing-2f6be817.glb", "ReadyMadeReceptionDesk", Vector3(0.2, 0.0, -1.0), 0.9, 2.6):
            (room.get_node("ReceptionDesk") as MeshInstance3D).visible = false
        if _place_interior_asset(room, "res://assets/external/packs/bedroom-and-living-room-furniture/bedroom-and-living-room-furniture-desk-task-chair-e1320da0.glb", "ReadyMadeReceptionChair", Vector3(0.2, 0.0, -2.0), 1.0, 0.95):
            (room.get_node("InteriorDeskChairCollision") as MeshInstance3D).visible = false
        if _place_interior_asset(room, "res://assets/external/packs/bedroom-and-living-room-furniture/bedroom-and-living-room-furniture-bookcase-5-shelf-8af13000.glb", "ReadyMadeInteriorBookcase", Vector3(3.3, 0.0, -2.8), 1.8, 1.3):
            (room.get_node("InteriorBookcaseCollision") as MeshInstance3D).visible = false
        if _place_interior_asset(room, "res://assets/external/packs/bedroom-and-living-room-furniture/bedroom-and-living-room-furniture-sofa-two-seat-904fa140.glb", "ReadyMadeInteriorSofa", Vector3(1.0, 0.0, 1.8), 1.0, 2.4):
            (room.get_node("InteriorSofaCollision") as MeshInstance3D).visible = false
    _interior_box(room, "WallSign", Vector3(0.0, 2.8, -4.27), Vector3(3.2, 0.65, 0.08), trim_material, false)
    var room_label := Label3D.new()
    room_label.text = label
    room_label.position = Vector3(0.0, 2.8, -4.20)
    room_label.font_size = 34
    room_label.pixel_size = 0.006
    room_label.modulate = Color(0.96, 0.91, 0.78)
    room.add_child(room_label)
    _add_core_category_layout(room, label)

    # A collision-backed incline with visible treads gives the upper level a
    # continuous walkable route; a separate low-gradient porch ramp serves the
    # street entrance.
    var stair_angle := asin(1.55 / 4.0)
    var stair_body := StaticBody3D.new()
    stair_body.name = label.replace(" ", "") + "StairRampCollision"
    stair_body.add_to_group("building_stairs")
    stair_body.add_to_group("core_building_stairs")
    stair_body.position = room_origin + Vector3(-2.25, 0.775, -1.0)
    stair_body.rotation.x = stair_angle
    var stair_mesh := MeshInstance3D.new()
    var stair_box := BoxMesh.new()
    stair_box.size = Vector3(2.1, 0.18, 4.0)
    stair_mesh.mesh = stair_box
    stair_mesh.material_override = _material(Color(0.38, 0.34, 0.29), 0.9)
    stair_body.add_child(stair_mesh)
    var stair_shape := CollisionShape3D.new()
    var stair_collision := BoxShape3D.new()
    stair_collision.size = stair_box.size
    stair_shape.shape = stair_collision
    stair_body.add_child(stair_shape)
    add_child(stair_body)
    for step_index in range(9):
        var tread := MeshInstance3D.new()
        tread.name = "InteriorStairTread_%02d" % step_index
        var tread_mesh := BoxMesh.new()
        tread_mesh.size = Vector3(2.15, 0.12, 0.42)
        tread.mesh = tread_mesh
        tread.position = Vector3(-2.25, 0.16 + float(step_index) * 0.163, 0.65 - float(step_index) * 0.42)
        tread.material_override = _material(Color(0.57, 0.51, 0.43), 0.9)
        room.add_child(tread)
    _interior_box(room, "UpperFloorLanding", Vector3(-2.25, 1.528, -3.6), Vector3(3.0, 0.2, 1.2), floor_material, true)
    _interior_box(room, "UpperMezzanineFloor", Vector3(-2.25, 1.528, -3.15), Vector3(3.4, 0.2, 2.2), floor_material, true)
    _interior_box(room, "UpperMezzanineGuardrailNorth", Vector3(-2.25, 2.12, -4.18), Vector3(3.4, 1.1, 0.12), trim_material, true)
    _interior_box(room, "UpperMezzanineGuardrailWest", Vector3(-3.88, 2.12, -3.15), Vector3(0.12, 1.1, 2.2), trim_material, true)
    _interior_box(room, "UpperMezzanineGuardrailEast", Vector3(-0.62, 2.12, -3.15), Vector3(0.12, 1.1, 2.2), trim_material, true)

    if is_shop:
        _interior_box(room, "ShopCounter", Vector3(1.4, 0.58, -1.0), Vector3(3.0, 1.0, 0.8), trim_material, true)
        if _place_interior_asset(room, "res://assets/external/packs/office-lobby-and-facilities/office-lobby-and-facilities-coffee-point-557fed7a.glb", "ReadyMadeShopCounter", Vector3(1.4, 0.0, -1.0), 1.2, 3.0):
            (room.get_node("ShopCounter") as MeshInstance3D).visible = false
        for shelf_index in range(3):
            var shelf_z := -2.8 + float(shelf_index) * 1.8
            _interior_box(room, "ShopShelf_%02d" % shelf_index, Vector3(3.25, 1.1, shelf_z), Vector3(0.45, 2.0, 1.25), trim_material, true)
            if _place_interior_asset(room, "res://assets/external/packs/office-lobby-and-facilities/office-lobby-and-facilities-cleaners-store-shelving-907f7a98.glb", "ReadyMadeShopShelf_%02d" % shelf_index, Vector3(3.25, 0.0, shelf_z), 2.0, 1.25):
                (room.get_node("ShopShelf_%02d" % shelf_index) as MeshInstance3D).visible = false
        var shop_area := Area3D.new()
        shop_area.name = "CoreShopCounterInteraction"
        shop_area.set_script(load("res://scripts/shop_counter.gd"))
        shop_area.set("shop_name", label)
        shop_area.add_to_group("shop_counters")
        shop_area.collision_layer = 8
        shop_area.collision_mask = 0
        shop_area.position = room_origin + Vector3(1.4, 1.1, -1.9)
        var shop_shape := CollisionShape3D.new()
        var shop_box := BoxShape3D.new()
        shop_box.size = Vector3(3.2, 2.2, 1.4)
        shop_shape.shape = shop_box
        shop_area.add_child(shop_shape)
        add_child(shop_area)

    var outside_pos := Vector3(outside_origin.x, 0.96, outside_origin.z - building_size.z * 0.5 - 2.0)
    var entrance_front_z := outside_origin.z - building_size.z * 0.5
    var access_ramp := StaticBody3D.new()
    access_ramp.name = label.replace(" ", "") + "AccessibleEntranceRamp"
    access_ramp.add_to_group("building_accessibility_ramps")
    access_ramp.add_to_group("core_building_access_ramps")
    access_ramp.position = Vector3(outside_origin.x, 0.0, entrance_front_z - 0.9)
    access_ramp.rotation.x = -atan2(0.15, 1.8)
    var access_ramp_mesh := MeshInstance3D.new()
    var access_ramp_box := BoxMesh.new()
    access_ramp_box.size = Vector3(1.8, 0.16, 1.8)
    access_ramp_mesh.mesh = access_ramp_box
    access_ramp_mesh.material_override = _material(Color(0.56, 0.55, 0.50), 0.92)
    access_ramp.add_child(access_ramp_mesh)
    var access_ramp_shape := CollisionShape3D.new()
    var access_ramp_collision := BoxShape3D.new()
    access_ramp_collision.size = access_ramp_box.size
    access_ramp_shape.shape = access_ramp_collision
    access_ramp.add_child(access_ramp_shape)
    add_child(access_ramp)
    var inside_pos := room_origin + Vector3(0.0, 0.96, 2.4)
    _make_building_door(outside_origin + Vector3(0.0, 1.1, -building_size.z * 0.5 - 0.32), label, outside_pos, inside_pos, false)
    _make_building_door(room_origin + Vector3(0.0, 1.1, 4.15), label, outside_pos, inside_pos, true)

func _core_interior_category(label: String) -> String:
    var value := label.to_lower()
    if value.contains("police"): return "police"
    if value.contains("fire") or value.contains("rescue"): return "emergency"
    if value.contains("bus") or value.contains("terminal"): return "transport"
    if value.contains("market") or value.contains("shop"): return "retail"
    if value.contains("clinic") or value.contains("hospital"): return "health"
    if value.contains("school") or value.contains("college") or value.contains("university"): return "education"
    if value.contains("motor") or value.contains("works"): return "industrial"
    if value.contains("military") or value.contains("defence") or value.contains("barrack"): return "military"
    return "office"

func _add_core_category_layout(room: StaticBody3D, label: String) -> void:
    var category := _core_interior_category(label)
    room.set_meta("building_label", label)
    room.set_meta("facility_category", category)
    room.set_meta("category_layout_complete", true)
    room.set_meta("room_names", [])
    var room_names: Array[String] = []
    match category:
        "transport":
            room_names = ["Ticketing Hall", "Passenger Waiting", "Operations Office"]
            _interior_box(room, "CoreTicketCounter", Vector3(0.0, 0.58, -1.0), Vector3(3.8, 1.0, 0.85), _material(Color(0.24, 0.32, 0.34)), true)
            _interior_box(room, "CorePassengerBench", Vector3(-2.7, 0.48, 1.5), Vector3(2.0, 0.16, 0.7), _material(Color(0.29, 0.33, 0.35)), true)
            _interior_box(room, "CoreDepartureBoard", Vector3(2.7, 2.0, -3.2), Vector3(1.8, 1.0, 0.08), _material(Color(0.10, 0.18, 0.22)), false)
        "retail":
            room_names = ["Market Sales Floor", "Service Counter", "Stock and Shelving"]
            _interior_box(room, "CoreMarketStockIsland", Vector3(-2.5, 0.95, 1.0), Vector3(0.65, 1.8, 2.8), _material(Color(0.43, 0.36, 0.25)), true)
            _interior_box(room, "CoreMarketProduceCounter", Vector3(-1.0, 0.58, 2.4), Vector3(2.5, 1.0, 0.8), _material(Color(0.39, 0.27, 0.17)), true)
        "health":
            room_names = ["Patient Reception", "Consultation and Examination", "Ward and Nurses Station"]
            _interior_box(room, "CoreNursesStation", Vector3(0.0, 0.58, -1.0), Vector3(2.8, 1.0, 0.85), _material(Color(0.77, 0.79, 0.75)), true)
            _interior_box(room, "CoreExaminationBed", Vector3(2.7, 0.38, 1.4), Vector3(1.25, 0.55, 2.25), _material(Color(0.82, 0.84, 0.81)), true)
            _interior_box(room, "CoreMedicalCabinet", Vector3(-3.2, 1.0, -2.6), Vector3(0.72, 2.0, 1.8), _material(Color(0.78, 0.80, 0.76)), true)
        "education":
            room_names = ["Classroom", "Learning Resource Library", "Staff and Laboratory Area"]
            for row_index in range(2):
                for seat_index in range(2):
                    _interior_box(room, "CoreClassroomDesk_%d_%d" % [row_index, seat_index], Vector3(-1.8 + float(seat_index) * 3.4, 0.48, -0.6 + float(row_index) * 1.8), Vector3(1.2, 0.12, 0.62), _material(Color(0.43, 0.31, 0.20)), true)
            _interior_box(room, "CoreClassroomBoard", Vector3(0.0, 1.8, -3.8), Vector3(3.5, 1.1, 0.08), _material(Color(0.12, 0.20, 0.17)), false)
        "industrial":
            room_names = ["Workshop Bay", "Parts and Storage", "Staff Office"]
            _interior_box(room, "CoreWorkshopBench", Vector3(0.0, 0.62, -1.0), Vector3(3.4, 1.2, 0.9), _material(Color(0.34, 0.30, 0.23)), true)
            _interior_box(room, "CorePartsRack", Vector3(3.2, 1.1, 1.8), Vector3(0.65, 2.2, 2.6), _material(Color(0.33, 0.37, 0.36)), true)
        "police":
            room_names = ["Police Reception", "Officer Workspace", "Interview and Processing"]
            _interior_box(room, "CorePoliceProcessingDesk", Vector3(0.0, 0.58, -1.0), Vector3(3.2, 1.0, 0.85), _material(Color(0.22, 0.27, 0.29)), true)
            _interior_box(room, "CorePoliceInterviewTable", Vector3(-2.7, 0.48, 1.8), Vector3(1.8, 0.12, 1.0), _material(Color(0.30, 0.26, 0.20)), true)
        "emergency":
            room_names = ["Fire Dispatch", "Crew and Welfare", "Appliance and Equipment Bay"]
            _interior_box(room, "CoreFireDispatchCounter", Vector3(0.0, 0.58, -1.0), Vector3(3.2, 1.0, 0.85), _material(Color(0.62, 0.24, 0.16)), true)
            _interior_box(room, "CoreFireEquipmentRack", Vector3(3.2, 1.0, 1.8), Vector3(0.65, 2.0, 2.4), _material(Color(0.60, 0.20, 0.14)), true)
        "military":
            room_names = ["Command Briefing", "Barracks and Welfare", "Equipment Stores"]
            _interior_box(room, "CoreMilitaryBriefingTable", Vector3(0.0, 0.52, -1.0), Vector3(3.6, 0.14, 1.4), _material(Color(0.24, 0.28, 0.22)), true)
            _interior_box(room, "CoreMilitaryEquipmentLocker", Vector3(3.2, 1.0, 1.8), Vector3(0.8, 2.0, 2.0), _material(Color(0.26, 0.31, 0.27)), true)
        _:
            room_names = ["Public Reception", "Administrative Offices", "Records and Conference Room"]
            _interior_box(room, "CoreConferenceTable", Vector3(0.0, 0.48, 1.8), Vector3(3.6, 0.12, 1.5), _material(Color(0.30, 0.22, 0.15)), true)
            _interior_box(room, "CoreRecordsCabinet", Vector3(3.2, 1.0, 1.8), Vector3(0.75, 2.0, 1.8), _material(Color(0.38, 0.34, 0.28)), true)
    room.set_meta("room_names", room_names)
    var category_sign := Label3D.new()
    category_sign.name = "CoreRoomCategorySign"
    category_sign.text = room_names[0].to_upper()
    category_sign.position = Vector3(0.0, 3.1, 3.7)
    category_sign.font_size = 22
    category_sign.pixel_size = 0.009
    category_sign.modulate = Color(0.95, 0.90, 0.75)
    room.add_child(category_sign)
    # Retail rooms use their dedicated shop-counter interaction below.
    # Do not allocate an Area3D/shape for those rooms and then leave it
    # unattached: orphan physics objects survive until shutdown and leak RIDs.
    if category != "retail":
        var service_point := Area3D.new()
        service_point.name = "CoreFacilityServiceInteraction"
        service_point.set_script(load("res://scripts/facility_interaction.gd"))
        service_point.set("facility_name", label)
        var role := "Reception"
        match category:
            "transport": role = "Ticketing"
            "health": role = "Consultation"
            "education": role = "Classroom"
            "industrial": role = "Workshop"
            "police", "military": role = "Briefing"
            "emergency": role = "Dispatch"
        service_point.set("interaction_role", role)
        service_point.add_to_group("facility_interaction_points")
        service_point.collision_layer = 8
        service_point.collision_mask = 0
        service_point.position = Vector3(-2.0, 1.0, 1.6)
        var service_shape := CollisionShape3D.new()
        var service_box := BoxShape3D.new()
        service_box.size = Vector3(1.8, 2.0, 1.8)
        service_shape.shape = service_box
        service_point.add_child(service_shape)
        room.add_child(service_point)
    var room_light := OmniLight3D.new()
    room_light.name = "CoreInteriorCeilingLight"
    room_light.position = Vector3(0.0, 3.0, 0.0)
    room_light.light_energy = 1.0
    room_light.omni_range = 11.0
    room_light.shadow_enabled = false
    room.add_child(room_light)
    for index in range(3):
        var nav_point := Marker3D.new()
        nav_point.name = "CoreFacilityNavigationPoint_%02d" % index
        nav_point.position = [Vector3(0.0, 0.1, -2.8), Vector3(2.4, 0.1, 0.0), Vector3(-2.4, 0.1, 2.8)][index]
        nav_point.add_to_group("facility_npc_navigation_points")
        room.add_child(nav_point)

func _make_building_door(position: Vector3, label: String, outside_pos: Vector3, inside_pos: Vector3, is_inside: bool) -> void:
    var door := StaticBody3D.new()
    door.name = label.replace(" ", "") + ("ExitDoor" if is_inside else "EntranceDoor")
    door.add_to_group("core_building_doors")
    door.add_to_group("building_interactables")
    door.position = position
    # Dedicated interaction layer keeps the door ray clear of ramps and walls.
    door.collision_layer = 8
    door.collision_mask = 0
    door.set_script(load("res://scripts/building_entrance.gd"))
    door.set("building_name", label)
    door.set("outside_position", outside_pos)
    door.set("inside_position", inside_pos)
    door.set("inside_door", is_inside)
    var mesh := MeshInstance3D.new()
    var door_mesh := BoxMesh.new()
    door_mesh.size = Vector3(1.8, 2.2, 0.18)
    mesh.mesh = door_mesh
    mesh.material_override = _material(Color(0.12, 0.18, 0.20), 0.52)
    door.add_child(mesh)
    var collision := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = door_mesh.size
    collision.shape = shape
    door.add_child(collision)
    add_child(door)

func _place_interior_asset(parent: Node3D, path: String, label: String, local_position: Vector3, target_height: float, max_horizontal: float) -> bool:
    if not ResourceLoader.exists(path):
        push_warning("Core interior furniture asset missing: " + path)
        return false
    var packed := load(path) as PackedScene
    if packed == null:
        push_warning("Core interior furniture asset did not import as a PackedScene: " + path)
        return false
    var model_root := packed.instantiate() as Node3D
    if model_root == null:
        return false
    var bounds: AABB = MeshBoundsUtils.get_local_bounds(model_root)
    if bounds.size.y <= 0.01:
        model_root.queue_free()
        return false
    var material_surface_count := 0
    var imported_meshes := model_root.find_children("*", "MeshInstance3D", true, false)
    if model_root is MeshInstance3D:
        imported_meshes.append(model_root)
    for imported_mesh_candidate in imported_meshes:
        var imported_mesh := imported_mesh_candidate as MeshInstance3D
        if imported_mesh.mesh == null:
            continue
        for surface_index in range(imported_mesh.mesh.get_surface_count()):
            if imported_mesh.get_active_material(surface_index) != null:
                material_surface_count += 1
    if material_surface_count == 0:
        model_root.queue_free()
        return false
    var horizontal_size := maxf(bounds.size.x, bounds.size.z)
    var scale_factor := minf(target_height / bounds.size.y, max_horizontal / maxf(horizontal_size, 0.01))
    model_root.name = label
    model_root.scale = Vector3.ONE * scale_factor
    model_root.position = local_position + Vector3(
        -(bounds.position.x + bounds.size.x * 0.5) * scale_factor,
        -bounds.position.y * scale_factor,
        -(bounds.position.z + bounds.size.z * 0.5) * scale_factor
    )
    model_root.add_to_group("interior_ready_made_assets")
    model_root.set_meta("asset_path", path)
    parent.add_child(model_root)
    return true

func _is_shop_label(label: String) -> bool:
    var lowered := label.to_lower()
    return lowered.contains("market") or lowered.contains("shop") or lowered.contains("store") or lowered.contains("grocery") or lowered.contains("supermarket") or lowered.contains("mixed-use") or lowered.contains("commercial")

func _interior_box(parent: Node3D, label: String, position: Vector3, size: Vector3, material: Material, solid: bool) -> void:
    var mesh := MeshInstance3D.new()
    mesh.name = label
    var box := BoxMesh.new()
    box.size = size
    mesh.mesh = box
    mesh.position = position
    mesh.material_override = material
    parent.add_child(mesh)
    if solid:
        var collision := CollisionShape3D.new()
        var shape := BoxShape3D.new()
        shape.size = size
        collision.shape = shape
        collision.position = position
        parent.add_child(collision)

func _material(color: Color, roughness: float = 0.82) -> StandardMaterial3D:
    var mat := StandardMaterial3D.new()
    mat.albedo_color = color
    mat.roughness = roughness
    return mat

func _build_sunrise_guest_house() -> void:
    var exterior := StaticBody3D.new()
    exterior.name = "SunriseGuestHouse"
    exterior.position = Vector3(45.0, 0.0, 45.0)
    add_child(exterior)
    _add_box_mesh(exterior, "GuestHouseBuilding", Vector3(0.0, 3.0, 0.0), Vector3(14.0, 6.0, 12.0), Color(0.72, 0.61, 0.43), true)
    _add_box_mesh(exterior, "FrontAwning", Vector3(0.0, 4.1, -6.3), Vector3(5.0, 0.25, 1.4), Color(0.12, 0.30, 0.22), false)
    _add_box_mesh(exterior, "SignBoard", Vector3(0.0, 5.0, -6.15), Vector3(5.4, 0.8, 0.18), Color(0.08, 0.20, 0.15), false)
    var sign_text := Label3D.new()
    sign_text.text = "SUNRISE GUEST HOUSE"
    sign_text.rotation.y = PI
    sign_text.position = Vector3(0.0, 5.0, -6.27)
    sign_text.font_size = 48
    sign_text.pixel_size = 0.008
    sign_text.modulate = Color(0.95, 0.88, 0.65)
    exterior.add_child(sign_text)

    # Front elevation details: glazed windows, timber frames, entrance surround and porch.
    for window_x in [-4.2, 4.2]:
        _add_box_mesh(exterior, "GuestHouseWindowGlass", Vector3(window_x, 2.8, -6.08), Vector3(2.25, 1.75, 0.06), Color(0.18, 0.36, 0.48), false)
        _add_box_mesh(exterior, "GuestHouseWindowFrameLeft", Vector3(window_x - 1.18, 2.8, -6.18), Vector3(0.12, 1.95, 0.12), Color(0.24, 0.15, 0.09), false)
        _add_box_mesh(exterior, "GuestHouseWindowFrameRight", Vector3(window_x + 1.18, 2.8, -6.18), Vector3(0.12, 1.95, 0.12), Color(0.24, 0.15, 0.09), false)
        _add_box_mesh(exterior, "GuestHouseWindowHeader", Vector3(window_x, 3.78, -6.18), Vector3(2.48, 0.12, 0.12), Color(0.24, 0.15, 0.09), false)
        _add_box_mesh(exterior, "GuestHouseWindowSill", Vector3(window_x, 1.82, -6.22), Vector3(2.55, 0.16, 0.28), Color(0.24, 0.15, 0.09), false)
        _add_box_mesh(exterior, "GuestHouseWindowMullion", Vector3(window_x, 2.8, -6.22), Vector3(0.08, 1.75, 0.10), Color(0.24, 0.15, 0.09), false)
    _add_box_mesh(exterior, "EntranceLeftJamb", Vector3(-1.02, 1.15, -6.12), Vector3(0.16, 2.45, 0.22), Color(0.24, 0.15, 0.09), false)
    _add_box_mesh(exterior, "EntranceRightJamb", Vector3(1.02, 1.15, -6.12), Vector3(0.16, 2.45, 0.22), Color(0.24, 0.15, 0.09), false)
    _add_box_mesh(exterior, "EntranceLintel", Vector3(0.0, 2.38, -6.12), Vector3(2.2, 0.18, 0.22), Color(0.24, 0.15, 0.09), false)
    _add_box_mesh(exterior, "EntranceStep", Vector3(0.0, 0.12, -6.75), Vector3(3.2, 0.24, 1.2), Color(0.48, 0.45, 0.39), false)
    for porch_x in [-3.0, 3.0]:
        _add_box_mesh(exterior, "PorchColumn", Vector3(porch_x, 2.0, -6.7), Vector3(0.22, 4.0, 0.22), Color(0.86, 0.79, 0.65), false)
    for planter_x in [-5.6, 5.6]:
        _add_box_mesh(exterior, "Planter", Vector3(planter_x, 0.28, -6.9), Vector3(0.85, 0.56, 0.85), Color(0.31, 0.20, 0.13), false)
        _add_box_mesh(exterior, "PlanterFoliage", Vector3(planter_x, 0.85, -6.9), Vector3(0.65, 0.85, 0.65), Color(0.13, 0.31, 0.17), false)

    var entrance := _make_door("GuestHouseEntrance", Vector3(45.0, 1.1, 38.9), Vector3(1.8, 2.2, 0.25))
    entrance.set("destination", Vector3(240.0, 1.0, -1.0))
    entrance.set("arrival_message", "Welcome to Sunrise Guest House. Your temporary room is ready. Use the exit door to return to Market Street.")
    entrance.set("mission_objective", "You have found temporary accommodation. Explore Mwangaza City and look for your first job.")
    add_child(entrance)

    # The guest-house porch step is paired with a low-gradient, collision-backed
    # approach so the opening mission's accommodation is wheelchair accessible.
    var guest_access_ramp := StaticBody3D.new()
    guest_access_ramp.name = "SunriseGuestHouseAccessibleRamp"
    guest_access_ramp.add_to_group("building_accessibility_ramps")
    guest_access_ramp.position = Vector3(45.0, 0.0, 38.1)
    guest_access_ramp.rotation.x = -atan2(0.15, 1.8)
    var guest_ramp_mesh := MeshInstance3D.new()
    var guest_ramp_box := BoxMesh.new()
    guest_ramp_box.size = Vector3(2.0, 0.16, 1.8)
    guest_ramp_mesh.mesh = guest_ramp_box
    guest_ramp_mesh.material_override = _material(Color(0.56, 0.55, 0.50), 0.92)
    guest_access_ramp.add_child(guest_ramp_mesh)
    var guest_ramp_shape := CollisionShape3D.new()
    var guest_ramp_collision := BoxShape3D.new()
    guest_ramp_collision.size = guest_ramp_box.size
    guest_ramp_shape.shape = guest_ramp_collision
    guest_access_ramp.add_child(guest_ramp_shape)
    add_child(guest_access_ramp)

    _build_guest_house_interior()

func _build_guest_house_interior() -> void:
    var room := Node3D.new()
    room.name = "SunriseGuestHouseInterior"
    room.add_to_group("facility_interiors")
    room.position = Vector3(240.0, 0.0, 0.0)
    room.set_meta("building_id", "core_sunrise_guest_house")
    room.set_meta("building_label", "Sunrise Guest House")
    room.set_meta("facility_category", "hospitality")
    room.set_meta("category_layout_complete", true)
    room.set_meta("room_names", ["Guest Reception", "Lounge and Dining", "Guest Room"])
    add_child(room)
    var guest_service := Area3D.new()
    guest_service.name = "GuestHouseServiceInteraction"
    guest_service.set_script(load("res://scripts/facility_interaction.gd"))
    guest_service.set("facility_name", "Sunrise Guest House")
    guest_service.set("interaction_role", "GuestServices")
    guest_service.add_to_group("facility_interaction_points")
    guest_service.collision_layer = 8
    guest_service.collision_mask = 0
    guest_service.position = Vector3(3.0, 1.0, -3.0)
    var guest_service_shape := CollisionShape3D.new()
    var guest_service_box := BoxShape3D.new()
    guest_service_box.size = Vector3(2.0, 2.0, 2.0)
    guest_service_shape.shape = guest_service_box
    guest_service.add_child(guest_service_shape)
    room.add_child(guest_service)
    for index in range(3):
        var guest_nav := Marker3D.new()
        guest_nav.name = "GuestHouseNavigationPoint_%02d" % index
        guest_nav.position = [Vector3(-3.5, 0.1, -2.5), Vector3(2.8, 0.1, 1.0), Vector3(0.0, 0.1, 4.0)][index]
        guest_nav.add_to_group("facility_npc_navigation_points")
        room.add_child(guest_nav)

    var wall_color := Color(0.78, 0.72, 0.60)
    var wood := Color(0.25, 0.16, 0.10)
    var dark_wood := Color(0.16, 0.10, 0.065)
    var fabric := Color(0.83, 0.81, 0.73)
    var trim := Color(0.90, 0.85, 0.72)

    _add_box_mesh(room, "RoomFloor", Vector3(0.0, -0.2, 0.0), Vector3(12.0, 0.4, 12.0), Color(0.48, 0.39, 0.29), true)
    # The back wall is built around a real window opening rather than covering it with a flat panel.
    _add_box_mesh(room, "BackWallLeft", Vector3(-3.625, 2.0, 5.9), Vector3(4.75, 4.0, 0.2), wall_color, true)
    _add_box_mesh(room, "BackWallRight", Vector3(3.625, 2.0, 5.9), Vector3(4.75, 4.0, 0.2), wall_color, true)
    _add_box_mesh(room, "BackWallBelowWindow", Vector3(0.0, 0.825, 5.9), Vector3(2.5, 1.65, 0.2), wall_color, true)
    _add_box_mesh(room, "BackWallAboveWindow", Vector3(0.0, 3.575, 5.9), Vector3(2.5, 0.85, 0.2), wall_color, true)
    _add_box_mesh(room, "LeftWall", Vector3(-5.9, 2.0, 0.0), Vector3(0.2, 4.0, 12.0), wall_color, true)
    _add_box_mesh(room, "RightWall", Vector3(5.9, 2.0, 0.0), Vector3(0.2, 4.0, 12.0), wall_color, true)
    _add_box_mesh(room, "Ceiling", Vector3(0.0, 4.1, 0.0), Vector3(12.0, 0.2, 12.0), Color(0.68, 0.62, 0.52), false)

    # Skirting and ceiling trim make the room feel finished.
    _add_box_mesh(room, "BackSkirting", Vector3(0.0, 0.12, 5.77), Vector3(11.7, 0.22, 0.08), wood, false)
    _add_box_mesh(room, "LeftSkirting", Vector3(-5.77, 0.12, 0.0), Vector3(0.08, 0.22, 11.7), wood, false)
    _add_box_mesh(room, "RightSkirting", Vector3(5.77, 0.12, 0.0), Vector3(0.08, 0.22, 11.7), wood, false)
    _add_box_mesh(room, "BackCeilingTrim", Vector3(0.0, 3.94, 5.76), Vector3(11.7, 0.16, 0.12), trim, false)
    _add_box_mesh(room, "LeftCeilingTrim", Vector3(-5.76, 3.94, 0.0), Vector3(0.12, 0.16, 11.7), trim, false)
    _add_box_mesh(room, "RightCeilingTrim", Vector3(5.76, 3.94, 0.0), Vector3(0.12, 0.16, 11.7), trim, false)

    # Window glass, frame, sill and curtains.
    _add_box_mesh(room, "WindowGlass", Vector3(0.0, 2.4, 5.78), Vector3(2.38, 1.38, 0.045), Color(0.18, 0.38, 0.52), false)
    _add_box_mesh(room, "WindowFrameLeft", Vector3(-1.28, 2.4, 5.72), Vector3(0.12, 1.62, 0.12), dark_wood, false)
    _add_box_mesh(room, "WindowFrameRight", Vector3(1.28, 2.4, 5.72), Vector3(0.12, 1.62, 0.12), dark_wood, false)
    _add_box_mesh(room, "WindowFrameTop", Vector3(0.0, 3.2, 5.72), Vector3(2.68, 0.12, 0.12), dark_wood, false)
    _add_box_mesh(room, "WindowSill", Vector3(0.0, 1.6, 5.68), Vector3(2.85, 0.14, 0.34), wood, false)
    _add_box_mesh(room, "LeftCurtain", Vector3(-1.48, 2.42, 5.48), Vector3(0.32, 1.75, 0.18), Color(0.45, 0.18, 0.13), false)
    _add_box_mesh(room, "RightCurtain", Vector3(1.48, 2.42, 5.48), Vector3(0.32, 1.75, 0.18), Color(0.45, 0.18, 0.13), false)
    _add_box_mesh(room, "CurtainRail", Vector3(0.0, 3.36, 5.48), Vector3(3.35, 0.07, 0.07), dark_wood, false)

    # Bed, headboard, folded cover and layered pillows.
    _add_box_mesh(room, "BedFrame", Vector3(-2.7, 0.35, 1.8), Vector3(2.8, 0.45, 4.0), wood, false)
    _add_box_mesh(room, "BedHeadboard", Vector3(-2.7, 1.0, 3.78), Vector3(2.85, 1.35, 0.18), dark_wood, false)
    for leg_x in [-3.85, -1.55]:
        for leg_z in [0.0, 3.55]:
            _add_box_mesh(room, "BedLeg", Vector3(leg_x, 0.18, leg_z), Vector3(0.18, 0.36, 0.18), dark_wood, false)
    _add_box_mesh(room, "Mattress", Vector3(-2.7, 0.68, 1.8), Vector3(2.65, 0.25, 3.8), fabric, false)
    _add_box_mesh(room, "BedCover", Vector3(-2.7, 0.84, 0.75), Vector3(2.58, 0.12, 2.0), Color(0.20, 0.31, 0.35), false)
    _add_box_mesh(room, "BedCoverFold", Vector3(-2.7, 0.91, 1.65), Vector3(2.58, 0.08, 0.35), Color(0.28, 0.40, 0.43), false)
    _add_box_mesh(room, "PillowLeft", Vector3(-3.32, 0.86, 3.12), Vector3(1.12, 0.18, 0.62), Color(0.94, 0.92, 0.85), false)
    _add_box_mesh(room, "PillowRight", Vector3(-2.08, 0.86, 3.12), Vector3(1.12, 0.18, 0.62), Color(0.94, 0.92, 0.85), false)
    _add_box_mesh(room, "BedsideTable", Vector3(-4.4, 0.55, -1.1), Vector3(1.0, 1.1, 0.9), wood, false)
    _add_box_mesh(room, "BedsideDrawerTop", Vector3(-4.4, 0.78, -1.57), Vector3(0.84, 0.25, 0.06), dark_wood, false)
    _add_box_mesh(room, "BedsideDrawerBottom", Vector3(-4.4, 0.43, -1.57), Vector3(0.84, 0.25, 0.06), dark_wood, false)
    _add_box_mesh(room, "BedsideHandleTop", Vector3(-4.4, 0.78, -1.62), Vector3(0.18, 0.035, 0.035), trim, false)
    _add_box_mesh(room, "BedsideHandleBottom", Vector3(-4.4, 0.43, -1.62), Vector3(0.18, 0.035, 0.035), trim, false)
    _add_box_mesh(room, "BedsideLampBase", Vector3(-4.4, 1.16, -1.1), Vector3(0.28, 0.08, 0.28), dark_wood, false)
    _add_box_mesh(room, "BedsideLampShade", Vector3(-4.4, 1.42, -1.1), Vector3(0.34, 0.42, 0.34), Color(0.82, 0.68, 0.43), false)

    # Wardrobe with two doors, handles and a top cornice.
    _add_box_mesh(room, "Wardrobe", Vector3(4.4, 1.3, 3.7), Vector3(1.8, 2.6, 1.1), dark_wood, false)
    _add_box_mesh(room, "WardrobeLeftDoor", Vector3(3.96, 1.3, 3.12), Vector3(0.82, 2.42, 0.06), wood, false)
    _add_box_mesh(room, "WardrobeRightDoor", Vector3(4.84, 1.3, 3.12), Vector3(0.82, 2.42, 0.06), wood, false)
    _add_box_mesh(room, "WardrobeLeftHandle", Vector3(4.28, 1.3, 3.06), Vector3(0.045, 0.24, 0.04), trim, false)
    _add_box_mesh(room, "WardrobeRightHandle", Vector3(4.52, 1.3, 3.06), Vector3(0.045, 0.24, 0.04), trim, false)
    _add_box_mesh(room, "WardrobeCornice", Vector3(4.4, 2.66, 3.7), Vector3(1.95, 0.16, 1.2), wood, false)

    # Writing desk and chair.
    _add_box_mesh(room, "SmallDeskTop", Vector3(3.8, 1.25, -2.0), Vector3(2.6, 0.14, 1.0), wood, false)
    for desk_x in [2.7, 4.9]:
        for desk_z in [-2.38, -1.62]:
            _add_box_mesh(room, "DeskLeg", Vector3(desk_x, 0.62, desk_z), Vector3(0.12, 1.22, 0.12), dark_wood, false)
    _add_box_mesh(room, "DeskDrawer", Vector3(3.8, 1.03, -2.42), Vector3(1.0, 0.32, 0.12), dark_wood, false)
    _add_box_mesh(room, "DeskDrawerHandle", Vector3(3.8, 1.03, -2.50), Vector3(0.18, 0.035, 0.025), trim, false)
    _add_box_mesh(room, "ChairSeat", Vector3(3.8, 0.52, -0.85), Vector3(0.9, 0.14, 0.85), dark_wood, false)
    _add_box_mesh(room, "ChairBack", Vector3(3.8, 1.0, -0.45), Vector3(0.9, 0.9, 0.14), wood, false)
    for chair_x in [3.45, 4.15]:
        for chair_z in [-1.15, -0.55]:
            _add_box_mesh(room, "ChairLeg", Vector3(chair_x, 0.26, chair_z), Vector3(0.09, 0.52, 0.09), dark_wood, false)

    # Rug and a small framed print soften the otherwise plain room.
    _add_box_mesh(room, "FloorRug", Vector3(0.5, 0.025, 0.8), Vector3(3.3, 0.05, 4.0), Color(0.36, 0.18, 0.13), false)
    _add_box_mesh(room, "RugCentre", Vector3(0.5, 0.055, 0.8), Vector3(2.8, 0.02, 3.5), Color(0.62, 0.43, 0.28), false)
    _add_box_mesh(room, "WallPictureFrame", Vector3(5.76, 2.75, -0.2), Vector3(0.08, 1.0, 1.35), dark_wood, false)
    _add_box_mesh(room, "WallPicture", Vector3(5.70, 2.75, -0.2), Vector3(0.04, 0.82, 1.17), Color(0.22, 0.37, 0.28), false)

    var room_light := OmniLight3D.new()
    room_light.name = "GuestHouseCeilingLight"
    room_light.position = Vector3(0.0, 3.65, 0.0)
    room_light.light_color = Color(1.0, 0.84, 0.64)
    room_light.light_energy = 1.35
    room_light.omni_range = 11.0
    room.add_child(room_light)

    var exit_door := _make_door("GuestHouseExit", Vector3(240.0, 1.1, -5.65), Vector3(1.8, 2.2, 0.25))
    exit_door.set("destination", Vector3(45.0, 1.0, 42.0))
    exit_door.set("arrival_message", "You step back outside onto Market Street.")
    exit_door.set("mission_objective", "Explore Mwangaza City and look for your first job.")
    add_child(exit_door)

func _make_door(door_name: String, door_position: Vector3, dimensions: Vector3) -> StaticBody3D:
    var door := StaticBody3D.new()
    door.name = door_name
    door.position = door_position
    door.set_script(load("res://scripts/guest_house_door.gd"))
    var mesh := MeshInstance3D.new()
    var box := BoxMesh.new()
    box.size = dimensions
    mesh.mesh = box
    mesh.material_override = _material(Color(0.24, 0.15, 0.09))
    door.add_child(mesh)
    var collision := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = dimensions
    collision.shape = shape
    door.add_child(collision)
    return door

func _add_box_mesh(parent: Node3D, part_name: String, part_position: Vector3, dimensions: Vector3, color: Color, with_collision: bool) -> void:
    var part: Node3D
    if with_collision:
        part = StaticBody3D.new()
    else:
        part = Node3D.new()
    part.name = part_name
    part.position = part_position
    parent.add_child(part)

    var mesh_instance := MeshInstance3D.new()
    var box := BoxMesh.new()
    box.size = dimensions
    mesh_instance.mesh = box
    mesh_instance.material_override = _material(color)
    part.add_child(mesh_instance)

    if with_collision:
        var collision := CollisionShape3D.new()
        var shape := BoxShape3D.new()
        shape.size = dimensions
        collision.shape = shape
        part.add_child(collision)
