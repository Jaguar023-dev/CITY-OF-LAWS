extends Node3D
class_name CityTrafficManager

const TRAFFIC_COUNT: int = 18
const ROUTE_LIMIT: float = 76.0
var rng := RandomNumberGenerator.new()
var player: Node3D

func _ready() -> void:
    rng.seed = 20261222
    player = get_tree().get_first_node_in_group("player") as Node3D
    _spawn_traffic()

func _spawn_traffic() -> void:
    var vehicle_script: Script = load("res://scripts/traffic_vehicle.gd")
    var palette: Array[Color] = [
        Color(0.68,0.12,0.09), Color(0.12,0.22,0.34), Color(0.76,0.72,0.59),
        Color(0.12,0.13,0.14), Color(0.68,0.55,0.12), Color(0.22,0.32,0.22),
        Color(0.72,0.72,0.69), Color(0.36,0.16,0.12)
    ]
    for index in range(TRAFFIC_COUNT):
        var vehicle := AnimatableBody3D.new()
        vehicle.set_script(vehicle_script)
        var horizontal := index % 2 == 0
        var direction := 1.0 if (index / 2) % 2 == 0 else -1.0
        var axis := Vector3(direction,0.0,0.0) if horizontal else Vector3(0.0,0.0,direction)
        vehicle.set("travel_axis", axis)
        vehicle.set("cruise_speed", rng.randf_range(6.5, 13.5))
        vehicle.set("paint", palette[index % palette.size()])
        var kind := "Sedan"
        match index % 12:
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
        var lane := 2.0 if direction > 0.0 else -2.0
        var route_index := int(index / 4) - 2
        var road_coordinate := route_index * 18.0 + lane
        if index >= 14:
            road_coordinate = (70.0 if index % 4 < 2 else -70.0) + lane * 0.65
        if horizontal:
            vehicle.position = Vector3(rng.randf_range(-ROUTE_LIMIT,ROUTE_LIMIT),0.06,road_coordinate)
        else:
            vehicle.position = Vector3(road_coordinate,0.06,rng.randf_range(-ROUTE_LIMIT,ROUTE_LIMIT))
        add_child(vehicle)
