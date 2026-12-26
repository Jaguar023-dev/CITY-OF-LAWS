extends Node3D
class_name EmergencyServices
## Offline emergency incident registry and road-routed response-unit foundation.

const MapData = preload("res://scripts/map_data.gd")
const Transport = preload("res://scripts/transport_network.gd")
const TrafficVehicleScript = preload("res://scripts/traffic_vehicle.gd")

signal incident_updated(incident_id: String, status: String)

var _units: Dictionary = {}
var _incidents: Array[Dictionary] = []
var _next_incident_number: int = 1

func _ready() -> void:
    name = "EmergencyServices"
    add_to_group("emergency_services")
    _register_unit("police_central_01", "police", "Mwangaza Central Police Station", Vector3(27.0, 0.0, 27.0), "Police", 13.0)
    _register_unit("police_regional_01", "police", "Mwangaza Police Headquarters", Vector3(-388.0, 0.0, 252.0), "Police", 13.0)
    _register_unit("police_airport_01", "police", "Mwangaza Airport Police Station", Vector3(510.0, 0.0, -200.0), "Police", 13.0)
    _register_unit("fire_central_01", "fire", "Mwangaza Fire and Rescue Station", Vector3(-120.0, 0.0, 120.0), "FireEngine", 11.0)
    _register_unit("fire_regional_01", "fire", "Mwangaza District Fire and Rescue Station", Vector3(-252.0, 0.0, 388.0), "FireEngine", 11.0)
    _register_unit("fire_airport_01", "fire", "Mwangaza Airport Fire and Rescue Station", Vector3(572.0, 0.0, -388.0), "FireEngine", 11.0)
    _register_unit("ambulance_general_01", "medical", "Mwangaza General Hospital Ambulance Bay", Vector3(-388.0, 0.0, -68.0), "Ambulance", 12.0)
    _register_unit("ambulance_airport_01", "medical", "Mwangaza Airport Medical Response Station", Vector3(772.0, 0.0, -420.0), "Ambulance", 12.0)

func _register_unit(unit_id: String, service: String, station_name: String, base_position: Vector3, vehicle_kind: String, response_speed: float) -> void:
    _units[unit_id] = {
        "id": unit_id,
        "service": service,
        "station_name": station_name,
        "base_position": base_position,
        "vehicle_kind": vehicle_kind,
        "response_speed": response_speed,
        "status": "available",
        "active_vehicle_instance_id": 0
    }

func get_unit_registry() -> Array[Dictionary]:
    var result: Array[Dictionary] = []
    for unit_value in _units.values():
        var unit: Dictionary = (unit_value as Dictionary).duplicate(true)
        unit.erase("active_vehicle_instance_id")
        result.append(unit)
    return result

func get_incident_registry() -> Array[Dictionary]:
    return _incidents.duplicate(true)

func get_incident(incident_id: String) -> Dictionary:
    for incident in _incidents:
        if str(incident.get("id", "")) == incident_id:
            return incident.duplicate(true)
    return {}

func get_available_unit_count(service: String = "") -> int:
    var count := 0
    for unit_value in _units.values():
        var unit: Dictionary = unit_value
        if str(unit.get("status", "")) == "available" and (service.is_empty() or str(unit.get("service", "")) == service):
            count += 1
    return count

func create_incident(incident_type: String, location: Vector3, description: String = "") -> Dictionary:
    var kind := incident_type.to_lower().strip_edges()
    if kind not in ["police", "fire", "medical"]:
        return {"ok": false, "error": "Incident type must be police, fire or medical."}
    var unit_id := _nearest_available_unit(kind, location)
    if unit_id.is_empty():
        return {"ok": false, "error": "No available %s response unit." % kind}
    var unit: Dictionary = _units[unit_id]
    var base_position: Vector3 = unit.get("base_position", Vector3.ZERO)
    var route_result: Dictionary = MapData.find_route(base_position, location, Transport.get_road_segments())
    if not bool(route_result.get("ok", false)):
        return {"ok": false, "error": str(route_result.get("error", "No emergency road route is available."))}
    var route_points: Array[Vector3] = []
    for route_value in route_result.get("path", []):
        if route_value is Vector3:
            route_points.append(route_value)
    if route_points.size() < 2:
        return {"ok": false, "error": "Emergency route did not contain enough road waypoints."}

    var vehicle := CharacterBody3D.new()
    vehicle.set_script(TrafficVehicleScript)
    vehicle.name = "EmergencyResponse_%s_%s" % [kind.capitalize(), str(_next_incident_number)]
    vehicle.set("vehicle_kind", str(unit.get("vehicle_kind", "Police")))
    vehicle.set("cruise_speed", float(unit.get("response_speed", 12.0)))
    vehicle.set("route_points", route_points)
    vehicle.set("route_index", 0)
    vehicle.set("is_emergency_vehicle", true)
    vehicle.position = base_position + Vector3(0.0, 0.04, 0.0)
    vehicle.set_meta("emergency_unit_id", unit_id)
    vehicle.add_to_group("emergency_vehicles")
    add_child(vehicle)

    var incident_id := "INC-%04d" % _next_incident_number
    _next_incident_number += 1
    var incident := {
        "id": incident_id,
        "type": kind,
        "description": description,
        "location": location,
        "status": "en_route",
        "unit_id": unit_id,
        "vehicle_instance_id": vehicle.get_instance_id(),
        "route_distance_m": float(route_result.get("distance_m", 0.0)),
        "route_points": route_points.size()
    }
    _incidents.append(incident)
    unit["status"] = "en_route"
    unit["active_vehicle_instance_id"] = vehicle.get_instance_id()
    _units[unit_id] = unit
    incident_updated.emit(incident_id, "en_route")
    return {"ok": true, "incident_id": incident_id, "unit_id": unit_id, "route_distance_m": incident["route_distance_m"], "route_points": route_points.size()}

func dispatch_incident(incident_type: String, location: Vector3, description: String = "") -> Dictionary:
    return create_incident(incident_type, location, description)

func resolve_incident(incident_id: String) -> bool:
    for index in range(_incidents.size()):
        var incident: Dictionary = _incidents[index]
        if str(incident.get("id", "")) != incident_id:
            continue
        if str(incident.get("status", "")) == "resolved":
            return true
        var unit_id := str(incident.get("unit_id", ""))
        var unit: Dictionary = _units.get(unit_id, {})
        var vehicle_id := int(incident.get("vehicle_instance_id", 0))
        var vehicle := instance_from_id(vehicle_id) as Node3D
        if is_instance_valid(vehicle):
            var base_position: Vector3 = unit.get("base_position", vehicle.global_position)
            var return_result: Dictionary = MapData.find_route(vehicle.global_position, base_position, Transport.get_road_segments())
            var return_points: Array[Vector3] = []
            if bool(return_result.get("ok", false)):
                for route_value in return_result.get("path", []):
                    if route_value is Vector3:
                        return_points.append(route_value)
            if return_points.size() >= 2:
                vehicle.set("route_points", return_points)
                vehicle.set("route_index", 0)
                vehicle.set("cruise_speed", 8.0)
                vehicle.set("current_speed", minf(float(vehicle.get("current_speed")), 8.0))
                unit["status"] = "returning"
            else:
                vehicle.queue_free()
                unit["status"] = "available"
                unit["active_vehicle_instance_id"] = 0
        else:
            unit["status"] = "available"
            unit["active_vehicle_instance_id"] = 0
        _units[unit_id] = unit
        incident["status"] = "resolved"
        _incidents[index] = incident
        incident_updated.emit(incident_id, "resolved")
        return true
    return false

func _process(_delta: float) -> void:
    for index in range(_incidents.size()):
        var incident: Dictionary = _incidents[index]
        if str(incident.get("status", "")) != "en_route":
            continue
        var vehicle := instance_from_id(int(incident.get("vehicle_instance_id", 0))) as Node3D
        if not is_instance_valid(vehicle):
            incident["status"] = "unit_unavailable"
            _incidents[index] = incident
            incident_updated.emit(str(incident.get("id", "")), "unit_unavailable")
            continue
        var target: Vector3 = incident.get("location", Vector3.ZERO)
        if vehicle.global_position.distance_to(target) <= 6.5:
            var empty_route: Array[Vector3] = []
            vehicle.set("route_points", empty_route)
            vehicle.set("current_speed", 0.0)
            vehicle.set("velocity", Vector3.ZERO)
            incident["status"] = "on_scene"
            _incidents[index] = incident
            var unit_id := str(incident.get("unit_id", ""))
            var unit: Dictionary = _units.get(unit_id, {})
            unit["status"] = "on_scene"
            _units[unit_id] = unit
            incident_updated.emit(str(incident.get("id", "")), "on_scene")

    for unit_id_value in _units.keys():
        var unit_id := str(unit_id_value)
        var unit: Dictionary = _units[unit_id]
        if str(unit.get("status", "")) != "returning":
            continue
        var vehicle := instance_from_id(int(unit.get("active_vehicle_instance_id", 0))) as Node3D
        var base_position: Vector3 = unit.get("base_position", Vector3.ZERO)
        if not is_instance_valid(vehicle) or vehicle.global_position.distance_to(base_position) <= 8.0:
            if is_instance_valid(vehicle):
                vehicle.queue_free()
            unit["status"] = "available"
            unit["active_vehicle_instance_id"] = 0
            _units[unit_id] = unit

func _nearest_available_unit(service: String, location: Vector3) -> String:
    var selected_id := ""
    var nearest_distance := INF
    for unit_id_value in _units.keys():
        var unit_id := str(unit_id_value)
        var unit: Dictionary = _units[unit_id]
        if str(unit.get("service", "")) != service or str(unit.get("status", "")) != "available":
            continue
        var base_position: Vector3 = unit.get("base_position", Vector3.ZERO)
        var distance := base_position.distance_to(location)
        if distance < nearest_distance:
            nearest_distance = distance
            selected_id = unit_id
    return selected_id
