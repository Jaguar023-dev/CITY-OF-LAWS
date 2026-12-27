extends Node

signal phone_updated

const PHOTO_DIRECTORY := "user://phone_gallery"
const BILLS := {"water":{"name":"Mwangaza Water Services","amount":180}}
const CONTACTS := {
    "police":{"name":"Mwangaza Police Dispatch","type":"authority"},
    "fire":{"name":"Mwangaza Fire and Rescue","type":"authority"},
    "medical":{"name":"Mwangaza Ambulance Dispatch","type":"authority"},
    "taxi":{"name":"Mwangaza Taxi Dispatch","type":"transport"},
    "government":{"name":"Republic Government Secretariat","type":"government"},
    "hospital":{"name":"Mwangaza General Hospital","type":"facility"}
}
var messages: Array[Dictionary] = []
var call_history: Array[Dictionary] = []
var paid_bills: Array[String] = []
var taxi_requests: Array[Dictionary] = []
var incident_reports: Array[Dictionary] = []
var photo_paths: Array[String] = []
var _next_taxi_id := 1

func _ready() -> void:
    add_to_group("phone_system")
    _add_message("system","Welcome to Mwangaza Mobile. Emergency calls, service payments and mission notices are available offline.")

func get_contacts() -> Dictionary:
    return CONTACTS.duplicate(true)

func get_messages() -> Array[Dictionary]:
    return messages.duplicate(true)

func get_call_history() -> Array[Dictionary]:
    return call_history.duplicate(true)

func get_gallery() -> Array[Dictionary]:
    var gallery: Array[Dictionary] = []
    for path in photo_paths:
        if FileAccess.file_exists(path):
            gallery.append({"path":path,"file_name":path.get_file(),"available":true})
    return gallery

func delete_gallery_photo(path: String) -> bool:
    if not photo_paths.has(path) or not FileAccess.file_exists(path):
        return false
    var error := DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
    if error != OK:
        return false
    photo_paths.erase(path)
    phone_updated.emit()
    return true

func send_message(contact_id: String, body: String) -> Dictionary:
    if not CONTACTS.has(contact_id) or body.strip_edges().is_empty() or body.length() > 240:
        return {"ok":false,"message":"Choose a saved contact and enter a message of 1–240 characters."}
    var contact: Dictionary = CONTACTS[contact_id]
    _add_message("outgoing:%s" % contact_id, body.strip_edges())
    var reply := "Message delivered to %s." % str(contact.get("name", contact_id))
    if contact_id == "government":
        reply = "Secretariat received your message. Visit public reception for official services."
    elif contact_id == "hospital":
        reply = "Hospital reception received your message. For urgent medical help, call emergency dispatch."
    _add_message("incoming:%s" % contact_id, reply)
    return {"ok":true,"message":reply}

func call_contact(contact_id: String) -> Dictionary:
    if not CONTACTS.has(contact_id):
        return {"ok":false,"message":"That contact is not in your phonebook."}
    var contact: Dictionary = CONTACTS[contact_id]
    var record := {"contact_id":contact_id,"name":str(contact.name),"time":Time.get_unix_time_from_system()}
    call_history.append(record)
    if call_history.size() > 80:
        call_history.pop_front()
    phone_updated.emit()
    if contact_id == "taxi":
        var player := get_tree().get_first_node_in_group("player") as Node3D
        if player == null:
            return {"ok":false,"message":"Taxi dispatch cannot locate the player."}
        return request_taxi(player.global_position)
    if contact_id in ["police", "fire", "medical"]:
        var player := get_tree().get_first_node_in_group("player") as Node3D
        if player == null:
            return {"ok":false,"message":"Emergency dispatch cannot locate the player."}
        var incident_kind := "security" if contact_id == "police" else ("fire" if contact_id == "fire" else "medical")
        return report_incident(incident_kind, player.global_position, "Emergency call placed from Mwangaza Mobile.")
    _add_message("call", "Connected to %s. Use Messages for written enquiries." % str(contact.name))
    return {"ok":true,"message":"Calling %s…" % str(contact.name)}

func report_incident(kind: String, location: Vector3, description: String) -> Dictionary:
    var service := get_tree().get_first_node_in_group("emergency_services")
    if service == null or not service.has_method("create_incident"):
        return {"ok":false,"message":"Emergency dispatch is unavailable."}
    var result: Dictionary = service.call("create_incident",kind,location,description)
    if not bool(result.get("ok",false)):
        return {"ok":false,"message":str(result.get("error","The report could not be sent."))}
    var report := {"incident_id":str(result.get("incident_id","")),"type":kind,"description":description,"location":{"x":location.x,"y":location.y,"z":location.z},"status":"dispatched","time":Time.get_unix_time_from_system()}
    incident_reports.append(report)
    _add_message("dispatch","Your %s report was received. Incident %s." % [kind,str(report.incident_id)])
    return {"ok":true,"message":"Report sent. %s unit dispatched. Incident %s." % [kind.capitalize(),str(report.incident_id)]}

func request_taxi(player_position: Vector3) -> Dictionary:
    var map_data: Dictionary = preload("res://scripts/map_data.gd").build()
    var roads: Array = map_data.get("roads",[])
    var start := Vector3(-52.0,0.0,-52.0)
    var route: Dictionary = preload("res://scripts/map_data.gd").find_route(start,player_position,roads)
    if not bool(route.get("ok",false)):
        return {"ok":false,"message":"No drivable taxi route is available to your location."}
    var points: Array[Vector3] = []
    for point in route.get("path",[]):
        if point is Vector3:
            points.append(point)
    if points.size() < 2:
        return {"ok":false,"message":"Taxi dispatch could not create a safe road route."}
    var vehicle := CharacterBody3D.new()
    vehicle.set_script(load("res://scripts/traffic_vehicle.gd"))
    vehicle.name = "PhoneTaxi_%04d" % _next_taxi_id
    vehicle.set("vehicle_kind","Taxi")
    vehicle.set("cruise_speed",9.0)
    vehicle.set("route_points",points)
    vehicle.set("route_index",1)
    vehicle.set("route_is_loop",false)
    vehicle.set("route_completed",false)
    vehicle.position = points[0] + Vector3(0,0.14,0)
    vehicle.add_to_group("phone_dispatched_taxis")
    var scene := get_tree().current_scene
    if scene == null:
        return {"ok":false,"message":"Taxi dispatch is unavailable outside the city scene."}
    scene.add_child(vehicle)
    var taxi_id := "TAXI-%04d" % _next_taxi_id
    _next_taxi_id += 1
    taxi_requests.append({"id":taxi_id,"status":"dispatched","position":{"x":player_position.x,"y":player_position.y,"z":player_position.z},"route_distance_m":float(route.get("distance_m",0.0))})
    _add_message("taxi","Taxi %s dispatched. Road distance %.0f m. Fare is confirmed before any ride charge." % [taxi_id,float(route.get("distance_m",0.0))])
    return {"ok":true,"message":"Taxi %s dispatched on a road route (%.0f m). No fare has been charged." % [taxi_id,float(route.get("distance_m",0.0))]}

func pay_bill(bill_id: String) -> Dictionary:
    if not BILLS.has(bill_id):
        return {"ok":false,"message":"That bill is not available."}
    if paid_bills.has(bill_id):
        return {"ok":false,"message":"This bill has already been paid."}
    var bill: Dictionary = BILLS[bill_id]
    var state := get_node_or_null("/root/MissionState")
    if state == null or not state.has_method("charge_player"):
        return {"ok":false,"message":"Payment service is unavailable."}
    if not bool(state.call("charge_player",int(bill.amount),"Bill payment: %s" % str(bill.name),"bill_payment")):
        return {"ok":false,"message":"Insufficient cash. No money was deducted."}
    paid_bills.append(bill_id)
    _add_message("billing","Receipt: %s paid, KSh %d." % [str(bill.name),int(bill.amount)])
    phone_updated.emit()
    return {"ok":true,"message":"%s paid. KSh %d." % [str(bill.name),int(bill.amount)]}

func refresh_mission_messages() -> Dictionary:
    var state := get_node_or_null("/root/MissionState")
    if state == null or not state.has_method("get_mission_catalog"):
        return {"ok":false,"message":"Mission service is unavailable."}
    var available := 0
    for mission in state.call("get_mission_catalog"):
        if str(mission.get("state","")) == "available":
            _add_message("mission_offer","%s: %s Reward KSh %d." % [str(mission.get("name","Assignment")),str(mission.get("description","")),int(mission.get("reward",0))])
            available += 1
    return {"ok":true,"message":"%d available assignment offers added to messages." % available}

func take_gameplay_photo() -> Dictionary:
    var viewport := get_viewport()
    if viewport == null:
        return {"ok":false,"message":"Camera viewport is unavailable."}
    var image := viewport.get_texture().get_image()
    if image == null or image.is_empty():
        return {"ok":false,"message":"The camera could not capture the current frame."}
    var directory_error := DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(PHOTO_DIRECTORY))
    if directory_error != OK and directory_error != ERR_ALREADY_EXISTS:
        return {"ok":false,"message":"Phone gallery storage is unavailable."}
    var file_name := "mwangaza_%d.png" % Time.get_unix_time_from_system()
    var path := PHOTO_DIRECTORY.path_join(file_name)
    var save_error := image.save_png(path)
    if save_error != OK:
        return {"ok":false,"message":"The photo could not be saved to the phone gallery."}
    photo_paths.append(path)
    _add_message("camera","Photo saved to phone gallery: %s" % file_name)
    phone_updated.emit()
    return {"ok":true,"message":"Photo captured and saved to the in-game phone gallery (%s)." % file_name}

func _add_message(kind: String, body: String) -> void:
    messages.append({"type":kind,"body":body,"time":Time.get_unix_time_from_system()})
    if messages.size() > 100:
        messages.pop_front()
    phone_updated.emit()

func get_save_state() -> Dictionary:
    return {"messages":messages.duplicate(true),"call_history":call_history.duplicate(true),"paid_bills":paid_bills.duplicate(),"taxi_requests":taxi_requests.duplicate(true),"incident_reports":incident_reports.duplicate(true),"photo_paths":photo_paths.duplicate(),"next_taxi_id":_next_taxi_id}

func restore_save_state(data: Dictionary) -> bool:
    messages.clear()
    call_history.clear()
    taxi_requests.clear()
    incident_reports.clear()
    paid_bills.clear()
    photo_paths.clear()
    for item in data.get("messages",[]):
        if item is Dictionary:
            messages.append(item.duplicate(true))
    for item in data.get("call_history",[]):
        if item is Dictionary:
            call_history.append(item.duplicate(true))
    for item in data.get("taxi_requests",[]):
        if item is Dictionary:
            taxi_requests.append(item.duplicate(true))
    for item in data.get("incident_reports",[]):
        if item is Dictionary:
            incident_reports.append(item.duplicate(true))
    for item in data.get("paid_bills",[]):
        paid_bills.append(str(item))
    for item in data.get("photo_paths",[]):
        var photo_path := str(item)
        if FileAccess.file_exists(photo_path):
            photo_paths.append(photo_path)
    _next_taxi_id = maxi(1,int(data.get("next_taxi_id",1)))
    phone_updated.emit()
    return true
