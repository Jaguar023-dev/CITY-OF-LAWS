extends Node3D
## Persistent low-count staff for police, defence, government, fire and medical facilities.
const CitizenScript = preload("res://scripts/ambient_citizen.gd")

func _ready() -> void:
    name = "InstitutionalOperations"
    add_to_group("institutional_operations")
    _spawn("Inspector Amina", "Police Officer", Vector3(-388,0,252), Color(0.08,0.13,0.23), "police")
    _spawn("Constable Peter", "Police Officer", Vector3(-392,0,258), Color(0.08,0.13,0.23), "police")
    _spawn("Traffic Officer Njeri", "Police Officer", Vector3(-320,0,188), Color(0.08,0.13,0.23), "police")
    _spawn("Sergeant Kamau", "Military Soldier", Vector3(265,0,585), Color(0.20,0.25,0.13), "military")
    _spawn("Corporal Wekesa", "Military Soldier", Vector3(375,0,695), Color(0.20,0.25,0.13), "military")
    _spawn("Civil Secretary Grace", "Government Officer", Vector3(-68,0,-388), Color(0.22,0.28,0.38), "government")
    _spawn("Parliament Clerk Daniel", "Government Clerk", Vector3(68,0,-388), Color(0.22,0.28,0.38), "government")
    _spawn("Court Registrar Esther", "Government Officer", Vector3(-135,0,-455), Color(0.22,0.28,0.38), "government")
    _spawn("Fire Officer Samuel", "Fire and Rescue Crew", Vector3(-252,0,388), Color(0.76,0.25,0.04), "fire")
    _spawn("Rescue Crew Lydia", "Fire and Rescue Crew", Vector3(-246,0,394), Color(0.76,0.25,0.04), "fire")
    _spawn("Paramedic Miriam", "Paramedic Medical", Vector3(-188,0,320), Color(0.72,0.76,0.79), "medical")
    _spawn("Emergency Doctor Joseph", "Medical Doctor", Vector3(-320,0,-68), Color(0.72,0.76,0.79), "medical")

func _spawn(full_name: String, role_name: String, station: Vector3, uniform_tint: Color, service_role: String) -> void:
    var staff := CharacterBody3D.new()
    staff.set_script(CitizenScript)
    staff.set("citizen_name", full_name)
    staff.set("occupation", role_name)
    staff.set("home_position", station + Vector3(0.0,0.0,7.0))
    staff.set("work_position", station)
    staff.set("leisure_position", station + Vector3(6.0,0.0,0.0))
    staff.set("clothing_color", uniform_tint)
    staff.set("walking_speed", 0.85)
    staff.set("enable_conversations", true)
    staff.position = station + Vector3(0.0,0.0,2.0)
    staff.set_meta("institutional_role", service_role)
    add_child(staff)
    staff.add_to_group("institutional_staff")
    var world := get_tree().get_first_node_in_group("city_world")
    if world != null:
        staff.call("set_city_hour", float(world.get("city_time_hours")))
