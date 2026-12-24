extends RefCounted
class_name MwangazaTransportNetwork
## Single source of truth for constructed roads, junctions and future map/traffic routes.

const Layout = preload("res://scripts/mwangaza_world_layout.gd")
const DISTRICT_CONNECTION_DIRECTIONS: Array[Vector2i] = [Vector2i.RIGHT, Vector2i.DOWN]

const CLASS_DATA := {
    "highway": {"width": 14.0, "lanes": 4, "lane_width": 3.5, "speed_kph": 100, "surface": "asphalt"},
    "primary": {"width": 16.0, "lanes": 4, "lane_width": 3.5, "speed_kph": 60, "surface": "asphalt"},
    "secondary": {"width": 12.0, "lanes": 2, "lane_width": 3.5, "speed_kph": 50, "surface": "asphalt"},
    "collector": {"width": 8.0, "lanes": 2, "lane_width": 3.25, "speed_kph": 40, "surface": "asphalt"},
    "local": {"width": 8.0, "lanes": 2, "lane_width": 3.0, "speed_kph": 30, "surface": "asphalt"},
    "service": {"width": 6.0, "lanes": 2, "lane_width": 2.5, "speed_kph": 20, "surface": "concrete"}
}

static func _district_lookup() -> Dictionary:
    var result := {}
    for district in Layout.get_districts():
        result[str(district["id"])] = district
    return result

static func get_district_nodes() -> Array[Dictionary]:
    var result: Array[Dictionary] = []
    for district in Layout.get_districts():
        var grid: Vector2i = district["grid"]
        result.append({
            "id": str(district["id"]),
            "name": str(district["name"]),
            "grid": grid,
            "position": Vector3(float(grid.x) * Layout.CHUNK_SIZE, 0.0, float(grid.y) * Layout.CHUNK_SIZE)
        })
    return result

static func get_road_segments() -> Array[Dictionary]:
    var result: Array[Dictionary] = []
    for corridor in Layout.get_road_corridors():
        if str(corridor.get("id","")) == "central_north_south":
            continue # The district segments below contain the park river crossing gap and bridge detour.
        var road_class := str(corridor.get("class", "primary"))
        var profile: Dictionary = CLASS_DATA.get(road_class, CLASS_DATA["primary"])
        result.append({
            "id": str(corridor["id"]),
            "name": str(corridor["name"]),
            "class": road_class,
            "from": corridor["from"],
            "to": corridor["to"],
            "width": float(corridor.get("width", profile["width"])),
            "lanes": int(profile["lanes"]),
            "lane_width": float(profile["lane_width"]),
            "speed_limit_kph": int(profile["speed_kph"]),
            "surface": str(profile["surface"]),
            "collision_group": "city_road_surfaces"
        })
    for district in Layout.get_districts():
        var grid: Vector2i = district["grid"]
        var center := Vector3(float(grid.x) * Layout.CHUNK_SIZE, 0.0, float(grid.y) * Layout.CHUNK_SIZE)
        var district_id := str(district["id"])
        var rural_road := str(district.get("kind", "")) in ["rural", "outskirts", "informal"]
        var major_width := 10.0 if rural_road else Layout.PRIMARY_ROAD_WIDTH
        var major_class := "secondary" if rural_road else "primary"
        if district_id == "parks_recreation":
            result.append(_segment(district_id + "_north_south_south_bank", "Greenbelt South Bank Avenue", major_class, center + Vector3(0,0,-160), center + Vector3(0,0,55), major_width, district_id))
            result.append(_segment(district_id + "_north_south_north_bank", "Greenbelt North Bank Avenue", major_class, center + Vector3(0,0,85), center + Vector3(0,0,160), major_width, district_id))
            result.append(_segment(district_id + "_vehicle_bridge_south_connector", "River Bridge South Connector", "collector", center + Vector3(0,0,55), center + Vector3(18,0,55), Layout.LOCAL_ROAD_WIDTH, district_id))
            result.append(_segment(district_id + "_vehicle_bridge_north_connector", "River Bridge North Connector", "collector", center + Vector3(18,0,85), center + Vector3(0,0,85), Layout.LOCAL_ROAD_WIDTH, district_id))
        else:
            result.append(_segment(district_id + "_north_south", district_id + " North-South Avenue", major_class, center + Vector3(0,0,-160), center + Vector3(0,0,160), major_width, district_id))
        result.append(_segment(district_id + "_east_west", district_id + " East-West Avenue", major_class, center + Vector3(-160,0,0), center + Vector3(160,0,0), major_width, district_id))
        for offset in Layout.LOCAL_STREET_OFFSETS:
            result.append(_segment(district_id + "_collector_x_" + str(int(offset)), district_id + " Collector Street", "collector", center + Vector3(offset,0,-160), center + Vector3(offset,0,160), Layout.LOCAL_ROAD_WIDTH, district_id))
            result.append(_segment(district_id + "_collector_z_" + str(int(offset)), district_id + " Cross Collector", "collector", center + Vector3(-160,0,offset), center + Vector3(160,0,offset), Layout.LOCAL_ROAD_WIDTH, district_id))
    # The persistent 160 m CBD grid is also represented for the map and route planner.
    for lane in range(-3, 4):
        var offset := float(lane) * 18.0
        result.append(_segment("cbd_ns_" + str(lane), "CBD Street " + str(lane), "local", Vector3(offset,0,-80), Vector3(offset,0,80), 8.0, "central_business_district"))
        result.append(_segment("cbd_ew_" + str(lane), "CBD Avenue " + str(lane), "local", Vector3(-80,0,offset), Vector3(80,0,offset), 8.0, "central_business_district"))
    for highway in get_highway_routes():
        result.append({
            "id":str(highway["id"]), "name":str(highway["name"]), "class":"highway",
            "from":highway["from"], "to":highway["to"], "width":7.0,
            "lanes":2, "lane_width":3.5, "speed_limit_kph":100,
            "surface":"asphalt", "collision_group":"expressway_surfaces"
        })
    for ramp_index in range(get_ramp_routes().size()):
        var ramp_path: Array = get_ramp_routes()[ramp_index]
        result.append({
            "id":"expressway_ramp_" + str(ramp_index), "name":"Mwangaza Expressway Access Ramp " + str(ramp_index + 1),
            "class":"highway_ramp", "from":ramp_path[0], "to":ramp_path[ramp_path.size() - 1],
            "path":ramp_path, "width":8.0, "lanes":1, "lane_width":3.5,
            "speed_limit_kph":30, "surface":"asphalt", "collision_group":"highway_ramp_surfaces"
        })
    for bridge in get_bridges():
        var vehicle_bridge := str(bridge.get("type", "")) == "vehicle_bridge"
        result.append({
            "id":str(bridge["id"]), "name":str(bridge["name"]), "class":"vehicle_bridge" if vehicle_bridge else "pedestrian_bridge",
            "from":bridge["from"], "to":bridge["to"], "path":bridge["path"],
            "width":float(bridge["width"]), "lanes":int(bridge.get("lanes", 0)),
            "lane_width":float(bridge.get("lane_width", 2.0)),
            "speed_limit_kph":int(bridge.get("speed_limit_kph", 5)), "surface":"bridge_deck",
            "collision_group":str(bridge["collision_group"])
        })
    for flyover in get_flyover_data():
        result.append({
            "id":str(flyover["id"]), "name":str(flyover["name"]), "class":"flyover",
            "from":flyover["from"], "to":flyover["to"], "path":flyover["path"],
            "width":float(flyover["road_width"]), "lanes":2, "lane_width":3.5,
            "speed_limit_kph":50, "surface":"elevated_asphalt", "collision_group":"transport_flyover_surfaces"
        })
    return result

static func _segment(id: String, road_name: String, road_class: String, start: Vector3, finish: Vector3, road_width: float, district_id: String) -> Dictionary:
    var profile: Dictionary = CLASS_DATA.get(road_class, CLASS_DATA["local"])
    return {
        "id": id, "name": road_name, "class": road_class,
        "from": start, "to": finish, "width": road_width,
        "lanes": int(profile["lanes"]), "lane_width": float(profile["lane_width"]),
        "speed_limit_kph": int(profile["speed_kph"]), "surface": str(profile["surface"]),
        "district_id": district_id, "collision_group": "city_road_surfaces"
    }

static func get_district_connections() -> Array[Dictionary]:
    var result: Array[Dictionary] = []
    for district in Layout.get_districts():
        var grid: Vector2i = district["grid"]
        for direction in DISTRICT_CONNECTION_DIRECTIONS:
            var neighbour_grid: Vector2i = grid + direction
            for other in Layout.get_districts():
                if other["grid"] == neighbour_grid:
                    var first_id := str(district["id"])
                    var second_id := str(other["id"])
                    result.append({
                        "id": first_id + "__" + second_id,
                        "from_district": first_id,
                        "to_district": second_id,
                        "from": Vector3(float(grid.x) * Layout.CHUNK_SIZE, 0.0, float(grid.y) * Layout.CHUNK_SIZE),
                        "to": Vector3(float(neighbour_grid.x) * Layout.CHUNK_SIZE, 0.0, float(neighbour_grid.y) * Layout.CHUNK_SIZE),
                        "road_class": "primary",
                        "connection_type": "at_grade"
                    })
    return result

static func get_junctions() -> Array[Dictionary]:
    var result: Array[Dictionary] = []
    for district in Layout.get_districts():
        var grid: Vector2i = district["grid"]
        var center := Vector3(float(grid.x) * Layout.CHUNK_SIZE, 0.0, float(grid.y) * Layout.CHUNK_SIZE)
        for x_offset in [-105.0, 0.0, 105.0]:
            for z_offset in [-105.0, 0.0, 105.0]:
                result.append({
                    "id": str(district["id"]) + "_junction_" + str(int(x_offset)) + "_" + str(int(z_offset)),
                    "position": center + Vector3(x_offset, 0.0, z_offset),
                    "type": ("roundabout" if str(district.get("kind", "")) == "industrial" else "signalised_four_way") if x_offset == 0.0 and z_offset == 0.0 else "four_way",
                    "district_id": str(district["id"]),
                    "stop_line_offset": 5.5,
                    "pedestrian_crossing": true
                })
    return result

static func get_highway_routes() -> Array[Dictionary]:
    var result: Array[Dictionary] = []
    var offsets: Array[float] = [-74.25, -65.75, 65.75, 74.25]
    for index in range(offsets.size()):
        var z_value := offsets[index]
        var horizontal_start := Vector3(-78,0,z_value)
        var horizontal_finish := Vector3(78,0,z_value)
        if index % 2 == 1:
            var swap_horizontal := horizontal_start
            horizontal_start = horizontal_finish
            horizontal_finish = swap_horizontal
        result.append({"id":"expressway_ew_carriageway_" + str(index),"name":"Mwangaza Expressway East-West Carriageway " + str(index + 1),"from":horizontal_start,"to":horizontal_finish,"lanes":2,"speed_limit_kph":100})
    for index in range(offsets.size()):
        var x_value := offsets[index]
        var vertical_start := Vector3(x_value,0,-78)
        var vertical_finish := Vector3(x_value,0,78)
        if index % 2 == 1:
            var swap_vertical := vertical_start
            vertical_start = vertical_finish
            vertical_finish = swap_vertical
        result.append({"id":"expressway_ns_carriageway_" + str(index),"name":"Mwangaza Expressway North-South Carriageway " + str(index + 1),"from":vertical_start,"to":vertical_finish,"lanes":2,"speed_limit_kph":100})
    return result

static func get_ramp_routes() -> Array[Array]:
    var result: Array[Array] = []
    for sx_value in [-1.0, 1.0]:
        for sz_value in [-1.0, 1.0]:
            var sx: float = float(sx_value)
            var sz: float = float(sz_value)
            result.append([
                Vector3(sx * 54.0,0.0,sz * 54.0),
                Vector3(sx * 58.0,0.0,sz * 54.0),
                Vector3(sx * 62.0,0.0,sz * 56.0),
                Vector3(sx * 65.75,0.0,sz * 61.0)
            ])
            result.append([
                Vector3(sx * 54.0,0.0,sz * 54.0),
                Vector3(sx * 54.0,0.0,sz * 58.0),
                Vector3(sx * 56.0,0.0,sz * 62.0),
                Vector3(sx * 61.0,0.0,sz * 65.75)
            ])
    return result

static func get_bridges() -> Array[Dictionary]:
    return [
        {
            "id":"mwangaza_river_pedestrian_bridge",
            "name":"Mwangaza River Walk Footbridge",
            "type":"pedestrian_bridge",
            "district_id":"parks_recreation",
            "from":Vector3(0.0,0.0,-585.0),
            "to":Vector3(0.0,0.0,-555.0),
            "path":[Vector3(0.0,0.0,-585.0),Vector3(0.0,0.6,-576.5),Vector3(0.0,0.6,-563.5),Vector3(0.0,0.0,-555.0)],
            "width":4.0,
            "lanes":0,
            "collision_group":"transport_bridge_surfaces"
        },
        {
            "id":"mwangaza_river_vehicle_bridge",
            "name":"Mwangaza River Road Bridge",
            "type":"vehicle_bridge",
            "district_id":"parks_recreation",
            "from":Vector3(18.0,0.0,-585.0),
            "to":Vector3(18.0,0.0,-555.0),
            "path":[Vector3(18.0,0.0,-585.0),Vector3(18.0,0.6,-576.5),Vector3(18.0,0.6,-563.5),Vector3(18.0,0.0,-555.0)],
            "width":9.0,
            "lanes":2,
            "lane_width":3.5,
            "speed_limit_kph":40,
            "collision_group":"transport_vehicle_bridge_surfaces",
            "approach_connection":"parks_recreation_north_south_collector"
        }
    ]

static func get_rail_corridors() -> Array[Dictionary]:
    # Operational double-track standard-gauge route; the runtime system builds
    # track, crossings, platforms, passenger services and accessible rolling stock.
    return [{
        "id":"mwangaza_southern_rail_reservation",
        "name":"Mwangaza Southern Passenger and Freight Railway",
        "type":"operational_double_track_standard_gauge_railway",
        "status":"operational",
        "from":Vector3(-760.0,0.0,440.0),
        "to":Vector3(760.0,0.0,440.0),
        "path":[Vector3(-760.0,0.0,440.0),Vector3(-320.0,0.0,440.0),Vector3(0.0,0.0,440.0),Vector3(320.0,0.0,440.0),Vector3(640.0,0.0,440.0),Vector3(760.0,0.0,440.0)],
        "right_of_way_width":18.0,
        "track_count":2,
        "track_gauge_m":1.435,
        "track_spacing_m":4.2,
        "electrification":"diesel_operated",
        "service":"scheduled_passenger_commuter_services",
        "freight_service_status":"planned",
        "maximum_service_speed_kph":65,
        "crossing_policy":"protected_level_crossings",
        "districts":["rural_settlements_agriculture","police_emergency_services","educational_district","industrial_manufacturing","warehouses_logistics"],
        "rolling_stock_assets":["res://assets/external/vehicles/diesel-locomotive-lod1.glb","res://assets/external/vehicles/passenger-coach-lod1.glb"],
        "track_asset":"res://assets/external/roads/rail-track-straight-lod2.glb",
        "station_asset":"res://assets/external/buildings/railway-station-lod2.glb"
    }]

static func get_rail_stations() -> Array[Dictionary]:
    var corridor_id := "mwangaza_southern_rail_reservation"
    return [
        {"id":"mwangaza_station_00","name":"Kijiji Rural Railway Station","type":"passenger_station","position":Vector3(-600.0,0.0,440.0),"district_id":"rural_settlements_agriculture","corridor_id":corridor_id},
        {"id":"mwangaza_station_01","name":"Mwangaza West Junction","type":"passenger_station","position":Vector3(-280.0,0.0,440.0),"district_id":"police_emergency_services","corridor_id":corridor_id},
        {"id":"mwangaza_station_02","name":"Mwangaza Education Central","type":"passenger_interchange","position":Vector3(40.0,0.0,440.0),"district_id":"educational_district","corridor_id":corridor_id},
        {"id":"mwangaza_station_03","name":"Mwangaza Industrial Terminal","type":"passenger_freight_station","position":Vector3(360.0,0.0,440.0),"district_id":"industrial_manufacturing","corridor_id":corridor_id},
        {"id":"mwangaza_station_04","name":"Mwangaza Logistics Rail Terminal","type":"passenger_freight_terminal","position":Vector3(680.0,0.0,440.0),"district_id":"warehouses_logistics","corridor_id":corridor_id}
    ]

static func get_rail_tracks() -> Array[Dictionary]:
    var path: Array = get_rail_corridors()[0]["path"]
    return [
        {"id":"mwangaza_southern_track_a","corridor_id":"mwangaza_southern_rail_reservation","track_index":0,"offset_m":-2.1,"gauge_m":1.435,"path":path,"status":"operational"},
        {"id":"mwangaza_southern_track_b","corridor_id":"mwangaza_southern_rail_reservation","track_index":1,"offset_m":2.1,"gauge_m":1.435,"path":path,"status":"operational"}
    ]

static func get_rail_services() -> Array[Dictionary]:
    return [
        {"id":"mwangaza_commuter_eastbound","name":"Mwangaza Commuter Eastbound","service_type":"passenger","track_index":0,"direction":"eastbound","status":"scheduled","speed_kph":65,"stops":["mwangaza_station_00","mwangaza_station_01","mwangaza_station_02","mwangaza_station_03","mwangaza_station_04"]},
        {"id":"mwangaza_commuter_westbound","name":"Mwangaza Commuter Westbound","service_type":"passenger","track_index":1,"direction":"westbound","status":"scheduled","speed_kph":65,"stops":["mwangaza_station_04","mwangaza_station_03","mwangaza_station_02","mwangaza_station_01","mwangaza_station_00"]}
    ]

static func get_roundabouts() -> Array[Dictionary]:
    return [{"id":"industrial_district_roundabout","name":"Mwangaza Industrial District Roundabout","position":Vector3(320.0,0.0,320.0),"outer_radius":12.0,"island_radius":4.5,"circulation":"clockwise","priority":"yield"}]

static func get_transport_facilities() -> Array[Dictionary]:
    return [
        {"id":"mwangaza_central_bus_terminal","name":"Mwangaza Central Bus Terminal","type":"bus_terminal","position":Vector3(-27,0,27),"district_id":"central_business_district"},
        {"id":"public_transport_interchange","name":"Mwangaza Public Transport Interchange","type":"bus_depot","position":Vector3(-320,0,640),"district_id":"public_transport"},
        {"id":"central_market_taxi_rank","name":"Central Market Taxi and Matatu Rank","type":"taxi_rank","position":Vector3(320,0,0),"district_id":"shopping_markets"},
        {"id":"airport_pickup_zone","name":"International Airport Passenger Pickup","type":"pickup_zone","position":Vector3(640,0,-320),"district_id":"airport_aviation"}
    ]

static func get_bus_stops() -> Array[Dictionary]:
    return [
        {"id":"cbd_bus_stop_west","name":"CBD West Bus Stop","position":Vector3(-38.0,0.0,30.0),"district_id":"central_business_district"},
        {"id":"cbd_bus_stop_east","name":"CBD East Bus Stop","position":Vector3(38.0,0.0,-30.0),"district_id":"central_business_district"},
        {"id":"public_transport_stop_north","name":"Public Transport North Stop","position":Vector3(-342.0,0.0,668.0),"district_id":"public_transport"},
        {"id":"public_transport_stop_south","name":"Public Transport South Stop","position":Vector3(-298.0,0.0,612.0),"district_id":"public_transport"},
        {"id":"market_matatu_stop_west","name":"Central Market Matatu Stop","position":Vector3(298.0,0.0,28.0),"district_id":"shopping_markets"},
        {"id":"market_matatu_stop_east","name":"Central Market Matatu Stop East","position":Vector3(342.0,0.0,-28.0),"district_id":"shopping_markets"}
    ]

static func get_parking_facilities() -> Array[Dictionary]:
    return [
        {"id":"government_public_parking","name":"Government Centre Public Parking","position":Vector3(42.0,0.0,-278.0),"spaces":5},
        {"id":"hospital_visitor_parking","name":"Mwangaza General Hospital Visitor Parking","position":Vector3(-278.0,0.0,42.0),"spaces":5},
        {"id":"airport_public_parking","name":"International Airport Public Parking","position":Vector3(682.0,0.0,-278.0),"spaces":5},
        {"id":"public_transport_bus_depot_parking","name":"Public Transport Depot Parking","position":Vector3(-278.0,0.0,682.0),"spaces":5},
        {"id":"central_market_parking","name":"Central Market Parking","position":Vector3(362.0,0.0,42.0),"spaces":5},
        {"id":"industrial_fleet_parking","name":"Industrial Fleet Parking","position":Vector3(362.0,0.0,362.0),"spaces":5}
    ]

static func get_pedestrian_routes() -> Array[Dictionary]:
    var result: Array[Dictionary] = []
    for district in Layout.get_districts():
        var grid: Vector2i = district["grid"]
        var center := Vector3(float(grid.x) * Layout.CHUNK_SIZE,0.0,float(grid.y) * Layout.CHUNK_SIZE)
        var district_kind := str(district.get("kind",""))
        var sidewalk_offset := 5.0 if district_kind == "core" else (7.0 if district_kind in ["rural","outskirts","informal"] else 10.0)
        result.append({"id":str(district["id"]) + "_north_south_sidewalk","district_id":str(district["id"]),"path":[center + Vector3(-sidewalk_offset,0.0,-160.0),center + Vector3(-sidewalk_offset,0.0,160.0)],"width":2.6})
        result.append({"id":str(district["id"]) + "_east_west_sidewalk","district_id":str(district["id"]),"path":[center + Vector3(-160.0,0.0,sidewalk_offset),center + Vector3(160.0,0.0,sidewalk_offset)],"width":2.6})
    return result

static func get_flyover_data() -> Array[Dictionary]:
    var path: Array[Vector3] = []
    for index in range(33):
        var z_value := 320.0 + 320.0 * float(index) / 32.0
        var height := 0.0
        if z_value < 445.0:
            height = 5.5 * smoothstep(320.0,445.0,z_value)
        elif z_value > 515.0:
            height = 5.5 * (1.0 - smoothstep(515.0,640.0,z_value))
        else:
            height = 5.5
        path.append(Vector3(480.0,height,z_value))
    return [{
        "id":"mwangaza_eastern_bypass_flyover",
        "name":"Mwangaza Eastern Bypass Flyover",
        "from":path[0],
        "to":path[path.size() - 1],
        "path":path,
        "deck_height":5.5,"road_width":10.0,"clearance_m":5.0
    }]

static func get_map_data() -> Dictionary:
    return {
        "roads": get_road_segments(),
        "district_connections": get_district_connections(),
        "junctions": get_junctions(),
        "highways": get_highway_routes(),
        "flyovers": get_flyover_data(),
        "ramps": get_ramp_routes(),
        "roundabouts": get_roundabouts(),
        "bridges": get_bridges(),
        "bus_stops": get_bus_stops(),
        "parking_facilities": get_parking_facilities(),
        "pedestrian_routes": get_pedestrian_routes(),
        "transport_facilities": get_transport_facilities(),
        "rail_corridors": get_rail_corridors(),
        "rail_stations": get_rail_stations(),
        "rail_tracks": get_rail_tracks(),
        "rail_services": get_rail_services()
    }

static func validate_network() -> Dictionary:
    var nodes := get_district_nodes()
    var connections := get_district_connections()
    var known := {}
    for node in nodes:
        known[str(node["id"])] = true
    var adjacency := {}
    for node in nodes:
        adjacency[str(node["id"])] = []
    for connection in connections:
        var first_id := str(connection["from_district"])
        var second_id := str(connection["to_district"])
        if not known.has(first_id) or not known.has(second_id):
            return {"ok":false,"error":"Road connection references an unknown district."}
        adjacency[first_id].append(second_id)
        adjacency[second_id].append(first_id)
    var visited := {}
    var queue: Array[String] = []
    if nodes.is_empty():
        return {"ok":false,"error":"No district nodes are registered."}
    queue.append(str(nodes[0]["id"]))
    visited[queue[0]] = true
    while not queue.is_empty():
        var current: String = str(queue.pop_front())
        for neighbour in adjacency[current]:
            if not visited.has(neighbour):
                visited[neighbour] = true
                queue.append(neighbour)
    if visited.size() != nodes.size():
        return {"ok":false,"error":"District road graph is disconnected (%d/%d)." % [visited.size(), nodes.size()]}
    if get_highway_routes().size() != 8 or get_ramp_routes().size() != 8 or get_roundabouts().size() != 1 or get_bridges().size() != 2 or get_bus_stops().size() < 6 or get_parking_facilities().size() < 6 or get_pedestrian_routes().size() != 42:
        return {"ok":false,"error":"Highway, ramp, bridge or roundabout route data is incomplete."}
    var rail_corridors := get_rail_corridors()
    var rail_stations := get_rail_stations()
    if rail_corridors.size() != 1 or rail_stations.size() != 5:
        return {"ok":false,"error":"The reserved rail corridor or its station reservations are missing."}
    var rail: Dictionary = rail_corridors[0]
    var rail_path: Array = rail.get("path", [])
    if rail_path.size() < 3 or float(rail.get("right_of_way_width", 0.0)) < 15.0 or int(rail.get("track_count", 0)) != 2 or absf(float(rail.get("track_gauge_m", 0.0)) - 1.435) > 0.001 or str(rail.get("status", "")) != "operational":
        return {"ok":false,"error":"The rail corridor geometry, double-track reservation or standard gauge is invalid."}
    for station in rail_stations:
        if str(station.get("corridor_id", "")) != str(rail.get("id", "")) or not rail.get("districts", []).has(str(station.get("district_id", ""))):
            return {"ok":false,"error":"A rail station reservation is not attached to its corridor district."}
    if get_rail_tracks().size() != 2 or get_rail_services().size() != 2:
        return {"ok":false,"error":"The operational double-track railway or passenger timetable is incomplete."}
    for bridge in get_bridges():
        var bridge_path: Array = bridge.get("path", [])
        if bridge_path.size() < 2:
            return {"ok":false,"error":"Bridge route has fewer than two path points: " + str(bridge.get("id", ""))}
        var bridge_from: Vector3 = bridge["from"]
        var bridge_to: Vector3 = bridge["to"]
        var bridge_path_start: Vector3 = bridge_path[0]
        var bridge_path_end: Vector3 = bridge_path[bridge_path.size() - 1]
        if bridge_from.distance_to(bridge_path_start) > 0.1 or bridge_to.distance_to(bridge_path_end) > 0.1:
            return {"ok":false,"error":"Bridge endpoints do not match route geometry: " + str(bridge.get("id", ""))}
    for segment in get_road_segments():
        var segment_from: Vector3 = segment["from"]
        var segment_to: Vector3 = segment["to"]
        var segment_class := str(segment.get("class", ""))
        var minimum_width := 3.5 if segment_class == "pedestrian_bridge" else (8.5 if segment_class == "vehicle_bridge" else 5.0)
        if str(segment.get("id", "")).is_empty() or segment_from.distance_to(segment_to) < 1.0 or float(segment.get("width", 0.0)) < minimum_width:
            return {"ok":false,"error":"Invalid road segment geometry: " + str(segment.get("id", ""))}
    return {"ok":true,"district_count":nodes.size(),"connection_count":connections.size(),"road_count":get_road_segments().size(),"junction_count":get_junctions().size(),"rail_corridor_count":get_rail_corridors().size(),"rail_station_count":get_rail_stations().size(),"rail_track_count":get_rail_tracks().size(),"rail_service_count":get_rail_services().size(),"vehicle_bridge_count":1,"map_ready":true}
