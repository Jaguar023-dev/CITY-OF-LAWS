extends Node3D
class_name AmbientTrafficPopulation
## Collision-free, ready-made vehicle traffic for distant districts.
## Nearby traffic continues to use the full CharacterBody3D simulation.

const Layout = preload("res://scripts/mwangaza_world_layout.gd")
const MeshBoundsUtils = preload("res://scripts/mesh_bounds_utils.gd")
const VEHICLE_ASSETS: Array[String] = [
    "res://assets/external/vehicles/sedan-01.glb",
    "res://assets/external/vehicles/taxi-01.glb",
    "res://assets/external/vehicles/hatchback-01.glb",
    "res://assets/external/vehicles/suv-01.glb",
    "res://assets/external/vehicles/pickup-truck-01.glb",
    "res://assets/external/vehicles/delivery-van-01.glb",
    "res://assets/external/vehicles/box-truck-01.glb",
    "res://assets/external/vehicles/city-bus-01.glb",
    "res://assets/external/vehicles/police-car-01.glb",
    "res://assets/external/vehicles/motor-scooter-lod1.glb",
    "res://assets/external/vehicles/road-motorcycle.glb"
]
const VEHICLES_PER_DISTRICT: int = 8
const EXTRA_CENTRAL_VEHICLES: int = 32
const CORE_STREET_OFFSETS: Array[float] = [-54.0, 54.0]
const OUTER_STREET_OFFSETS: Array[float] = [-105.0, 105.0]
const ACTIVE_SIMULATION_DISTANCE: float = 360.0
const MODEL_VISIBILITY_DISTANCE: float = 260.0

var rng := RandomNumberGenerator.new()
var vehicle_entries: Array[Dictionary] = []
var elapsed: float = 0.0
var player: Node3D

func _ready() -> void:
    rng.seed = 20261223
    player = get_tree().get_first_node_in_group("player") as Node3D
    _spawn_district_population()
    _spawn_extra_central_population()

func get_population_count() -> int:
    return vehicle_entries.size()

func _spawn_district_population() -> void:
    for district in Layout.get_districts():
        var grid: Vector2i = district["grid"]
        var center := Vector3(float(grid.x) * Layout.CHUNK_SIZE, 0.0, float(grid.y) * Layout.CHUNK_SIZE)
        # The core city has its own 18 m grid (roads at +/-54 m).
        # Streamed districts use the two registered local streets at +/-105 m.
        var offsets: Array[float] = CORE_STREET_OFFSETS if str(district.get("kind", "")) == "core" else OUTER_STREET_OFFSETS
        var route: Array[Vector3] = _make_street_loop(center, offsets)
        for slot in range(VEHICLES_PER_DISTRICT):
            _spawn_one(route, slot, VEHICLES_PER_DISTRICT, vehicle_entries.size(), str(district.get("id", "")))

func _spawn_extra_central_population() -> void:
    var center := Vector3.ZERO
    var route: Array[Vector3] = _make_street_loop(center, CORE_STREET_OFFSETS)
    for slot in range(EXTRA_CENTRAL_VEHICLES):
        _spawn_one(route, slot, EXTRA_CENTRAL_VEHICLES, vehicle_entries.size(), "central_business_district")

func _make_street_loop(center: Vector3, offsets: Array[float]) -> Array[Vector3]:
    return [
        center + Vector3(offsets[0], 0.0, offsets[0]),
        center + Vector3(offsets[1], 0.0, offsets[0]),
        center + Vector3(offsets[1], 0.0, offsets[1]),
        center + Vector3(offsets[0], 0.0, offsets[1])
    ]

func _spawn_one(route: Array[Vector3], slot: int, slots: int, seed_index: int, district_id: String) -> void:
    var asset_path: String = VEHICLE_ASSETS[seed_index % VEHICLE_ASSETS.size()]
    if not ResourceLoader.exists(asset_path):
        push_warning("Ambient traffic asset is unavailable: " + asset_path)
        return
    var packed := load(asset_path) as PackedScene
    if packed == null:
        push_warning("Ambient traffic asset did not import as a PackedScene: " + asset_path)
        return
    var model := packed.instantiate() as Node3D
    if model == null:
        push_warning("Ambient traffic asset root is not Node3D: " + asset_path)
        return
    var bounds: AABB = MeshBoundsUtils.get_local_bounds(model)
    if bounds.size.y <= 0.01 or maxf(bounds.size.x, bounds.size.z) <= 0.01:
        model.free()
        push_warning("Ambient traffic model has no measurable geometry: " + asset_path)
        return
    var fit_scale: float = 4.2 / maxf(bounds.size.x, bounds.size.z)
    model.scale = Vector3.ONE * fit_scale
    model.position.y = -bounds.position.y * fit_scale
    for geometry_node in model.find_children("*", "GeometryInstance3D", true, false):
        var geometry := geometry_node as GeometryInstance3D
        geometry.visibility_range_end = MODEL_VISIBILITY_DISTANCE
    var vehicle_root := Node3D.new()
    vehicle_root.name = "AmbientVehicle_%03d" % seed_index
    vehicle_root.add_to_group("ambient_traffic")
    vehicle_root.set_meta("route_points", route.duplicate())
    vehicle_root.set_meta("district_id", district_id)
    vehicle_root.add_child(model)
    add_child(vehicle_root)

    var segment: int = slot % route.size()
    var next_segment: int = (segment + 1) % route.size()
    var fraction: float = float(slot / route.size()) / maxf(1.0, float(ceil(float(slots) / float(route.size()))))
    fraction = clampf(fraction, 0.0, 0.95)
    var start: Vector3 = route[segment]
    var finish: Vector3 = route[next_segment]
    var direction := (finish - start).normalized()
    vehicle_root.position = start.lerp(finish, fraction)
    vehicle_root.position.y = 0.07
    vehicle_root.rotation.y = atan2(direction.x, direction.z)
    vehicle_entries.append({
        "root": vehicle_root,
        "route": route,
        "segment": segment,
        "progress": fraction,
        "speed": rng.randf_range(5.0, 9.0)
    })

func _process(delta: float) -> void:
    elapsed += delta
    for index in range(vehicle_entries.size()):
        var entry: Dictionary = vehicle_entries[index]
        var vehicle_root := entry["root"] as Node3D
        if player != null and is_instance_valid(player) and is_instance_valid(vehicle_root) and player.global_position.distance_to(vehicle_root.global_position) > ACTIVE_SIMULATION_DISTANCE:
            continue
        var route: Array = entry["route"]
        var segment: int = int(entry["segment"])
        var start: Vector3 = route[segment]
        var finish: Vector3 = route[(segment + 1) % route.size()]
        var distance: float = start.distance_to(finish)
        var progress: float = float(entry["progress"]) + (float(entry["speed"]) * delta / maxf(distance, 0.01))
        while progress >= 1.0:
            progress -= 1.0
            segment = (segment + 1) % route.size()
            start = route[segment]
            finish = route[(segment + 1) % route.size()]
            distance = start.distance_to(finish)
        if is_instance_valid(vehicle_root):
            vehicle_root.position = start.lerp(finish, progress)
            vehicle_root.position.y = 0.07
            var direction := (finish - start).normalized()
            vehicle_root.rotation.y = atan2(direction.x, direction.z)
        entry["segment"] = segment
        entry["progress"] = progress
        vehicle_entries[index] = entry
