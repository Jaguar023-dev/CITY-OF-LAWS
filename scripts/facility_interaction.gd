extends Area3D
class_name FacilityInteraction
## Small, explicit interaction point for the primary service station in a facility.

@export var facility_name: String = "City Facility"
@export var interaction_role: String = "Reception"

func interact(_player: Node3D) -> void:
    var mission_state: Node = get_node_or_null("/root/MissionState")
    if mission_state == null:
        return
    var signal_value: Signal = mission_state.get("dialogue_requested")
    signal_value.emit(facility_name, _message_for_role())

func _message_for_role() -> String:
    match interaction_role:
        "Reception": return "Reception desk: visitor enquiries, appointments and directions are handled here."
        "Records": return "Records office: staff manage files, registers and official documents here."
        "Briefing": return "Briefing point: staff coordinate assignments and daily operations here."
        "Dispatch": return "Fire dispatch: crews receive emergency calls and coordinate response from this station."
        "Consultation": return "Consultation room: patients meet clinical staff here."
        "Classroom": return "Classroom: lessons and practical instruction take place here."
        "Ticketing": return "Ticket office: passengers can ask about routes and departures here."
        "Workshop": return "Workshop station: maintenance and repair work is organised here."
        "GuestServices": return "Guest services: visitors can ask about rooms and hotel facilities here."
        "Residential": return "Home notice point: this is the shared living area."
        _: return "Facility service point: this area is ready for staff and visitor interactions."
