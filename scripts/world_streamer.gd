extends Node3D
class_name WorldDistrictStreamer
## Loads only the nearby district cells. The persistent core city and gameplay
## systems remain owned by CityWorld; streamed chunks contain static district art.

const Layout = preload("res://scripts/mwangaza_world_layout.gd")
const RegionChunk = preload("res://scripts/world_region_chunk.gd")

@export var player_path: NodePath = NodePath("../Player")
@export_range(0, 2, 1) var load_radius: int = Layout.STREAM_RADIUS
@export_range(0.1, 2.0, 0.1) var refresh_seconds: float = 0.5

var player: Node3D
var loaded_chunks: Dictionary = {}
var refresh_clock: float = 0.0
var last_grid: Vector2i = Vector2i(99999,99999)

func _ready() -> void:
    name = "WorldDistrictStreamer"
    add_to_group("world_district_streamer")
    player = get_node_or_null(player_path) as Node3D
    if player == null:
        push_error("WorldDistrictStreamer could not find the existing Player node.")
        set_process(false)
        return
    _refresh_chunks()

func _process(delta: float) -> void:
    refresh_clock += delta
    if refresh_clock < refresh_seconds:
        return
    refresh_clock = 0.0
    # Emergency and institutional patrol vehicles move independently of the
    # player. Re-evaluate their streamed district anchors on every refresh.
    _refresh_chunks()

func refresh_for_active_vehicles() -> void:
    # Dispatch calls this synchronously so the departure district is loaded
    # before the newly spawned response vehicle begins its first physics step.
    _refresh_chunks()

func _grid_for_position(position_value: Vector3) -> Vector2i:
    return Vector2i(
        floori((position_value.x + Layout.CHUNK_SIZE * 0.5) / Layout.CHUNK_SIZE),
        floori((position_value.z + Layout.CHUNK_SIZE * 0.5) / Layout.CHUNK_SIZE)
    )

func _refresh_chunks() -> void:
    if not is_instance_valid(player):
        return
    var current_grid := _grid_for_position(player.global_position)
    last_grid = current_grid
    var desired: Dictionary = {}
    var anchor_grids: Array[Vector2i] = [current_grid]
    # Keep the road and ground collision beneath independently moving service
    # vehicles. Without these anchors a response unit can drive into an
    # unloaded district and fall through the world while the player is elsewhere.
    # Only dispatched emergency units receive an additional streaming anchor.
    # Ambient police/military patrols remain on their existing streamed roads and
    # must not multiply the normal 3-by-3 chunk budget.
    for actor in get_tree().get_nodes_in_group("emergency_vehicles"):
        if not is_instance_valid(actor) or not actor is Node3D:
            continue
        # Keep the scene/hospital/station collision district loaded even after
        # a route leg completes. EmergencyServices may immediately begin the
        # next leg (or perform scene work) before this vehicle is freed.
        anchor_grids.append(_grid_for_position((actor as Node3D).global_position))
    for district in Layout.get_districts():
        var grid: Vector2i = district["grid"]
        # The established Mwangaza core, NPCs, missions and military annex stay persistent.
        if grid == Vector2i.ZERO:
            continue
        for anchor_grid in anchor_grids:
            if abs(grid.x - anchor_grid.x) <= load_radius and abs(grid.y - anchor_grid.y) <= load_radius:
                desired[grid] = district
                break

    for grid in desired.keys():
        if loaded_chunks.has(grid):
            continue
        var district: Dictionary = desired[grid]
        var chunk = RegionChunk.new()
        chunk.position = Vector3(float(grid.x) * Layout.CHUNK_SIZE,0.0,float(grid.y) * Layout.CHUNK_SIZE)
        chunk.configure(district)
        add_child(chunk)
        loaded_chunks[grid] = chunk

    for grid in loaded_chunks.keys():
        if not desired.has(grid):
            var old_chunk: Node3D = loaded_chunks[grid]
            if is_instance_valid(old_chunk):
                old_chunk.queue_free()
            loaded_chunks.erase(grid)

func get_loaded_district_ids() -> Array[String]:
    var ids: Array[String] = []
    for chunk in loaded_chunks.values():
        if is_instance_valid(chunk):
            ids.append(str(chunk.district_data.get("id", "")))
    return ids

func get_loaded_chunk_count() -> int:
    return loaded_chunks.size()
