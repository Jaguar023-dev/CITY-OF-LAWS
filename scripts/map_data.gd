extends RefCounted
class_name MwangazaMapData
## Lightweight map registry composed from the same layout and transport registries
## used to build the streamed city. Coordinates are world metres (X east, Z south).

const Layout = preload("res://scripts/mwangaza_world_layout.gd")
const Transport = preload("res://scripts/transport_network.gd")
const MeshBoundsUtils = preload("res://scripts/mesh_bounds_utils.gd")

static func build() -> Dictionary:
    var districts: Array[Dictionary] = Layout.get_districts()
    var transport: Dictionary = Transport.get_map_data()
    var landmarks: Array[Dictionary] = []
    for item in Layout.get_landmarks():
        var core_marker := _marker(item.get("id", ""), item.get("name", ""), str(item.get("category", "landmark")), item.get("position", Vector3.ZERO), str(item.get("district_id", "city_core")), bool(item.get("accessible",false)), "")
        if item.has("building_id"):
            var core_position: Vector3 = item.get("position", Vector3.ZERO)
            var core_size: Vector3 = item.get("building_size", Vector3.ZERO)
            var core_id := str(item.get("building_id", ""))
            core_marker["building_id"] = core_id
            core_marker["district_id"] = "city_core"
            core_marker["accessibility_status"] = "Enterable" if bool(item.get("accessible", false)) else "Exterior only"
            core_marker["interior_scene_ref"] = str(item.get("interior_scene_ref", "runtime://core/" + core_id))
            core_marker["interaction_points"] = item.get("interaction_points", _interaction_roles_for_category(str(item.get("category", "office"))))
            if item.has("entrance_position"):
                core_marker["entrance_position"] = item.get("entrance_position")
                core_marker["interior_entry_position"] = item.get("interior_entry_position", Vector3.ZERO)
                core_marker["exterior_exit_position"] = item.get("exterior_exit_position", Vector3.ZERO)
            elif core_size.z > 0.0:
                core_marker["entrance_position"] = core_position + Vector3(0.0, 0.0, -core_size.z * 0.5)
                core_marker["interior_entry_position"] = core_position + Vector3(230.0, -23.04, 2.4)
                core_marker["exterior_exit_position"] = core_position + Vector3(0.0, 0.96, -core_size.z * 0.5 - 2.0)
        landmarks.append(core_marker)
    for district in districts:
        var grid: Vector2i = district["grid"]
        var origin := Vector3(float(grid.x) * Layout.CHUNK_SIZE, 0.0, float(grid.y) * Layout.CHUNK_SIZE)
        for building in district.get("buildings", []):
            var p: Vector3 = origin + building.get("position", Vector3.ZERO)
            var building_name := str(building.get("name", "Building"))
            var building_id := str(district["id"]) + "_" + building_name.to_snake_case()
            var asset_path := str(building.get("path", ""))
            var category := _category_for_building(building_name, str(district.get("kind", "")))
            var dimensions := _building_footprint(asset_path, float(building.get("height", 12.0)))
            var entrance := p + Vector3(0.0, 0.0, -dimensions.y * 0.5)
            var inside_position := entrance + Vector3(0.0, 0.98, 2.25)
            var outside_position := entrance + Vector3(0.0, 0.98, -1.8)
            var accessible := dimensions.x > 0.0 and ResourceLoader.exists("res://scripts/building_portal.gd")
            var marker := _marker(building_id, building_name, category, p, str(district["id"]), accessible, asset_path)
            marker["building_id"] = building_id
            marker["entrance_position"] = entrance
            marker["interior_entry_position"] = inside_position
            marker["exterior_exit_position"] = outside_position
            marker["interior_scene_ref"] = "runtime://district/%s/building/%s" % [str(district["id"]), building_name.to_snake_case()] if accessible else ""
            marker["accessibility_status"] = "Enterable" if accessible else "Exterior only"
            marker["interaction_points"] = _interaction_roles_for_category(category)
            landmarks.append(marker)
        for prop in district.get("props", []):
            var prop_name := str(prop.get("name", ""))
            if prop_name.to_lower().contains("runway") or prop_name.to_lower().contains("terminal") or prop_name.to_lower().contains("bus"):
                var pp: Vector3 = origin + prop.get("position", Vector3.ZERO)
                landmarks.append(_marker(str(district["id"]) + "_" + prop_name.to_snake_case(), prop_name, "airport" if prop_name.to_lower().contains("runway") else "transport", pp, str(district["id"]), false, str(prop.get("path", ""))))
    # Airport geometry is registered in the same coordinates as AirportAviationSystem.
    var aviation_markers := [
        ["mwangaza_airport_runway", "Mwangaza Airport Runway 09/27", "airport", Vector3(620.0,0.0,-440.0)],
        ["mwangaza_airport_threshold_09", "Runway Threshold 09", "airport", Vector3(440.0,0.0,-440.0)],
        ["mwangaza_airport_threshold_27", "Runway Threshold 27", "airport", Vector3(800.0,0.0,-440.0)],
        ["mwangaza_airport_taxiway", "Taxiway Bravo", "airport", Vector3(620.0,0.0,-395.0)],
        ["mwangaza_airport_terminal", "International Passenger Terminal", "airport", Vector3(572.0,0.0,-252.0)],
        ["mwangaza_airport_control_tower", "Airport Air Traffic Control Tower", "airport", Vector3(708.0,0.0,-252.0)],
        ["mwangaza_airport_hangar", "Aircraft Maintenance Hangar", "industrial", Vector3(708.0,0.0,-388.0)],
        ["mwangaza_airport_cargo", "Airport Cargo Apron", "industrial", Vector3(755.0,0.0,-365.0)],
        ["mwangaza_airport_helipad", "Airport Helicopter Pad", "airport", Vector3(748.0,0.0,-290.0)],
        ["mwangaza_government_helipad", "Government Aviation Helipad", "airport", Vector3(500.0,0.0,-260.0)],
        ["mwangaza_airport_fuel", "Aircraft Fuel Service Area", "transport", Vector3(725.0,0.0,-365.0)]
    ]
    for marker_data in aviation_markers:
        landmarks.append(_marker(str(marker_data[0]), str(marker_data[1]), str(marker_data[2]), marker_data[3], "airport_aviation", false, ""))

    var aviation_roads: Array = transport.get("roads", []).duplicate(true)
    aviation_roads.append({"id":"airport_runway_09_27","name":"Airport Runway 09/27","class":"airport_runway","from":Vector3(440.0,0.0,-440.0),"to":Vector3(800.0,0.0,-440.0),"path":[Vector3(430.0,0.0,-440.0),Vector3(850.0,0.0,-440.0)],"width":42.0})
    aviation_roads.append({"id":"airport_taxiway_bravo","name":"Taxiway Bravo","class":"airport_taxiway","from":Vector3(620.0,0.0,-440.0),"to":Vector3(620.0,0.0,-354.0),"path":[Vector3(620.0,0.0,-440.0),Vector3(620.0,0.0,-354.0)],"width":18.0})
    aviation_roads.append({"id":"airport_apron","name":"Passenger Apron","class":"airport_apron","from":Vector3(551.0,0.0,-350.0),"to":Vector3(729.0,0.0,-350.0),"path":[Vector3(551.0,0.0,-350.0),Vector3(729.0,0.0,-350.0)],"width":64.0})
    for facility in transport.get("transport_facilities", []):
        landmarks.append(_marker(str(facility.get("id", "")), str(facility.get("name", "")), str(facility.get("type", "transport")), facility.get("position", Vector3.ZERO), str(facility.get("district_id", "")), false, ""))
    for stop in transport.get("bus_stops", []):
        landmarks.append(_marker(str(stop.get("id", "")), str(stop.get("name", "Bus Stop")), "bus_stop", stop.get("position", Vector3.ZERO), str(stop.get("district_id", "")), false, ""))
    for station in transport.get("rail_stations", []):
        landmarks.append(_marker(str(station.get("id", "")), str(station.get("name", "Rail Station")), "rail_station", station.get("position", Vector3.ZERO), str(station.get("district_id", "")), false, ""))
    for parking in transport.get("parking_facilities", []):
        landmarks.append(_marker(str(parking.get("id", "")), str(parking.get("name", "Parking")), "parking", parking.get("position", Vector3.ZERO), str(parking.get("district_id", "")), false, ""))
    var natural_features: Array[Dictionary] = []
    for district in districts:
        var grid: Vector2i = district["grid"]
        var origin := Vector3(float(grid.x) * Layout.CHUNK_SIZE,0.0,float(grid.y) * Layout.CHUNK_SIZE)
        var kind := str(district.get("kind", ""))
        if kind == "park":
            natural_features.append({"id":"mwangaza_river_greenbelt","name":"Mwangaza River Greenbelt","type":"river","center":origin+Vector3(0.0,0.0,70.0),"size":Vector2(90.0,13.0)})
        elif kind in ["rural","outskirts","industrial","logistics"]:
            natural_features.append({"id":str(district["id"])+"_drainage_corridor","name":str(district["name"])+" Drainage Corridor","type":"drainage","center":origin+Vector3(0.0,0.0,-120.0),"size":Vector2(90.0,5.0)})
    for roundabout in transport.get("roundabouts", []):
        landmarks.append(_marker(str(roundabout.get("id", "")), str(roundabout.get("name", "Roundabout")), "roundabout", roundabout.get("position", Vector3.ZERO), "industrial_manufacturing", false, ""))
    return {
        "world_bounds": Layout.get_world_bounds(),
        "chunk_size": Layout.CHUNK_SIZE,
        "districts": districts,
        "roads": aviation_roads,
        "junctions": transport.get("junctions", []),
        "district_connections": transport.get("district_connections", []),
        "bridges": transport.get("bridges", []),
        "flyovers": transport.get("flyovers", []),
        "ramps": transport.get("ramps", []),
        "roundabouts": transport.get("roundabouts", []),
        "rail_corridors": transport.get("rail_corridors", []),
        "rail_tracks": transport.get("rail_tracks", []),
        "landmarks": landmarks,
        "natural_features": natural_features,
        "source": "MwangazaWorldLayout + MwangazaTransportNetwork"
    }

static func _marker(id: String, title: String, category: String, position: Vector3, district_id: String, accessible: bool, asset_path: String) -> Dictionary:
    return {"id":id,"name":title,"category":category,"position":position,"district_id":district_id,"accessible":accessible,"asset_path":asset_path}

static func _category_for_building(label: String, district_kind: String) -> String:
    var value := label.to_lower()
    if value.contains("fire") or value.contains("rescue") or value.contains("ambulance") or value.contains("medical response"): return "emergency"
    if value.contains("police") or district_kind == "emergency": return "police"
    if value.contains("military") or value.contains("defence") or value.contains("barrack") or district_kind == "military": return "military"
    if value.contains("hospital") or value.contains("clinic") or value.contains("medical") or district_kind == "health": return "hospital"
    if value.contains("school") or value.contains("college") or value.contains("university") or district_kind == "education": return "school"
    if value.contains("hotel") or value.contains("lodge") or value.contains("guest") or value.contains("restaurant") or district_kind == "hospitality": return "hospitality"
    if value.contains("barn") or value.contains("farm") or value.contains("factory") or value.contains("warehouse") or value.contains("workshop") or value.contains("motor") or value.contains("hangar") or district_kind in ["industrial","logistics"]: return "industrial"
    if value.contains("market") or value.contains("shop") or value.contains("store") or value.contains("grocery") or value.contains("supermarket") or value.contains("arcade"): return "retail"
    if value.contains("house") or value.contains("home") or value.contains("apartment") or district_kind in ["high_residential","middle_residential","informal","rural","outskirts"]: return "residential"
    if value.contains("terminal") or value.contains("airport") or district_kind in ["transport","airport"]: return "transport"
    if value.contains("arena") or value.contains("gymnasium") or value.contains("sports") or district_kind == "sports": return "recreation"
    if district_kind == "market": return "retail"
    if value.contains("bank") or district_kind == "finance": return "finance"
    if value.contains("government") or value.contains("presidential") or value.contains("ministry") or value.contains("administration") or district_kind == "government": return "government"
    return "office"

static func _building_footprint(asset_path: String, target_height: float) -> Vector2:
    if asset_path == "" or not ResourceLoader.exists(asset_path):
        return Vector2.ZERO
    var packed := load(asset_path) as PackedScene
    if packed == null:
        return Vector2.ZERO
    var probe := packed.instantiate() as Node3D
    if probe == null:
        return Vector2.ZERO
    var bounds: AABB = MeshBoundsUtils.get_local_bounds(probe)
    probe.free()
    if bounds.size.y <= 0.01:
        return Vector2.ZERO
    var scale_factor := minf(target_height / bounds.size.y, 58.0 / maxf(maxf(bounds.size.x, bounds.size.z), 0.01))
    return Vector2(bounds.size.x * scale_factor * 0.88, maxf(4.0, bounds.size.z * scale_factor * 0.88))

static func _interaction_roles_for_category(category: String) -> Array[String]:
    match category:
        "government": return ["Records"]
        "police", "military": return ["Briefing"]
        "emergency": return ["Dispatch"]
        "hospital": return ["Consultation"]
        "school": return ["Classroom"]
        "hospitality": return ["GuestServices"]
        "residential": return ["Residential"]
        "industrial": return ["Workshop"]
        "transport": return ["Ticketing"]
        "retail": return ["ShopCounter"]
        _: return ["Reception"]

static func _category_for_district(kind: String) -> String:
    match kind:
        "government": return "government"
        "military": return "military"
        "health": return "hospital"
        "emergency": return "police"
        "education": return "school"
        "finance", "market", "hospitality": return "commercial"
        "industrial", "logistics": return "industrial"
        "transport": return "transport"
        "airport": return "airport"
        "park", "sports": return "recreation"
        "high_residential", "middle_residential", "informal": return "residential"
        "rural": return "rural"
        _: return "landmark"

static func find_route(start: Vector3, destination: Vector3, road_segments: Array = []) -> Dictionary:
    var roads: Array = road_segments if not road_segments.is_empty() else Transport.get_road_segments()
    var graph: Dictionary = {}
    var edge_count := 0
    var geometries: Array[Dictionary] = []
    for road in roads:
        if str(road.get("class","")) == "pedestrian_bridge":
            continue # The footbridge is displayed, but vehicle navigation must use the road bridge.
        var points: Array = road.get("path", [road.get("from", Vector3.ZERO), road.get("to", Vector3.ZERO)])
        if points.size() < 2:
            continue
        var split_points: Array = []
        for point_index in range(points.size() - 1):
            split_points.append([points[point_index], points[point_index + 1]])
        geometries.append({"road":road,"points":points,"splits":split_points})
    for a in range(geometries.size()):
        for b in range(a + 1, geometries.size()):
            var ga: Dictionary = geometries[a]
            var gb: Dictionary = geometries[b]
            for ai in range(ga["points"].size() - 1):
                for bi in range(gb["points"].size() - 1):
                    var pa: Vector3 = ga["points"][ai]
                    var qa: Vector3 = ga["points"][ai + 1]
                    var pb: Vector3 = gb["points"][bi]
                    var qb: Vector3 = gb["points"][bi + 1]
                    if absf(pa.y - pb.y) > 2.0:
                        continue
                    var intersection := _segment_intersection(pa, qa, pb, qb)
                    if not intersection.is_empty():
                        ga["splits"][ai].append(intersection["point"])
                        gb["splits"][bi].append(intersection["point"])
    for geometry in geometries:
        var road: Dictionary = geometry["road"]
        var one_way := str(road.get("class", "")) in ["highway"] or bool(road.get("one_way", false))
        for segment_splits in geometry["splits"]:
            var ordered: Array[Vector3] = []
            for point in segment_splits:
                ordered.append(point)
            var origin: Vector3 = ordered[0]
            var direction := Vector2(ordered[1].x - origin.x, ordered[1].z - origin.z)
            ordered.sort_custom(func(p1: Vector3, p2: Vector3) -> bool:
                return Vector2(p1.x - origin.x, p1.z - origin.z).dot(direction) < Vector2(p2.x - origin.x, p2.z - origin.z).dot(direction)
            )
            for index in range(ordered.size() - 1):
                var from_point: Vector3 = ordered[index]
                var to_point: Vector3 = ordered[index + 1]
                if from_point.distance_to(to_point) < 0.1:
                    continue
                var from_key := _node_key(from_point)
                var to_key := _node_key(to_point)
                if not graph.has(from_key): graph[from_key] = []
                if not graph.has(to_key): graph[to_key] = []
                var weight := from_point.distance_to(to_point)
                graph[from_key].append({"to":to_key,"point":to_point,"weight":weight,"road":str(road.get("id", ""))})
                if not one_way:
                    graph[to_key].append({"to":from_key,"point":from_point,"weight":weight,"road":str(road.get("id", ""))})
                edge_count += 1
    if graph.is_empty():
        return {"ok":false,"error":"No routable road edges are registered."}
    var start_key := _nearest_node_key(start, graph)
    var goal_key := _nearest_node_key(destination, graph)
    if start_key == "" or goal_key == "":
        return {"ok":false,"error":"Could not attach the selected positions to the road graph."}
    var distances := {}
    var previous := {}
    var visited := {}
    for key in graph.keys(): distances[key] = INF
    distances[start_key] = 0.0
    while true:
        var current := ""
        var best := INF
        for key in distances.keys():
            if not visited.has(key) and float(distances[key]) < best:
                best = float(distances[key])
                current = str(key)
        if current == "" or current == goal_key:
            break
        visited[current] = true
        for edge in graph[current]:
            var next_key := str(edge["to"])
            var candidate := best + float(edge["weight"])
            if candidate < float(distances.get(next_key, INF)):
                distances[next_key] = candidate
                previous[next_key] = current
    if not previous.has(goal_key) and goal_key != start_key:
        return {"ok":false,"error":"No connected, directionally valid road route reaches that destination."}
    var keys: Array[String] = [goal_key]
    while keys[0] != start_key:
        var parent := str(previous.get(keys[0], ""))
        if parent == "":
            return {"ok":false,"error":"Route reconstruction failed because the road graph is incomplete."}
        keys.push_front(parent)
    var route: Array[Vector3] = [start]
    for key in keys:
        route.append(_key_to_point(key))
    route.append(destination)
    var simplified: Array[Vector3] = []
    for point in route:
        if simplified.is_empty() or simplified[-1].distance_to(point) > 0.25:
            simplified.append(point)
    return {"ok":true,"path":simplified,"distance_m":float(distances[goal_key]) + start.distance_to(_key_to_point(start_key)) + destination.distance_to(_key_to_point(goal_key)),"road_edges":edge_count}

static func _node_key(point: Vector3) -> String:
    return "%.1f:%.1f:%.1f" % [point.x, point.y, point.z]

static func _key_to_point(key: String) -> Vector3:
    var parts := key.split(":")
    return Vector3(float(parts[0]), float(parts[1]), float(parts[2]))

static func _nearest_node_key(point: Vector3, graph: Dictionary) -> String:
    var nearest := ""
    var best := INF
    for key in graph.keys():
        var candidate := _key_to_point(str(key))
        var distance := Vector2(candidate.x - point.x, candidate.z - point.z).length()
        if distance < best:
            best = distance
            nearest = str(key)
    return nearest

static func _segment_intersection(a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> Dictionary:
    var r := Vector2(b.x - a.x, b.z - a.z)
    var s := Vector2(d.x - c.x, d.z - c.z)
    var denominator := r.x * s.y - r.y * s.x
    if absf(denominator) < 0.0001:
        return {}
    var delta := Vector2(c.x - a.x, c.z - a.z)
    var t := (delta.x * s.y - delta.y * s.x) / denominator
    var u := (delta.x * r.y - delta.y * r.x) / denominator
    if t < 0.001 or t > 0.999 or u < 0.001 or u > 0.999:
        return {}
    var y := lerpf(a.y, b.y, t)
    return {"point":Vector3(a.x + r.x * t, y, a.z + r.y * t)}
