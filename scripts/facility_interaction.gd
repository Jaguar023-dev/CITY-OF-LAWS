extends Area3D
class_name FacilityInteraction
## Functional offline service point for a named city facility.

@export var facility_name: String = "City Facility"
@export var interaction_role: String = "Reception"
var interaction_count: int = 0
var last_interaction_message: String = ""

func interact(_player: Node3D) -> void:
    var mission_state: Node = get_node_or_null("/root/MissionState")
    if mission_state == null:
        return
    last_interaction_message = _message_for_role()
    if interaction_role == "Workshop" and _player != null:
        var nearest_vehicle: Node3D = null
        var nearest_distance := 24.0
        for candidate in get_tree().get_nodes_in_group("drivable_vehicles"):
            if not (candidate is Node3D) or not candidate.has_method("repair"):
                continue
            var distance := _player.global_position.distance_to((candidate as Node3D).global_position)
            if distance <= nearest_distance:
                nearest_distance = distance
                nearest_vehicle = candidate as Node3D
        if nearest_vehicle != null:
            nearest_vehicle.call("repair", 100.0)
            last_interaction_message = "Mechanic service completed: %s has been inspected, repaired and returned to working condition." % nearest_vehicle.name
        else:
            last_interaction_message = "Workshop service: park a drivable vehicle within 24 metres of this service point for inspection and repairs."
    interaction_count += 1
    mission_state.call("record_interaction", "facility:" + facility_name + ":" + interaction_role)
    var signal_value: Signal = mission_state.get("dialogue_requested")
    signal_value.emit(facility_name, last_interaction_message)

func _message_for_role() -> String:
    match interaction_role:
        "Reception": return "Reception desk: visitor enquiries, appointments and directions are handled here."
        "Records": return "Records office: staff manage files, registers and official documents here."
        "Processing": return "Police processing desk: visitors are received and case paperwork is handled here."
        "Briefing": return "Briefing point: staff coordinate assignments and daily operations here."
        "Dispatch": return "Emergency dispatch: police, fire and medical response units are coordinated from this station."
        "Consultation": return "Consultation room: patients meet clinical staff here."
        "Classroom": return "Classroom: lessons and practical instruction take place here."
        "Ticketing": return "Ticket office: passengers can ask about routes and departures here."
        "Workshop": return "Workshop station: maintenance and repair work is organised here."
        "GuestServices": return "Guest services: visitors can ask about rooms and hotel facilities here."
        "Residential": return "Home notice point: this is the shared living area."
        "Banking": return "Banking service desk: customers can ask about accounts, deposits and counter services here."
        "SportsServices": return "Sports arena reception: visitors can ask about court bookings, events, changing rooms and facility access here."
        "CheckIn": return "Airport check-in: passengers can confirm reservations, receive boarding passes and drop checked baggage here."
        "SecurityScreening": return "Airport security screening: passengers and cabin baggage are screened before entering the departure area."
        "Immigration": return "Immigration control: officers verify travel documents and entry or exit authorisation here."
        "BoardingGate": return "Boarding gate: passengers present boarding passes and follow the crew instructions before boarding."
        "BaggageClaim": return "Baggage reclaim: arriving passengers collect checked luggage from the arrivals carousel."
        "Customs": return "Customs control: arriving passengers declare goods and complete required customs checks here."
        _: return "Facility service point: this area is ready for staff and visitor interactions."
