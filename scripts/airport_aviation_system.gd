extends Node3D
class_name AirportAviationSystem
## Mwangaza International Airport. World coordinates match MwangazaWorldLayout:
## airport district centre is (640, 0, -320); metres are Godot world units.

const Catalog = preload("res://scripts/aircraft_catalog.gd")
const AircraftScript = preload("res://scripts/aircraft_controller.gd")
const AIRPORT_CENTER := Vector3(640.0, 0.0, -320.0)
const RUNWAY_CENTER := Vector3(620.0, 0.08, -440.0)
const RUNWAY_LENGTH := 480.0
const RUNWAY_WIDTH := 42.0
const APRON_CENTER := Vector3(640.0, 0.06, -355.0)

var runway_available: bool = true
var active_runway_id: String = "09/27"
var aircraft_registry: Array[Node3D] = []
var ground_service_registry: Array[Node3D] = []
var ai_aircraft_limit: int = 2
var airport_active: bool = false
var atc_controller: Node
var activation_radius: float = 560.0
var deactivation_radius: float = 680.0

func _ready() -> void:
    name = "MwangazaInternationalAirport"
    add_to_group("airport_system")
    set_process(true)
    atc_controller = Node.new()
    atc_controller.name = "AirportATCController"
    atc_controller.set_script(load("res://scripts/airport_atc_controller.gd"))
    add_child(atc_controller)
    set_meta("airport_center", AIRPORT_CENTER)
    set_meta("runway_id", active_runway_id)
    set_meta("runway_length_m", RUNWAY_LENGTH)
    set_meta("runway_width_m", RUNWAY_WIDTH)

func _process(_delta: float) -> void:
    var player := get_tree().get_first_node_in_group("player") as Node3D
    var player_nearby := false
    if player != null:
        var player_distance := Vector2(player.global_position.x - AIRPORT_CENTER.x, player.global_position.z - AIRPORT_CENTER.z).length()
        player_nearby = player_distance <= activation_radius
    # Emergency units may be dispatched to or from the airport while the player
    # is elsewhere. Keep the runway, taxiway and apron collision surfaces loaded
    # for the complete response journey; otherwise airport-based ambulances can
    # drive over an unloaded airfield and fall below the world.
    var emergency_vehicle_nearby := _has_active_airport_emergency_vehicle()
    if not airport_active and (player_nearby or emergency_vehicle_nearby):
        _activate_airport()
    elif airport_active and not _has_active_pilot() and not player_nearby and not emergency_vehicle_nearby:
        var player_distance_from_airport := INF
        if player != null:
            player_distance_from_airport = Vector2(player.global_position.x - AIRPORT_CENTER.x, player.global_position.z - AIRPORT_CENTER.z).length()
        if player == null or player_distance_from_airport >= deactivation_radius:
            _deactivate_airport()

func _has_active_airport_emergency_vehicle() -> bool:
    for vehicle in get_tree().get_nodes_in_group("emergency_vehicles"):
        if not is_instance_valid(vehicle) or not vehicle is Node3D:
            continue
        var position := (vehicle as Node3D).global_position
        var distance := Vector2(position.x - AIRPORT_CENTER.x, position.z - AIRPORT_CENTER.z).length()
        if distance <= activation_radius:
            return true
    return false

func _activate_airport() -> void:
    if airport_active:
        return
    airport_active = true
    _build_airfield_surfaces()
    _build_runway_markings_and_lights()
    _build_taxiways_and_apron()
    _build_airport_perimeter()
    _build_helipad()
    _spawn_aircraft_fleet()
    _spawn_ground_support()

func _deactivate_airport() -> void:
    for child in get_children():
        if child != atc_controller:
            child.queue_free()
    aircraft_registry.clear()
    ground_service_registry.clear()
    airport_active = false

func _has_active_pilot() -> bool:
    for aircraft in aircraft_registry:
        if aircraft != null and aircraft.get("pilot") != null:
            return true
    return false

func _build_airfield_surfaces() -> void:
    _static_surface("MainRunwaySurface", RUNWAY_CENTER, Vector3(RUNWAY_LENGTH, 0.16, RUNWAY_WIDTH), Color(0.075, 0.082, 0.09), "airport_runway")
    _static_surface("MainApronSurface", APRON_CENTER, Vector3(380.0, 0.16, 50.0), Color(0.15, 0.16, 0.17), "airport_apron")
    _static_surface("TaxiwayBravoSurface", Vector3(620.0, 0.07, -395.0), Vector3(18.0, 0.14, 82.0), Color(0.105, 0.115, 0.12), "airport_taxiway")
    _static_surface("TaxiwayApronConnector", Vector3(620.0, 0.07, -375.0), Vector3(28.0, 0.14, 34.0), Color(0.105, 0.115, 0.12), "airport_taxiway")
    _static_surface("CargoApronSurface", Vector3(755.0, 0.06, -365.0), Vector3(54.0, 0.14, 54.0), Color(0.14, 0.15, 0.16), "airport_apron")
    _static_surface("HangarServiceRoad", Vector3(710.0, 0.045, -410.0), Vector3(16.0, 0.10, 54.0), Color(0.075, 0.082, 0.09), "airport_service_road")

func _static_surface(surface_name: String, at: Vector3, dimensions: Vector3, tint: Color, group_name: String) -> StaticBody3D:
    var body := StaticBody3D.new()
    body.name = surface_name
    body.position = at
    body.collision_layer = 1
    body.collision_mask = 1
    body.add_to_group("city_road_surfaces")
    body.add_to_group("airport_ground_surfaces")
    body.add_to_group(group_name)
    var mesh := BoxMesh.new()
    mesh.size = dimensions
    var visual := MeshInstance3D.new()
    visual.name = surface_name + "Visual"
    visual.mesh = mesh
    visual.material_override = _material(tint)
    body.add_child(visual)
    var collision := CollisionShape3D.new()
    collision.name = surface_name + "Collision"
    var shape := BoxShape3D.new()
    shape.size = dimensions
    collision.shape = shape
    body.add_child(collision)
    add_child(body)
    return body

func _build_runway_markings_and_lights() -> void:
    _paint_box("RunwayCentreline", RUNWAY_CENTER + Vector3(0.0, 0.095, 0.0), Vector3(RUNWAY_LENGTH - 24.0, 0.025, 0.35), Color(0.92, 0.92, 0.86))
    for x in range(-190, 191, 24):
        _paint_box("RunwayCentreDash_%d" % x, RUNWAY_CENTER + Vector3(float(x), 0.11, 0.0), Vector3(10.0, 0.025, 0.32), Color(0.95, 0.95, 0.9))
    for threshold_x in [-RUNWAY_LENGTH * 0.5 + 16.0, RUNWAY_LENGTH * 0.5 - 16.0]:
        for stripe in range(8):
            _paint_box("ThresholdStripe_%d_%d" % [int(threshold_x), stripe], RUNWAY_CENTER + Vector3(threshold_x, 0.11, -13.0 + float(stripe) * 3.7), Vector3(18.0, 0.03, 1.35), Color(0.96, 0.96, 0.9))
        var runway_number := Label3D.new()
        runway_number.name = "RunwayDesignation"
        runway_number.text = "09" if threshold_x < 0.0 else "27"
        runway_number.font_size = 112
        runway_number.pixel_size = 0.035
        runway_number.position = RUNWAY_CENTER + Vector3(threshold_x + (12.0 if threshold_x < 0.0 else -12.0), 0.16, 0.0)
        runway_number.rotation.y = PI * 0.5 if threshold_x < 0.0 else -PI * 0.5
        runway_number.modulate = Color(0.96, 0.96, 0.9)
        add_child(runway_number)
    for side in [-1.0, 1.0]:
        for index in range(43):
            var x := -RUNWAY_LENGTH * 0.5 + float(index) * (RUNWAY_LENGTH / 42.0)
            _runway_light(Vector3(x, 0.18, side * (RUNWAY_WIDTH * 0.5 - 0.7)), Color(0.92, 0.94, 1.0))
        for index in range(5):
            var x := -RUNWAY_LENGTH * 0.5 + float(index) * 4.0
            _runway_light(Vector3(x, 0.18, side * 4.5), Color(0.96, 0.96, 0.9))

func _runway_light(at: Vector3, tint: Color) -> void:
    var lamp := MeshInstance3D.new()
    lamp.name = "RunwayEdgeLight"
    var mesh := SphereMesh.new()
    mesh.radius = 0.18
    mesh.height = 0.36
    lamp.mesh = mesh
    lamp.position = at
    lamp.material_override = _material(tint, 0.25)
    add_child(lamp)

func _build_taxiways_and_apron() -> void:
    for index in range(7):
        var stand_x := 500.0 + float(index) * 50.0
        _paint_box("AircraftStandLeadLine_%02d" % index, Vector3(stand_x, 0.16, -350.0), Vector3(0.22, 0.025, 25.0), Color(0.96, 0.78, 0.12))
        var stand_id := Label3D.new()
        stand_id.text = "STAND %02d" % (index + 1)
        stand_id.font_size = 36
        stand_id.pixel_size = 0.012
        stand_id.position = Vector3(stand_x, 0.28, -336.0)
        stand_id.modulate = Color(0.98, 0.95, 0.78)
        add_child(stand_id)
    for index in range(11):
        _paint_box("TaxiwayCentreline_%02d" % index, Vector3(620.0, 0.16, -420.0 + float(index) * 4.0), Vector3(0.35, 0.025, 3.4), Color(0.98, 0.78, 0.12))
    var hold_sign := Label3D.new()
    hold_sign.name = "TaxiwayHoldShort"
    hold_sign.text = "A  |  HOLD SHORT"
    hold_sign.font_size = 32
    hold_sign.pixel_size = 0.014
    hold_sign.position = Vector3(634.0, 1.4, -420.0)
    hold_sign.rotation.y = PI * 0.5
    hold_sign.modulate = Color(1.0, 0.85, 0.12)
    add_child(hold_sign)

func _build_airport_perimeter() -> void:
    var fence_path := "res://assets/external/packs/airport-terminal-and-ground-operations/airport-terminal-and-ground-operations-perimeter-fence-f8a14e9f.glb"
    if not ResourceLoader.exists(fence_path):
        fence_path = "res://assets/external/packs/aircraft-fleet-and-airfield/aircraft-fleet-and-airfield-perimeter-fence-bay-6fc1d8aa.glb"
    if ResourceLoader.exists(fence_path):
        var packed := load(fence_path) as PackedScene
        if packed != null:
            for index in range(24):
                var fence := packed.instantiate() as Node3D
                if fence == null:
                    continue
                fence.name = "AirportPerimeterFence_%02d" % index
                fence.position = Vector3(450.0 + float(index) * 14.0, 0.0, -485.0)
                fence.scale = Vector3.ONE * 0.9
                add_child(fence)
    _static_surface("AirportPerimeterGatePad", Vector3(640.0, 0.03, -220.0), Vector3(24.0, 0.08, 12.0), Color(0.18, 0.19, 0.18), "airport_access_gate")

func _build_helipad() -> void:
    _static_surface("AirportHelipad", Vector3(748.0, 0.08, -290.0), Vector3(32.0, 0.16, 32.0), Color(0.12, 0.14, 0.14), "airport_helipad")
    _paint_box("HelipadH", Vector3(748.0, 0.18, -290.0), Vector3(9.0, 0.04, 1.3), Color(0.96, 0.96, 0.92))
    _paint_box("HelipadHStem", Vector3(748.0, 0.18, -290.0), Vector3(1.3, 0.04, 9.0), Color(0.96, 0.96, 0.92))
    _static_surface("GovernmentHelipad", Vector3(500.0, 0.08, -260.0), Vector3(28.0, 0.16, 28.0), Color(0.12, 0.14, 0.14), "airport_helipad")
    _paint_box("GovernmentHelipadH", Vector3(500.0, 0.18, -260.0), Vector3(9.0, 0.04, 1.3), Color(0.96, 0.96, 0.92))
    _paint_box("GovernmentHelipadHStem", Vector3(500.0, 0.18, -260.0), Vector3(1.3, 0.04, 9.0), Color(0.96, 0.96, 0.92))

func _spawn_aircraft_fleet() -> void:
    _spawn_aircraft("maritime_patrol", Vector3(500.0, 2.0, -350.0), true, 0.0)
    _spawn_aircraft("military_cargo", Vector3(550.0, 2.0, -350.0), true, 0.0)
    _spawn_aircraft("airliner", Vector3(600.0, 1.8, -350.0), true, 0.0)
    _spawn_aircraft("light_trainer", Vector3(650.0, 1.5, -350.0), true, 0.0)
    _spawn_aircraft("regional_turboprop", Vector3(700.0, 1.5, -350.0), true, 0.0)
    _spawn_aircraft("modern_fighter", Vector3(750.0, 1.8, -350.0), true, 0.0)
    _spawn_aircraft("cargo", Vector3(800.0, 1.8, -350.0), true, 0.0)
    _spawn_aircraft("light_helicopter", Vector3(748.0, 2.0, -290.0), true, 0.0)
    _spawn_aircraft("military_transport_helicopter", Vector3(500.0, 2.4, -260.0), true, 0.0)

func _spawn_aircraft(profile_id: String, at: Vector3, player_access: bool, yaw: float) -> Node3D:
    var aircraft := RigidBody3D.new()
    aircraft.name = "Aircraft_" + profile_id
    aircraft.set_script(AircraftScript)
    aircraft.call("configure", profile_id, player_access)
    var profile: Dictionary = Catalog.get_profile(profile_id)
    aircraft.position = at
    aircraft.position.y = float(profile.get("hull_radius", 1.5)) + (0.30 if bool(profile.get("helicopter", false)) else 0.34)
    aircraft.rotation.y = yaw if bool(profile.get("helicopter", false)) else -PI * 0.5
    add_child(aircraft)
    aircraft_registry.append(aircraft)
    return aircraft

func _spawn_ground_support() -> void:
    var pack := "res://assets/external/packs/airport-terminal-and-ground-operations/"
    var placements := [
        {
            "asset": pack + "airport-terminal-and-ground-operations-baggage-tug-0d9eba83.glb",
            "name": "BaggageTug",
            "route": [Vector3(560.0,0.0,-380.0),Vector3(590.0,0.0,-380.0),Vector3(590.0,0.0,-390.0),Vector3(560.0,0.0,-390.0)],
            "speed": 4.2
        },
        {
            "asset": pack + "airport-terminal-and-ground-operations-catering-truck-5050d392.glb",
            "name": "CateringTruck",
            "route": [Vector3(555.0,0.0,-365.0),Vector3(570.0,0.0,-365.0),Vector3(570.0,0.0,-380.0),Vector3(555.0,0.0,-380.0)],
            "speed": 2.8
        },
        {
            "asset": pack + "airport-terminal-and-ground-operations-pushback-tug-92c14e4b.glb",
            "name": "PushbackTractor",
            "route": [Vector3(690.0,0.0,-375.0),Vector3(710.0,0.0,-375.0),Vector3(710.0,0.0,-355.0),Vector3(690.0,0.0,-355.0)],
            "speed": 2.2
        },
        {
            "asset": pack + "airport-terminal-and-ground-operations-belt-loader-7a07005e.glb",
            "name": "BeltLoader",
            "route": [Vector3(700.0,0.0,-340.0),Vector3(720.0,0.0,-340.0),Vector3(720.0,0.0,-325.0),Vector3(700.0,0.0,-325.0)],
            "speed": 1.8
        },
        {
            "asset": pack + "airport-terminal-and-ground-operations-fuel-bowser-f9e4337c.glb",
            "name": "FuelBowser",
            "route": [Vector3(730.0,0.0,-375.0),Vector3(750.0,0.0,-375.0),Vector3(750.0,0.0,-390.0),Vector3(730.0,0.0,-390.0)],
            "speed": 2.0
        },
        {
            "asset": pack + "airport-terminal-and-ground-operations-apron-bus-81db436a.glb",
            "name": "ApronPassengerBus",
            "route": [Vector3(500.0,0.0,-335.0),Vector3(520.0,0.0,-335.0),Vector3(520.0,0.0,-325.0),Vector3(500.0,0.0,-325.0)],
            "speed": 3.5
        }
    ]
    for placement in placements:
        var vehicle := CharacterBody3D.new()
        vehicle.set_script(load("res://scripts/airport_ground_vehicle.gd"))
        vehicle.call("configure", str(placement["asset"]), str(placement["name"]), placement["route"], float(placement["speed"]))
        var route: Array = placement["route"]
        vehicle.position = route[0]
        add_child(vehicle)
        ground_service_registry.append(vehicle)

func request_runway_clearance(callsign: String, operation: String = "departure") -> bool:
    if atc_controller == null:
        return false
    var granted := bool(atc_controller.call("request_runway_clearance", callsign, operation))
    var state: Dictionary = atc_controller.call("get_state")
    runway_available = not bool(state.get("runway_occupied", false))
    return granted

func release_runway(callsign: String) -> bool:
    if atc_controller == null:
        return false
    var released := bool(atc_controller.call("release_runway", callsign))
    var state: Dictionary = atc_controller.call("get_state")
    runway_available = not bool(state.get("runway_occupied", false))
    return released


func _paint_box(label: String, at: Vector3, dimensions: Vector3, tint: Color) -> void:
    var mark := MeshInstance3D.new()
    mark.name = label
    var mesh := BoxMesh.new()
    mesh.size = dimensions
    mark.mesh = mesh
    mark.position = at
    mark.material_override = _material(tint, 0.85)
    add_child(mark)

func _material(tint: Color, roughness: float = 0.92) -> StandardMaterial3D:
    var material := StandardMaterial3D.new()
    material.albedo_color = tint
    material.roughness = roughness
    return material

func get_airport_status() -> Dictionary:
    return {
        "runway_id": active_runway_id,
        "runway_available": runway_available,
        "aircraft_count": aircraft_registry.size(),
        "ground_support_count": ground_service_registry.size(),
        "player_aircraft": aircraft_registry.filter(func(item: Node3D) -> bool: return item.is_in_group("playable_aircraft")).size(),
        "active": airport_active,
        "atc": atc_controller.call("get_state") if atc_controller != null else {}
    }
