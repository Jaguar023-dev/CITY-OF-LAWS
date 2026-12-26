extends Node
class_name TransitPassengerManager
## Offline passenger queues for registered bus stops. Human citizens physically
## board the bus body, travel as children of that vehicle, and disembark at its
## next serviced stop.

const TransportNetwork = preload("res://scripts/transport_network.gd")
const CitizenScript = preload("res://scripts/ambient_citizen.gd")

var stop_records: Dictionary = {}
var passenger_serial: int = 0
var boarding_count: int = 0
var disembarking_count: int = 0

func _ready() -> void:
    add_to_group("transit_passenger_managers")
    for stop in TransportNetwork.get_bus_stops():
        stop_records[str(stop["id"])] = stop
    call_deferred("_spawn_waiting_passengers")

func _spawn_waiting_passengers() -> void:
    for stop_id in stop_records:
        var stop: Dictionary = stop_records[stop_id]
        var stop_position: Vector3 = stop["position"]
        for seat in range(2):
            passenger_serial += 1
            var citizen := CharacterBody3D.new()
            citizen.set_script(CitizenScript)
            citizen.set("citizen_name", "Commuter %03d" % passenger_serial)
            citizen.set("occupation", "Public Transport Passenger")
            citizen.set("home_position", stop_position)
            citizen.set("work_position", stop_position + Vector3(16.0, 0.0, 0.0))
            citizen.set("leisure_position", stop_position + Vector3(0.0, 0.0, 14.0))
            citizen.set("enable_conversations", false)
            citizen.set("use_low_detail_model", true)
            citizen.position = stop_position + Vector3(-1.1 + float(seat) * 2.2, 0.0, 2.2)
            citizen.set_meta("waiting_for_transit", true)
            citizen.set_meta("transit_stop_id", stop_id)
            get_parent().add_child(citizen)
            citizen.routine_state = "waiting_for_transit"
            citizen.destination = stop_position
            citizen.velocity = Vector3.ZERO
    set_meta("waiting_passengers", passenger_serial)

func handle_bus_stop(bus: Node3D) -> void:
    if bus == null or not is_instance_valid(bus):
        return
    var stop_id := str(bus.get("bus_stop_id"))
    if not stop_records.has(stop_id):
        return
    var stop: Dictionary = stop_records[stop_id]
    var stop_position: Vector3 = stop["position"]
    _disembark_passengers(bus, stop_position)
    _board_waiting_passengers(bus, stop_id, stop_position)
    set_meta("boardings", boarding_count)
    set_meta("disembarkings", disembarking_count)

func _disembark_passengers(bus: Node3D, stop_position: Vector3) -> void:
    var manifest: Array[AmbientCitizen] = []
    for child in bus.get_children():
        if child is AmbientCitizen and bool((child as AmbientCitizen).get_meta("inside_transit", false)):
            manifest.append(child as AmbientCitizen)
    for index in range(manifest.size()):
        var citizen := manifest[index]
        citizen.reparent(get_parent(), true)
        citizen.global_position = stop_position + Vector3(-1.2 + float(index % 3) * 1.2, 0.0, 3.2)
        citizen.set_meta("inside_transit", false)
        citizen.set_meta("waiting_for_transit", false)
        citizen.set_meta("last_transit_stop", str(bus.get("bus_stop_id")))
        var world := get_tree().get_first_node_in_group("city_world")
        var hour := float(world.get("city_time_hours")) if world != null else 8.0
        citizen.set_city_hour(hour)
        citizen.set_crowd_lod(0.0)
        disembarking_count += 1

func _board_waiting_passengers(bus: Node3D, stop_id: String, stop_position: Vector3) -> void:
    var seat_positions := [
        Vector3(-0.52, 0.92, 0.18),
        Vector3(0.52, 0.92, 0.18),
        Vector3(-0.52, 0.92, -0.72),
        Vector3(0.52, 0.92, -0.72)
    ]
    var manifest_count := 0
    for child in bus.get_children():
        if child is AmbientCitizen and bool((child as AmbientCitizen).get_meta("inside_transit", false)):
            manifest_count += 1
    for actor in get_tree().get_nodes_in_group("ambient_citizens"):
        if manifest_count >= seat_positions.size():
            break
        if not actor is AmbientCitizen:
            continue
        var citizen := actor as AmbientCitizen
        if not bool(citizen.get_meta("waiting_for_transit", false)):
            continue
        if str(citizen.get_meta("transit_stop_id", "")) != stop_id:
            continue
        if citizen.global_position.distance_to(stop_position) > 5.5:
            continue
        citizen.reparent(bus, true)
        citizen.position = seat_positions[manifest_count]
        citizen.rotation = Vector3(0.0, PI, 0.0)
        citizen.set_meta("waiting_for_transit", false)
        citizen.set_meta("inside_transit", true)
        citizen.velocity = Vector3.ZERO
        citizen.set_physics_process(false)
        citizen.collision_layer = 0
        citizen.collision_mask = 0
        var interaction_area := citizen.get_node_or_null("CivilianInteraction") as Area3D
        if interaction_area != null:
            interaction_area.collision_layer = 0
        if citizen.animation_player != null:
            citizen.animation_player.active = false
        manifest_count += 1
        boarding_count += 1
