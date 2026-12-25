extends Node
class_name AirportATCController
## Single-runway reservation and sequencing state for the Mwangaza tower.

signal runway_state_changed(state: Dictionary)

var active_runway: String = "09/27"
var runway_occupant: String = ""
var departure_queue: Array[String] = []
var arrival_queue: Array[String] = []
var tower_open: bool = true

func request_runway_clearance(callsign: String, operation: String = "departure") -> bool:
    if callsign.strip_edges().is_empty() or not tower_open:
        return false
    if runway_occupant == callsign:
        return true
    if not runway_occupant.is_empty():
        var queue: Array[String] = departure_queue if operation == "departure" else arrival_queue
        if not queue.has(callsign):
            queue.append(callsign)
        return false
    runway_occupant = callsign
    departure_queue.erase(callsign)
    arrival_queue.erase(callsign)
    _emit_state()
    return true

func release_runway(callsign: String) -> bool:
    if runway_occupant != callsign:
        return false
    runway_occupant = ""
    _emit_state()
    return true

func request_taxi_clearance(callsign: String) -> bool:
    if callsign.strip_edges().is_empty() or not tower_open:
        return false
    return runway_occupant.is_empty() or runway_occupant == callsign

func get_state() -> Dictionary:
    return {
        "tower_open": tower_open,
        "active_runway": active_runway,
        "runway_occupied": not runway_occupant.is_empty(),
        "runway_occupant": runway_occupant,
        "departure_queue": departure_queue.duplicate(),
        "arrival_queue": arrival_queue.duplicate()
    }

func _emit_state() -> void:
    runway_state_changed.emit(get_state())
