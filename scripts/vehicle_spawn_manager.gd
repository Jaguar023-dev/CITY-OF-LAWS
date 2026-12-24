extends Node3D
class_name MwangazaVehicleSpawnManager

const Catalog = preload("res://scripts/vehicle_catalog.gd")
const Transport = preload("res://scripts/transport_network.gd")

var spawned_vehicles: Array[Node3D] = []

func _ready() -> void:
    name = "PlayerVehicleFleet"
    _spawn_parking_fleet()

func _spawn_parking_fleet() -> void:
    var lots: Array = Transport.get_parking_facilities()
    var fleet := ["sedan", "taxi", "suv", "pickup", "van", "police", "bus", "truck", "sports", "compact", "motorcycle", "scooter"]
    var slot := 0
    for lot_index in range(lots.size()):
        var lot: Dictionary = lots[lot_index]
        var center: Vector3 = lot.get("position", Vector3.ZERO)
        var spaces := mini(2, int(lot.get("spaces", 2)))
        for space_index in range(spaces):
            var vehicle_id: String = fleet[slot % fleet.size()]
            slot += 1
            var vehicle := VehicleBody3D.new()
            vehicle.set_script(load("res://scripts/drivable_vehicle.gd"))
            vehicle.set("vehicle_id", vehicle_id)
            vehicle.set("parked", true)
            vehicle.name = "Parked_" + str(lot.get("id", "lot")) + "_" + str(space_index + 1)
            vehicle.position = center + Vector3(float(space_index) * 3.4 - 1.7, 0.72, 0.0)
            vehicle.rotation.y = PI if lot_index % 2 == 0 else 0.0
            vehicle.set_meta("parking_facility_id", str(lot.get("id", "")))
            add_child(vehicle)
            spawned_vehicles.append(vehicle)

func get_spawned_vehicle_count() -> int:
    return spawned_vehicles.size()
