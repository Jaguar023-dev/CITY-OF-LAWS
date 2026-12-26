extends Node3D
class_name EmergencyServices
const MapData = preload("res://scripts/map_data.gd")
const Transport = preload("res://scripts/transport_network.gd")
const TrafficVehicleScript = preload("res://scripts/traffic_vehicle.gd")
const HOSPITAL_TRANSFER_BAY := Vector3(-425.0, 0.0, -105.0)
signal incident_updated(incident_id: String, status: String)
var _units: Dictionary = {}
var _incidents: Array[Dictionary] = []
var _next_incident_number: int = 1

func _ready() -> void:
    name = "EmergencyServices"
    add_to_group("emergency_services")
    _register_unit("police_central_01", "police", "Mwangaza Central Police Station", Vector3(27,0,27), "Police", 13.0)
    _register_unit("police_regional_01", "police", "Mwangaza Police Headquarters", Vector3(-388,0,252), "Police", 13.0)
    _register_unit("police_airport_01", "police", "Mwangaza Airport Police Station", Vector3(510,0,-200), "Police", 13.0)
    _register_unit("fire_central_01", "fire", "Mwangaza Fire and Rescue Station", Vector3(-120,0,120), "FireEngine", 11.0)
    _register_unit("fire_regional_01", "fire", "Mwangaza District Fire and Rescue Station", Vector3(-252,0,388), "FireEngine", 11.0)
    _register_unit("fire_airport_01", "fire", "Mwangaza Airport Fire and Rescue Station", Vector3(572,0,-388), "FireEngine", 11.0)
    _register_unit("ambulance_general_01", "medical", "Mwangaza General Hospital Ambulance Bay", Vector3(-388,0,-68), "Ambulance", 12.0)
    _register_unit("ambulance_airport_01", "medical", "Mwangaza Airport Medical Response Station", Vector3(772,0,-420), "Ambulance", 12.0)

func _register_unit(unit_id: String, service: String, station_name: String, station_position: Vector3, vehicle_kind: String, response_speed: float) -> void:
    var road_bay_position := _nearest_station_road_position(station_position)
    _units[unit_id] = {"id":unit_id,"service":service,"station_name":station_name,"station_position":station_position,"base_position":road_bay_position,"vehicle_kind":vehicle_kind,"response_speed":response_speed,"status":"available","active_vehicle_instance_id":0}

func _nearest_station_road_position(station_position: Vector3) -> Vector3:
    var selected_position := station_position
    var nearest_distance := INF
    for road in Transport.get_road_segments():
        var from_value: Variant = road.get("from", Vector3.ZERO)
        var to_value: Variant = road.get("to", Vector3.ZERO)
        if not from_value is Vector3 or not to_value is Vector3:
            continue
        var road_start: Vector3 = from_value
        var road_end: Vector3 = to_value
        var segment := road_end - road_start
        var horizontal_segment := Vector2(segment.x, segment.z)
        var horizontal_station := Vector2(station_position.x-road_start.x, station_position.z-road_start.z)
        var denominator := horizontal_segment.length_squared()
        var weight := clampf(horizontal_station.dot(horizontal_segment) / denominator, 0.0, 1.0) if denominator > 0.001 else 0.0
        var road_point := road_start.lerp(road_end, weight)
        var distance := Vector2(road_point.x-station_position.x, road_point.z-station_position.z).length()
        if distance < nearest_distance:
            nearest_distance = distance
            selected_position = road_point
    if nearest_distance > 90.0:
        push_warning("No registered road segment found within 90 metres of an emergency station; retaining its station anchor.")
        return station_position
    return selected_position

func get_unit_registry() -> Array[Dictionary]:
    var result: Array[Dictionary] = []
    for value in _units.values():
        var unit: Dictionary = (value as Dictionary).duplicate(true)
        var vehicle := instance_from_id(int(unit.get("active_vehicle_instance_id",0))) as Node3D
        unit["current_position"] = vehicle.global_position if is_instance_valid(vehicle) else unit.get("base_position",Vector3.ZERO)
        unit.erase("active_vehicle_instance_id")
        result.append(unit)
    return result

func get_incident_registry() -> Array[Dictionary]:
    var result: Array[Dictionary] = []
    for item in _incidents:
        var incident: Dictionary = item.duplicate(true)
        var vehicle := instance_from_id(int(incident.get("vehicle_instance_id",0))) as Node3D
        if is_instance_valid(vehicle):
            incident["unit_position"] = vehicle.global_position
        result.append(incident)
    return result

func get_active_incident_registry() -> Array[Dictionary]:
    var result: Array[Dictionary] = []
    for incident in get_incident_registry():
        if str(incident.get("status","")) not in ["resolved","cancelled","unit_unavailable","route_error"]:
            result.append(incident)
    return result

func get_incident(incident_id: String) -> Dictionary:
    for incident in get_incident_registry():
        if str(incident.get("id","")) == incident_id:
            return incident
    return {}

func get_available_unit_count(service: String = "") -> int:
    var count := 0
    for value in _units.values():
        var unit: Dictionary = value
        if str(unit.get("status","")) == "available" and (service.is_empty() or str(unit.get("service","")) == service):
            count += 1
    return count

func create_incident(incident_type: String, location: Vector3, description: String = "", preferred_unit_id: String = "") -> Dictionary:
    var kind := incident_type.to_lower().strip_edges()
    if kind not in ["police","fire","medical"]:
        return {"ok":false,"error":"Incident type must be police, fire or medical."}
    var unit_id := _nearest_available_unit(kind,location,preferred_unit_id)
    if unit_id.is_empty():
        return {"ok":false,"error":"No available %s response unit." % kind}
    var unit: Dictionary = _units[unit_id]
    var base: Vector3 = unit.get("base_position",Vector3.ZERO)
    var route_result: Dictionary = MapData.find_route(base,location,Transport.get_road_segments())
    if not bool(route_result.get("ok",false)):
        return {"ok":false,"error":str(route_result.get("error","No emergency road route is available."))}
    var points: Array[Vector3] = []
    for value in route_result.get("path",[]):
        if value is Vector3:
            points.append(value)
    if points.size() < 2:
        return {"ok":false,"error":"Emergency route did not contain enough road waypoints."}
    var incident_id := "INC-%04d" % _next_incident_number
    var vehicle := CharacterBody3D.new()
    vehicle.set_script(TrafficVehicleScript)
    vehicle.name = "EmergencyResponse_%s_%s" % [kind.capitalize(),str(_next_incident_number)]
    vehicle.set("vehicle_kind",str(unit.get("vehicle_kind","Police")))
    vehicle.set("cruise_speed",float(unit.get("response_speed",12.0)))
    vehicle.set("route_points",points)
    vehicle.set("route_index",0)
    vehicle.set("route_is_loop",false)
    vehicle.set("route_completed",false)
    vehicle.set("is_emergency_vehicle",true)
    vehicle.position = base + Vector3(0,0.04,0)
    vehicle.set_meta("emergency_unit_id",unit_id)
    vehicle.set_meta("emergency_incident_id",incident_id)
    vehicle.add_to_group("emergency_vehicles")
    add_child(vehicle)
    var district_streamer := get_tree().get_first_node_in_group("world_district_streamer")
    if district_streamer != null and district_streamer.has_method("refresh_for_active_vehicles"):
        district_streamer.call("refresh_for_active_vehicles")
    _next_incident_number += 1
    var incident := {"id":incident_id,"type":kind,"description":description,"location":location,"status":"en_route","unit_id":unit_id,"vehicle_instance_id":vehicle.get_instance_id(),"route_distance_m":float(route_result.get("distance_m",0.0)),"route_points":points.size(),"travelled_distance_m":0.0,"scene_elapsed":0.0,"scene_action_complete":false,"scene_action":_scene_action_for(kind)}
    _incidents.append(incident)
    unit["status"] = "en_route"
    unit["active_vehicle_instance_id"] = vehicle.get_instance_id()
    _units[unit_id] = unit
    incident_updated.emit(incident_id,"en_route")
    return {"ok":true,"incident_id":incident_id,"unit_id":unit_id,"route_distance_m":incident["route_distance_m"],"route_points":points.size()}

func dispatch_incident(incident_type: String, location: Vector3, description: String = "") -> Dictionary:
    return create_incident(incident_type,location,description)

func resolve_incident(incident_id: String) -> bool:
    for i in range(_incidents.size()):
        var incident: Dictionary = _incidents[i]
        if str(incident.get("id","")) != incident_id:
            continue
        if str(incident.get("status","")) in ["resolved","transporting","returning"]:
            return true
        if str(incident.get("status","")) not in ["on_scene","working"]:
            return false
        var unit_id := str(incident.get("unit_id",""))
        var unit: Dictionary = _units.get(unit_id,{})
        var vehicle := instance_from_id(int(incident.get("vehicle_instance_id",0))) as Node3D
        if not is_instance_valid(vehicle):
            return false
        var destination: Vector3 = unit.get("base_position",vehicle.global_position)
        var next_status := "returning"
        if str(incident.get("type","")) == "medical":
            destination = HOSPITAL_TRANSFER_BAY
            next_status = "transporting"
            incident["patient_status"] = "stabilised_for_hospital_transfer"
            incident["hospital_position"] = destination
        var result: Dictionary = MapData.find_route(vehicle.global_position,destination,Transport.get_road_segments())
        var route_points: Array[Vector3] = []
        if bool(result.get("ok",false)):
            for point in result.get("path",[]):
                if point is Vector3:
                    route_points.append(point)
        if route_points.size() >= 2:
            vehicle.set("route_points",route_points)
            vehicle.set("route_index",0)
            vehicle.set("route_is_loop",false)
            vehicle.set("route_completed",false)
            vehicle.set("cruise_speed",8.0)
            vehicle.set("current_speed",0.0)
            unit["status"] = next_status
            incident["status"] = next_status
            _units[unit_id] = unit
            _incidents[i] = incident
            incident_updated.emit(incident_id,next_status)
            return true
        if next_status == "transporting":
            incident["patient_status"] = "delivered_to_hospital"
                incident["hospital_arrival_position"] = vehicle.global_position
        vehicle.queue_free()
        unit["status"] = "available"
        unit["active_vehicle_instance_id"] = 0
        _units[unit_id] = unit
        incident["status"] = "resolved"
        _incidents[i] = incident
        incident_updated.emit(incident_id,"resolved")
        return true
    return false

func cancel_incident(incident_id: String) -> bool:
    for i in range(_incidents.size()):
        var incident: Dictionary = _incidents[i]
        if str(incident.get("id","")) != incident_id or str(incident.get("status","")) in ["resolved","cancelled"]:
            continue
        var unit_id := str(incident.get("unit_id",""))
        var unit: Dictionary = _units.get(unit_id,{})
        var vehicle := instance_from_id(int(incident.get("vehicle_instance_id",0))) as Node3D
        if is_instance_valid(vehicle):
            vehicle.queue_free()
        unit["status"] = "available"
        unit["active_vehicle_instance_id"] = 0
        _units[unit_id] = unit
        incident["status"] = "cancelled"
        _incidents[i] = incident
        incident_updated.emit(incident_id,"cancelled")
        return true
    return false

func _process(delta: float) -> void:
    for i in range(_incidents.size()):
        var incident: Dictionary = _incidents[i]
        var status := str(incident.get("status",""))
        var vehicle := instance_from_id(int(incident.get("vehicle_instance_id",0))) as Node3D
        if status == "en_route":
            if not is_instance_valid(vehicle):
                incident["status"] = "unit_unavailable"
                _incidents[i] = incident
                incident_updated.emit(str(incident.get("id","")),"unit_unavailable")
                continue
            incident["travelled_distance_m"] = float(incident.get("travelled_distance_m",0.0)) + Vector2(vehicle.velocity.x,vehicle.velocity.z).length() * delta
            if bool(vehicle.get("route_completed")):
                var target: Vector3 = incident.get("location",Vector3.ZERO)
                if vehicle.global_position.distance_to(target) > 2.5:
                    incident["status"] = "route_error"
                    _incidents[i] = incident
                    incident_updated.emit(str(incident.get("id","")),"route_error")
                    continue
                vehicle.set("current_speed",0.0)
                vehicle.set("velocity",Vector3.ZERO)
                incident["status"] = "on_scene"
                incident["arrived_position"] = vehicle.global_position
                var unit_id := str(incident.get("unit_id",""))
                var unit: Dictionary = _units.get(unit_id,{})
                unit["status"] = "on_scene"
                _units[unit_id] = unit
                incident_updated.emit(str(incident.get("id","")),"on_scene")
        elif status == "on_scene":
            incident["scene_elapsed"] = float(incident.get("scene_elapsed",0.0)) + delta
            if float(incident["scene_elapsed"]) >= 5.0 and not bool(incident.get("scene_action_complete",false)):
                incident["scene_action_complete"] = true
                incident["status"] = "working"
                _incidents[i] = incident
                incident_updated.emit(str(incident.get("id","")),"working")
        elif status == "working":
            incident["scene_elapsed"] = float(incident.get("scene_elapsed",0.0)) + delta
            if float(incident["scene_elapsed"]) >= 15.0 and not bool(incident.get("auto_resolution_requested",false)):
                incident["auto_resolution_requested"] = true
                _incidents[i] = incident
                call_deferred("resolve_incident",str(incident.get("id","")))
                continue
        elif status == "transporting":
            if not is_instance_valid(vehicle):
                incident["status"] = "unit_unavailable"
                _incidents[i] = incident
                incident_updated.emit(str(incident.get("id","")),"unit_unavailable")
                continue
            if bool(vehicle.get("route_completed")):
                var hospital: Vector3 = incident.get("hospital_position",Vector3(-388.0,0.0,-68.0))
                if vehicle.global_position.distance_to(hospital) > 2.5:
                    incident["status"] = "route_error"
                    _incidents[i] = incident
                    incident_updated.emit(str(incident.get("id","")),"route_error")
                    continue
                incident["patient_status"] = "delivered_to_hospital"
                incident["hospital_arrival_position"] = vehicle.global_position
                var unit_id := str(incident.get("unit_id",""))
                var unit: Dictionary = _units.get(unit_id,{})
                var base: Vector3 = unit.get("base_position",hospital)
                var return_result: Dictionary = MapData.find_route(vehicle.global_position,base,Transport.get_road_segments())
                var return_points: Array[Vector3] = []
                if bool(return_result.get("ok",false)):
                    for point in return_result.get("path",[]):
                        if point is Vector3:
                            return_points.append(point)
                if return_points.size() >= 2:
                    vehicle.set("route_points",return_points)
                    vehicle.set("route_index",0)
                    vehicle.set("route_is_loop",false)
                    vehicle.set("route_completed",false)
                    vehicle.set("cruise_speed",8.0)
                    vehicle.set("current_speed",0.0)
                    unit["status"] = "returning"
                    incident["status"] = "returning"
                    _units[unit_id] = unit
                    incident_updated.emit(str(incident.get("id","")),"returning")
                else:
                    vehicle.queue_free()
                    unit["status"] = "available"
                    unit["active_vehicle_instance_id"] = 0
                    _units[unit_id] = unit
                    incident["status"] = "resolved"
                    incident_updated.emit(str(incident.get("id","")), "resolved")
        _incidents[i] = incident
    for value in _units.keys():
        var unit_id := str(value)
        var unit: Dictionary = _units[unit_id]
        if str(unit.get("status","")) != "returning":
            continue
        var return_vehicle := instance_from_id(int(unit.get("active_vehicle_instance_id",0))) as Node3D
        if not is_instance_valid(return_vehicle) or bool(return_vehicle.get("route_completed")):
            var returned_position: Vector3 = return_vehicle.global_position if is_instance_valid(return_vehicle) else unit.get("base_position", Vector3.ZERO)
            var registered_base: Vector3 = unit.get("base_position", Vector3.ZERO)
            if is_instance_valid(return_vehicle):
                return_vehicle.queue_free()
            unit["status"] = "available"
            unit["active_vehicle_instance_id"] = 0
            _units[unit_id] = unit
            for incident_index in range(_incidents.size()):
                var returning_incident: Dictionary = _incidents[incident_index]
                if str(returning_incident.get("unit_id","")) == unit_id and str(returning_incident.get("status","")) == "returning":
                    returning_incident["returned_position"] = returned_position
                    returning_incident["returned_to_base"] = returned_position.distance_to(registered_base) <= 4.0
                    returning_incident["status"] = "resolved"
                    _incidents[incident_index] = returning_incident
                    incident_updated.emit(str(returning_incident.get("id","")),"resolved")

func get_save_state() -> Dictionary:
    var history: Array[Dictionary] = []
    for incident in _incidents:
        if str(incident.get("status","")) in ["resolved","cancelled"]:
            history.append({"id":incident.get("id",""),"type":incident.get("type",""),"description":incident.get("description",""),"location":_vector_dict(incident.get("location",Vector3.ZERO)),"status":incident.get("status","")})
    return {"next_incident_number":_next_incident_number,"history":history}

func restore_save_state(data: Dictionary) -> void:
    _incidents.clear()
    var history: Variant = data.get("history",[])
    if history is Array:
        for record in history:
            if record is Dictionary:
                var item: Dictionary = record.duplicate(true)
                var pos: Variant = item.get("location",{})
                if pos is Dictionary:
                    item["location"] = Vector3(float(pos.get("x",0)),float(pos.get("y",0)),float(pos.get("z",0)))
                item["vehicle_instance_id"] = 0
                item["route_distance_m"] = 0.0
                item["route_points"] = 0
                _incidents.append(item)
    _next_incident_number = maxi(_next_incident_number,int(data.get("next_incident_number",1)))

func _nearest_available_unit(service: String, location: Vector3, preferred_unit_id: String = "") -> String:
    if not preferred_unit_id.is_empty():
        var preferred: Dictionary = _units.get(preferred_unit_id, {})
        if str(preferred.get("service", "")) == service and str(preferred.get("status", "")) == "available":
            return preferred_unit_id
        return ""
    var selected := ""
    var nearest := INF
    for key in _units.keys():
        var unit: Dictionary = _units[str(key)]
        if str(unit.get("service","")) != service or str(unit.get("status","")) != "available":
            continue
        var base_position: Vector3 = unit.get("base_position", Vector3.ZERO)
        var distance := base_position.distance_to(location)
        if distance < nearest:
            nearest = distance
            selected = str(key)
    return selected

func _scene_action_for(service: String) -> String:
    match service:
        "police": return "secure_scene_and_record_report"
        "fire": return "suppress_fire_and_check_hotspots"
        "medical": return "stabilise_patient_and_prepare_transport"
        _: return "respond"

func _vector_dict(value: Variant) -> Dictionary:
    var point: Vector3 = value if value is Vector3 else Vector3.ZERO
    return {"x":point.x,"y":point.y,"z":point.z}
