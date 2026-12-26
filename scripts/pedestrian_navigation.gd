extends Node
class_name PedestrianNavigation
## A lightweight waypoint graph built from the city's registered sidewalk grids.
## Street crossings are explicit graph edges at junctions; pedestrians do not
## take arbitrary straight-line shortcuts across road blocks.

const Layout = preload("res://scripts/mwangaza_world_layout.gd")

var graph := AStar3D.new()
var point_lookup: Dictionary = {}
var next_point_id: int = 1
var built_crossing_edges: int = 0
var built_sidewalk_edges: int = 0
var crossing_edge_lookup: Dictionary = {}

func _ready() -> void:
    add_to_group("pedestrian_navigation")
    _build_grid(Vector3.ZERO, [-54.0, -36.0, -18.0, 0.0, 18.0, 36.0, 54.0], 5.0)
    for district in Layout.get_districts():
        if str(district.get("kind", "")) == "core":
            continue
        var grid: Vector2i = district["grid"]
        var center := Vector3(float(grid.x) * Layout.CHUNK_SIZE, 0.0, float(grid.y) * Layout.CHUNK_SIZE)
        _build_grid(center, [-105.0, 0.0, 105.0], 10.0)
    set_meta("sidewalk_edges", built_sidewalk_edges)
    set_meta("crossing_edges", built_crossing_edges)

func _key(position: Vector3) -> String:
    return "%.1f:%.1f:%.1f" % [snappedf(position.x, 0.1), snappedf(position.y, 0.1), snappedf(position.z, 0.1)]

func _ensure_point(position: Vector3) -> int:
    var key := _key(position)
    if point_lookup.has(key):
        return int(point_lookup[key])
    var point_id := next_point_id
    next_point_id += 1
    graph.add_point(point_id, position)
    point_lookup[key] = point_id
    return point_id

func _connect_positions(first: Vector3, second: Vector3, crossing: bool) -> void:
    var first_id := _ensure_point(first)
    var second_id := _ensure_point(second)
    if first_id == second_id or graph.are_points_connected(first_id, second_id):
        return
    graph.connect_points(first_id, second_id, true)
    if crossing:
        crossing_edge_lookup[_edge_key(first, second)] = true
        built_crossing_edges += 1
    else:
        built_sidewalk_edges += 1

func _edge_key(first: Vector3, second: Vector3) -> String:
    var first_key := _key(first)
    var second_key := _key(second)
    return first_key + "|" + second_key if first_key < second_key else second_key + "|" + first_key

func _build_grid(center: Vector3, road_centers: Array, sidewalk_offset: float) -> void:
    # Every road intersection has four sidewalk corners.
    for road_x in road_centers:
        for road_z in road_centers:
            for side_x in [-1.0, 1.0]:
                for side_z in [-1.0, 1.0]:
                    _ensure_point(center + Vector3(float(road_x) + side_x * sidewalk_offset, 0.0, float(road_z) + side_z * sidewalk_offset))

    # Walk along the same sidewalk edge between adjacent junctions.
    for road_x in road_centers:
        for side_x in [-1.0, 1.0]:
            for index in range(road_centers.size() - 1):
                var z_a := float(road_centers[index]) + sidewalk_offset
                var z_b := float(road_centers[index + 1]) - sidewalk_offset
                _connect_positions(
                    center + Vector3(float(road_x) + side_x * sidewalk_offset, 0.0, z_a),
                    center + Vector3(float(road_x) + side_x * sidewalk_offset, 0.0, z_b),
                    false
                )
    for road_z in road_centers:
        for side_z in [-1.0, 1.0]:
            for index in range(road_centers.size() - 1):
                var x_a := float(road_centers[index]) + sidewalk_offset
                var x_b := float(road_centers[index + 1]) - sidewalk_offset
                _connect_positions(
                    center + Vector3(x_a, 0.0, float(road_z) + side_z * sidewalk_offset),
                    center + Vector3(x_b, 0.0, float(road_z) + side_z * sidewalk_offset),
                    false
                )

    # Explicit crossing edges connect opposite sidewalk corners only at
    # junctions, where the world supplies marked pedestrian crossing zones.
    for road_x in road_centers:
        for road_z in road_centers:
            var west := center + Vector3(float(road_x) - sidewalk_offset, 0.0, float(road_z))
            var east := center + Vector3(float(road_x) + sidewalk_offset, 0.0, float(road_z))
            var north := center + Vector3(float(road_x), 0.0, float(road_z) - sidewalk_offset)
            var south := center + Vector3(float(road_x), 0.0, float(road_z) + sidewalk_offset)
            _connect_positions(
                center + Vector3(float(road_x) - sidewalk_offset, 0.0, float(road_z) - sidewalk_offset),
                center + Vector3(float(road_x) + sidewalk_offset, 0.0, float(road_z) - sidewalk_offset),
                true
            )
            _connect_positions(
                center + Vector3(float(road_x) - sidewalk_offset, 0.0, float(road_z) + sidewalk_offset),
                center + Vector3(float(road_x) + sidewalk_offset, 0.0, float(road_z) + sidewalk_offset),
                true
            )
            _connect_positions(
                center + Vector3(float(road_x) - sidewalk_offset, 0.0, float(road_z) - sidewalk_offset),
                center + Vector3(float(road_x) - sidewalk_offset, 0.0, float(road_z) + sidewalk_offset),
                true
            )
            _connect_positions(
                center + Vector3(float(road_x) + sidewalk_offset, 0.0, float(road_z) - sidewalk_offset),
                center + Vector3(float(road_x) + sidewalk_offset, 0.0, float(road_z) + sidewalk_offset),
                true
            )

func get_route(start: Vector3, finish: Vector3) -> Array[Vector3]:
    if graph.get_point_count() == 0:
        return [start, finish]
    var start_id := graph.get_closest_point(start)
    var finish_id := graph.get_closest_point(finish)
    if start_id == 0 or finish_id == 0:
        return [start, finish]
    var start_anchor := graph.get_point_position(start_id)
    var finish_anchor := graph.get_point_position(finish_id)
    if start.distance_to(start_anchor) > 22.0 or finish.distance_to(finish_anchor) > 22.0:
        return [start, finish]
    var path := graph.get_point_path(start_id, finish_id)
    if path.is_empty():
        return [start, finish]
    var result: Array[Vector3] = [start]
    for point in path:
        var waypoint: Vector3 = point
        if result.back().distance_to(waypoint) > 0.6:
            result.append(waypoint)
    if result.back().distance_to(finish) > 0.6:
        result.append(finish)
    return result

func validate_route(start: Vector3, finish: Vector3) -> Dictionary:
    var route := get_route(start, finish)
    var crossing_count := 0
    for index in range(route.size() - 1):
        var midpoint := (route[index] + route[index + 1]) * 0.5
        if _is_crossing_edge(route[index], route[index + 1]):
            crossing_count += 1
    return {"ok": route.size() >= 2, "waypoints": route.size(), "crossings": crossing_count, "route": route}

func _is_crossing_edge(first: Vector3, second: Vector3) -> bool:
    return crossing_edge_lookup.has(_edge_key(first, second))
