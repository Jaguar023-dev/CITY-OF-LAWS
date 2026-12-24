extends Node3D
class_name CityTrafficManager

const TRAFFIC_COUNT: int = 24
const ROUTE_LIMIT: float = 76.0
var rng := RandomNumberGenerator.new()
var player: Node3D

func _ready() -> void:
    rng.seed = 20261222
    player = get_tree().get_first_node_in_group("player") as Node3D
    var signal_controller := Node3D.new()
    signal_controller.set_script(load("res://scripts/traffic_signal_controller.gd"))
    add_child(signal_controller)
    _spawn_traffic()

func _spawn_traffic() -> void:
    var vehicle_script: Script = load("res://scripts/traffic_vehicle.gd")
    var palette: Array[Color] = [
        Color(0.68,0.12,0.09), Color(0.12,0.22,0.34), Color(0.76,0.72,0.59),
        Color(0.12,0.13,0.14), Color(0.68,0.55,0.12), Color(0.22,0.32,0.22),
        Color(0.72,0.72,0.69), Color(0.36,0.16,0.12)
    ]
    for index in range(TRAFFIC_COUNT):
        var vehicle := CharacterBody3D.new()
        vehicle.set_script(vehicle_script)
        var horizontal := index % 2 == 0
        var direction := 1.0 if (index / 2) % 2 == 0 else -1.0
        var axis := Vector3(direction,0.0,0.0) if horizontal else Vector3(0.0,0.0,direction)
        vehicle.set("travel_axis", axis)
        vehicle.set("cruise_speed", rng.randf_range(6.5, 13.5))
        vehicle.set("paint", palette[index % palette.size()])
        var kind := "Sedan"
        match index % 14:
            12:
                kind = "Motorcycle"
            13:
                kind = "Scooter"
            0, 7:
                kind = "Taxi"
            1:
                kind = "Police"
            2, 8:
                kind = "Hatchback"
            3:
                kind = "SUV"
            4:
                kind = "Pickup"
            5, 10:
                kind = "Van"
            6:
                kind = "Truck"
            9, 11:
                kind = "Bus"
        vehicle.set("vehicle_kind", kind)
        # Vehicles follow a four-sided street circuit, turning at real intersections
        # instead of travelling endlessly through the same buildings.
        var clockwise_route: Array[Vector3] = [
            Vector3(-52.0, 0.0, -52.0),
            Vector3(52.0, 0.0, -52.0),
            Vector3(52.0, 0.0, 52.0),
            Vector3(-52.0, 0.0, 52.0)
        ]
        var counterclockwise_route: Array[Vector3] = [
            Vector3(-56.0, 0.0, -56.0),
            Vector3(-56.0, 0.0, 56.0),
            Vector3(56.0, 0.0, 56.0),
            Vector3(56.0, 0.0, -56.0)
        ]
        var route: Array[Vector3] = clockwise_route if index % 2 == 0 else counterclockwise_route
        var segment := index % route.size()
        var spacing_slot := int(index / route.size())
        var fraction := float(spacing_slot) / 6.0
        var next_segment := (segment + 1) % route.size()
        vehicle.set("route_points", route)
        vehicle.set("route_index", next_segment)
        vehicle.position = route[segment].lerp(route[next_segment], fraction)
        vehicle.position.y = 0.14
        add_child(vehicle)

    _spawn_highway_traffic()

func _spawn_highway_traffic() -> void:
    var vehicle_script: Script = load("res://scripts/traffic_vehicle.gd")
    var highway_node := get_parent().get_node_or_null("HighwayInterchanges")
    if highway_node == null:
        push_error("Highway traffic cannot start: physical interchange node is missing.")
        return
    var physical_routes: Array = highway_node.get("expressway_traffic_paths")
    if physical_routes.size() != 8:
        push_error("Highway traffic requires eight physical carriageway routes; found %d." % physical_routes.size())
        return
    for index in range(physical_routes.size()):
        var source_route: Array = physical_routes[index]
        if source_route.size() != 2:
            push_error("Expressway carriageway route %d must have two endpoints." % index)
            return
        var start_point: Vector3 = source_route[0]
        var finish_point: Vector3 = source_route[1]
        var route: Array[Vector3] = [start_point, finish_point]
        var vehicle := CharacterBody3D.new()
        vehicle.set_script(vehicle_script)
        vehicle.name = "ExpresswayVehicle_%02d" % index
        vehicle.add_to_group("highway_traffic")
        vehicle.set("vehicle_kind", "Bus" if index == 3 else ("Truck" if index == 6 else "Sedan"))
        vehicle.set("cruise_speed", rng.randf_range(13.0, 18.0))
        vehicle.set("route_points", route)
        vehicle.set("route_index", 1)
        vehicle.position = start_point.lerp(finish_point, 0.12 + float(index % 3) * 0.08)
        vehicle.position.y = 0.14
        add_child(vehicle)

    _spawn_ramp_traffic()

func _spawn_ramp_traffic() -> void:
    var vehicle_script: Script = load("res://scripts/traffic_vehicle.gd")
    var highway_node := get_parent().get_node_or_null("HighwayInterchanges")
    if highway_node == null:
        push_error("Ramp traffic cannot start: physical interchange node is missing.")
        return
    var physical_paths: Array = highway_node.get("ramp_paths")
    if physical_paths.size() != 8:
        push_error("Ramp traffic requires eight physical ramp paths; found %d." % physical_paths.size())
        return

    # Use the exact path arrays owned by the geometry builder. This prevents
    # the traffic routes and the collision-backed ramps drifting apart.
    for route_index in range(physical_paths.size()):
        var path: Array = physical_paths[route_index]
        if path.size() != 4:
            push_error("Physical ramp %d does not have four authored path points." % route_index)
            return
        var route: Array[Vector3] = [
            path[0], path[1], path[2], path[3], path[2], path[1]
        ]
        var vehicle := CharacterBody3D.new()
        vehicle.set_script(vehicle_script)
        vehicle.name = "HighwayRampVehicle_%02d" % route_index
        vehicle.add_to_group("highway_ramp_traffic")
        vehicle.set("vehicle_kind", "Sedan")
        vehicle.set("cruise_speed", 3.0)
        vehicle.set("route_points", route)
        vehicle.set("route_index", 3)
        vehicle.position = path[2].lerp(path[3], 0.45)
        # Ramp surface top is y=0.125 m; keep the vehicle collision box
        # just above it instead of spawning inside the asphalt collider.
        vehicle.position.y = 0.15
        add_child(vehicle)

    # Keep ambient models outside this physics-vehicle manager so the
    # manager's children remain exclusively CharacterBody3D traffic actors.
    var ambient_population := Node3D.new()
    ambient_population.name = "AmbientTrafficPopulation"
    ambient_population.set_script(load("res://scripts/ambient_traffic_population.gd"))
    get_parent().add_child(ambient_population)
