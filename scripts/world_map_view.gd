extends Control
class_name MwangazaWorldMapView
## GPU-lightweight 2D renderer for authoritative world-coordinate map records.

signal location_selected(location: Dictionary)
signal destination_selected(position: Vector3)
signal map_tapped

var map_data: Dictionary = {}
var player_ref: Node3D
var focus_position := Vector2.ZERO
var zoom := 1.0
var selected_location: Dictionary = {}
var destination_position := Vector3(INF, 0.0, INF)
var route_path: Array[Vector3] = []
var search_filter := ""
var _mouse_dragging := false
var _last_pointer := Vector2.ZERO
var _touches: Dictionary = {}
var _touch_moved: Dictionary = {}
var _pinch_start_distance := 0.0
var _pinch_start_zoom := 1.0
var _tap_origin := Vector2.ZERO

const MAP_BG := Color(0.055, 0.085, 0.09)
const ROAD_COLOURS := {
    "highway": Color(0.95, 0.68, 0.23),
    "highway_ramp": Color(0.91, 0.58, 0.22),
    "flyover": Color(0.99, 0.77, 0.34),
    "primary": Color(0.74, 0.78, 0.74),
    "secondary": Color(0.55, 0.65, 0.65),
    "collector": Color(0.39, 0.52, 0.54),
    "local": Color(0.28, 0.40, 0.43),
    "vehicle_bridge": Color(0.55, 0.82, 0.91),
    "pedestrian_bridge": Color(0.33, 0.72, 0.77),
    "airport_runway": Color(0.88, 0.90, 0.92),
    "airport_taxiway": Color(0.96, 0.78, 0.16),
    "airport_apron": Color(0.46, 0.52, 0.56)
}

func configure(data: Dictionary, player: Node3D) -> void:
    map_data = data
    player_ref = player
    focus_position = Vector2.ZERO
    queue_redraw()

func set_search_filter(value: String) -> void:
    search_filter = value.strip_edges().to_lower()
    queue_redraw()

func set_route(path: Array[Vector3]) -> void:
    route_path = path
    queue_redraw()

func clear_route() -> void:
    route_path.clear()
    destination_position = Vector3(INF, 0.0, INF)
    queue_redraw()

func zoom_by(factor: float) -> void:
    zoom = clampf(zoom * factor, 0.16, 5.0)
    queue_redraw()

func focus_player() -> void:
    if player_ref != null and is_instance_valid(player_ref):
        focus_position = Vector2(player_ref.global_position.x, player_ref.global_position.z)
        queue_redraw()

func _process(_delta: float) -> void:
    queue_redraw()

func _draw() -> void:
    draw_rect(Rect2(Vector2.ZERO, size), MAP_BG, true)
    if map_data.is_empty() or size.x < 2.0 or size.y < 2.0:
        return
    var fit := minf(size.x / 1600.0, size.y / 1600.0)
    var scale_factor := fit * zoom
    var origin := size * 0.5 - focus_position * scale_factor
    _draw_grid(origin, scale_factor)
    _draw_districts(origin, scale_factor)
    _draw_natural_features(origin, scale_factor)
    _draw_roads(origin, scale_factor)
    _draw_rail(origin, scale_factor)
    _draw_route(origin, scale_factor)
    _draw_landmarks(origin, scale_factor)
    _draw_emergency_operations(origin, scale_factor)
    _draw_player(origin, scale_factor)
    _draw_compass()
    _draw_scale(scale_factor)

func _map_point(world: Vector3, origin: Vector2, scale_factor: float) -> Vector2:
    return origin + Vector2(world.x, world.z) * scale_factor

func _draw_grid(origin: Vector2, scale_factor: float) -> void:
    var bounds: Rect2 = map_data.get("world_bounds", Rect2(-800,-800,1600,1600))
    var top_left := _map_point(Vector3(bounds.position.x,0,bounds.position.y), origin, scale_factor)
    var bottom_right := _map_point(Vector3(bounds.end.x,0,bounds.end.y), origin, scale_factor)
    draw_rect(Rect2(top_left, bottom_right - top_left), Color(0.20,0.31,0.30), false, 1.5)
    for coordinate in range(-800, 801, 320):
        var x := origin.x + float(coordinate) * scale_factor
        var y := origin.y + float(coordinate) * scale_factor
        draw_line(Vector2(x, top_left.y), Vector2(x, bottom_right.y), Color(0.20,0.29,0.28,0.45), 1.0)
        draw_line(Vector2(top_left.x, y), Vector2(bottom_right.x, y), Color(0.20,0.29,0.28,0.45), 1.0)

func _draw_districts(origin: Vector2, scale_factor: float) -> void:
    for district in map_data.get("districts", []):
        var grid: Vector2i = district.get("grid", Vector2i.ZERO)
        var centre := Vector3(float(grid.x) * 320.0,0.0,float(grid.y) * 320.0)
        var rect_origin := _map_point(centre + Vector3(-160,0,-160), origin, scale_factor)
        var rect_size := Vector2(320.0,320.0) * scale_factor
        var kind := str(district.get("kind", ""))
        var fill := Color(0.15,0.23,0.20,0.30)
        if kind in ["government","military"]: fill = Color(0.28,0.32,0.24,0.42)
        elif kind in ["park","sports"]: fill = Color(0.14,0.34,0.21,0.46)
        elif kind in ["industrial","logistics"]: fill = Color(0.32,0.29,0.22,0.38)
        elif kind in ["airport"]: fill = Color(0.22,0.27,0.32,0.40)
        elif kind in ["rural","outskirts"]: fill = Color(0.30,0.34,0.21,0.34)
        draw_rect(Rect2(rect_origin, rect_size), fill, true)
        draw_rect(Rect2(rect_origin, rect_size), Color(0.45,0.59,0.53,0.65), false, 1.0)
        if scale_factor > 0.18:
            var label := str(district.get("name", ""))
            var font_size := clampi(int(11.0 * zoom), 8, 19)
            draw_string(ThemeDB.fallback_font, rect_origin + Vector2(8, 18), label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(0.82,0.89,0.82,0.9))

func _road_points(road: Dictionary) -> Array:
    var points: Array = road.get("path", [])
    if points.size() >= 2:
        return points
    return [road.get("from", Vector3.ZERO), road.get("to", Vector3.ZERO)]

func _draw_natural_features(origin: Vector2, scale_factor: float) -> void:
    for feature in map_data.get("natural_features", []):
        var centre: Vector3 = feature.get("center",Vector3.ZERO)
        var dimensions: Vector2 = feature.get("size",Vector2.ONE)
        var top_left := _map_point(centre+Vector3(-dimensions.x*0.5,0.0,-dimensions.y*0.5),origin,scale_factor)
        var rect_size := dimensions*scale_factor
        var kind := str(feature.get("type",""))
        var colour := Color(0.10,0.43,0.57,0.78) if kind == "river" else Color(0.12,0.30,0.31,0.62)
        draw_rect(Rect2(top_left,rect_size),colour,true)
        draw_rect(Rect2(top_left,rect_size),Color(0.36,0.70,0.76,0.75),false,1.0)

func _draw_roads(origin: Vector2, scale_factor: float) -> void:
    var roads: Array = map_data.get("roads", [])
    for road in roads:
        var road_class := str(road.get("class", "local"))
        var colour: Color = ROAD_COLOURS.get(road_class, ROAD_COLOURS["local"])
        var points := _road_points(road)
        if points.size() < 2:
            continue
        var line: PackedVector2Array = PackedVector2Array()
        for point in points:
            line.append(_map_point(point, origin, scale_factor))
        var width := 1.4
        if road_class in ["highway","highway_ramp","flyover","airport_runway","airport_taxiway","airport_apron"]: width = maxf(3.0, float(road.get("width", 8.0)) * scale_factor * 0.32)
        elif road_class in ["primary","secondary"]: width = maxf(1.8, float(road.get("width", 10.0)) * scale_factor * 0.24)
        else: width = maxf(1.0, float(road.get("width", 8.0)) * scale_factor * 0.20)
        draw_polyline(line, colour, width, true)
        if zoom > 1.45 and road_class in ["highway","primary","secondary","flyover"]:
            var middle: Vector3 = points[int(points.size()/2)]
            var label_point := _map_point(middle,origin,scale_factor)
            draw_string(ThemeDB.fallback_font,label_point+Vector2(4,-4),str(road.get("name","Road")),HORIZONTAL_ALIGNMENT_LEFT,170.0,9,Color(0.96,0.94,0.83,0.88))
    for junction in map_data.get("junctions", []):
        var p := _map_point(junction.get("position", Vector3.ZERO), origin, scale_factor)
        draw_circle(p, maxf(1.5, 2.4 * zoom), Color(0.82,0.80,0.62,0.72))

func _draw_rail(origin: Vector2, scale_factor: float) -> void:
    for corridor in map_data.get("rail_corridors", []):
        var points: Array = corridor.get("path", [])
        if points.size() < 2: continue
        var line := PackedVector2Array()
        for point in points: line.append(_map_point(point, origin, scale_factor))
        draw_polyline(line, Color(0.77,0.55,0.80), maxf(1.5,2.0 * zoom), true)
        for offset in [-2.1,2.1]:
            var shifted := PackedVector2Array()
            for point in points:
                shifted.append(_map_point(point + Vector3(offset,0,0), origin, scale_factor))
            draw_polyline(shifted, Color(0.77,0.55,0.80,0.75), maxf(1.0,1.2 * zoom), true)

func _draw_route(origin: Vector2, scale_factor: float) -> void:
    if route_path.size() < 2: return
    var line := PackedVector2Array()
    for point in route_path: line.append(_map_point(point, origin, scale_factor))
    draw_polyline(line, Color(0.18,0.91,0.73,0.28), maxf(7.0,9.0 * zoom), true)
    draw_polyline(line, Color(0.20,1.0,0.77), maxf(2.8,3.5 * zoom), true)
    draw_circle(line[-1], maxf(5.0,7.0 * zoom), Color(0.20,1.0,0.77))

func _category_colour(category: String) -> Color:
    match category:
        "police","emergency": return Color(0.35,0.64,1.0)
        "military": return Color(0.55,0.68,0.36)
        "government": return Color(0.77,0.82,0.91)
        "hospital","health": return Color(0.96,0.39,0.44)
        "school","education": return Color(0.96,0.78,0.31)
        "commercial","market","industrial","hospitality": return Color(0.96,0.60,0.27)
        "residential": return Color(0.78,0.77,0.64)
        "airport": return Color(0.52,0.77,0.95)
        "transport","bus_terminal","bus_depot","taxi_rank","bus_stop","rail_station": return Color(0.35,0.85,0.79)
        "recreation","park": return Color(0.38,0.82,0.47)
        "parking": return Color(0.68,0.72,0.77)
        _: return Color(0.96,0.91,0.65)

func _category_glyph(category: String) -> String:
    match category:
        "police","emergency": return "P"
        "military": return "M"
        "government": return "G"
        "hospital","health": return "+"
        "school","education": return "S"
        "commercial","market","hospitality": return "C"
        "residential": return "R"
        "airport": return "A"
        "transport","bus_terminal","bus_depot","taxi_rank","bus_stop","rail_station": return "T"
        "recreation","park": return "N"
        "parking": return "Pk"
        "industrial": return "I"
        _: return "•"

func _draw_landmarks(origin: Vector2, scale_factor: float) -> void:
    for marker in map_data.get("landmarks", []):
        var name := str(marker.get("name", ""))
        if not search_filter.is_empty() and not name.to_lower().contains(search_filter):
            continue
        var point := _map_point(marker.get("position", Vector3.ZERO), origin, scale_factor)
        if point.x < -12 or point.y < -12 or point.x > size.x + 12 or point.y > size.y + 12:
            continue
        var colour := _category_colour(str(marker.get("category", "")))
        var radius := 3.4 if zoom < 0.8 else 5.0
        if str(marker.get("id", "")) == str(selected_location.get("id", "")):
            draw_circle(point, radius + 5.0, Color(1,1,1,0.22))
        draw_circle(point, radius + 1.2, Color(0.025,0.04,0.04))
        draw_circle(point, radius, colour)
        if zoom > 0.72:
            draw_string(ThemeDB.fallback_font,point+Vector2(-3.0,3.0),_category_glyph(str(marker.get("category",""))),HORIZONTAL_ALIGNMENT_CENTER,-1,8,Color(0.025,0.04,0.04))
        if zoom > 1.55 or str(marker.get("id","")) == str(selected_location.get("id","")):
            draw_string(ThemeDB.fallback_font, point + Vector2(7,-5), name, HORIZONTAL_ALIGNMENT_LEFT, 190.0, 10, Color(0.93,0.95,0.88))


func _draw_emergency_operations(origin: Vector2, scale_factor: float) -> void:
    var services := get_tree().get_first_node_in_group("emergency_services")
    if services == null:
        return
    for unit in services.call("get_unit_registry"):
        if str(unit.get("status","available")) == "available":
            continue
        var unit_position: Vector3 = unit.get("current_position",Vector3.ZERO)
        var point := _map_point(unit_position,origin,scale_factor)
        var colour := Color(0.30,0.62,1.0) if str(unit.get("service","")) == "police" else (Color(1.0,0.40,0.16) if str(unit.get("service","")) == "fire" else Color(0.95,0.94,0.78))
        draw_circle(point, maxf(4.0,5.0*zoom), colour)
        if zoom > 0.8:
            draw_string(ThemeDB.fallback_font,point+Vector2(6,-5),str(unit.get("service","")).to_upper(),HORIZONTAL_ALIGNMENT_LEFT,100.0,9,Color(0.97,0.97,0.91))
    for incident in services.call("get_active_incident_registry"):
        var target: Vector3 = incident.get("location",Vector3.ZERO)
        var target_point := _map_point(target,origin,scale_factor)
        var unit_position: Vector3 = incident.get("unit_position",target)
        var unit_point := _map_point(unit_position,origin,scale_factor)
        draw_line(unit_point,target_point,Color(1.0,0.20,0.15,0.75),maxf(1.5,2.0*zoom))
        draw_circle(target_point,maxf(5.0,6.0*zoom),Color(1.0,0.16,0.12))
        if zoom > 0.65:
            draw_string(ThemeDB.fallback_font,target_point+Vector2(7,4),str(incident.get("id","INC")),HORIZONTAL_ALIGNMENT_LEFT,90.0,9,Color(1.0,0.86,0.80))

func _draw_player(origin: Vector2, scale_factor: float) -> void:
    if player_ref == null or not is_instance_valid(player_ref): return
    var point := _map_point(player_ref.global_position, origin, scale_factor)
    var forward := -player_ref.global_transform.basis.z
    var direction := Vector2(forward.x, forward.z).normalized()
    var tip := point + direction * 17.0
    var side := Vector2(-direction.y,direction.x) * 6.5
    var triangle := PackedVector2Array([tip, point - direction * 7.0 + side, point - direction * 7.0 - side])
    draw_colored_polygon(triangle, Color(1.0,0.96,0.75))
    draw_circle(point, 5.0, Color(0.10,0.78,1.0))
    draw_arc(point, 9.0, 0.0, TAU, 24, Color(1,1,1,0.9), 1.5)

func _draw_compass() -> void:
    draw_string(ThemeDB.fallback_font, Vector2(size.x - 28.0, 30.0), "N", HORIZONTAL_ALIGNMENT_CENTER, -1, 16, Color(0.95,0.96,0.88))
    draw_line(Vector2(size.x - 28.0, 38.0), Vector2(size.x - 28.0, 56.0), Color(0.95,0.96,0.88), 2.0)
    draw_string(ThemeDB.fallback_font, Vector2(16.0,22.0), "KEY  •  AMBER EXPRESSWAY  •  PALE ARTERIAL  •  TEAL LOCAL  •  PURPLE RAIL  •  BLUE WATER", HORIZONTAL_ALIGNMENT_LEFT, size.x - 80.0, 10, Color(0.90,0.93,0.86,0.88))

func _draw_scale(scale_factor: float) -> void:
    var metres := 100.0
    var length := metres * scale_factor
    if length > size.x * 0.42:
        metres = 25.0
        length = metres * scale_factor
    draw_line(Vector2(18, size.y - 24), Vector2(18 + length, size.y - 24), Color(0.92,0.94,0.88), 2.0)
    draw_line(Vector2(18,size.y - 29), Vector2(18,size.y - 19), Color(0.92,0.94,0.88), 2.0)
    draw_line(Vector2(18+length,size.y - 29), Vector2(18+length,size.y - 19), Color(0.92,0.94,0.88), 2.0)
    draw_string(ThemeDB.fallback_font, Vector2(18,size.y - 31), str(int(metres)) + " m", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.92,0.94,0.88))

func _screen_to_world(point: Vector2) -> Vector3:
    var fit := minf(size.x / 1600.0, size.y / 1600.0)
    var scale_factor := fit * zoom
    if scale_factor <= 0.0001: return Vector3.ZERO
    var world := (point - size * 0.5 + focus_position * scale_factor) / scale_factor
    return Vector3(world.x,0.0,world.y)

func _nearest_marker(screen_point: Vector2) -> Dictionary:
    var fit := minf(size.x / 1600.0, size.y / 1600.0)
    var origin := size * 0.5 - focus_position * fit * zoom
    var nearest: Dictionary = {}
    var best := 20.0
    for marker in map_data.get("landmarks", []):
        var marker_name := str(marker.get("name","")).to_lower()
        if not search_filter.is_empty() and not marker_name.contains(search_filter):
            continue
        var point := _map_point(marker.get("position", Vector3.ZERO), origin, fit * zoom)
        var distance := point.distance_to(screen_point)
        if distance < best:
            best = distance
            nearest = marker
    return nearest

func _gui_input(event: InputEvent) -> void:
    if event is InputEventMouseButton:
        if event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed:
            zoom_by(1.16)
            accept_event()
        elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed:
            zoom_by(0.86)
            accept_event()
        elif event.button_index == MOUSE_BUTTON_LEFT:
            if event.pressed:
                _mouse_dragging = true
                _last_pointer = event.position
                _tap_origin = event.position
            else:
                _mouse_dragging = false
                if event.position.distance_to(_tap_origin) < 8.0:
                    _handle_tap(event.position)
                accept_event()
    elif event is InputEventMouseMotion and _mouse_dragging:
        var delta: Vector2 = event.position - _last_pointer
        _last_pointer = event.position
        focus_position -= delta / (minf(size.x / 1600.0, size.y / 1600.0) * zoom)
        accept_event()
        queue_redraw()
    elif event is InputEventScreenTouch:
        if event.pressed:
            _touches[event.index] = event.position
            _touch_moved[event.index] = false
            _tap_origin = event.position
            if _touches.size() == 2:
                var keys: Array = _touches.keys()
                _pinch_start_distance = Vector2(_touches[keys[0]]).distance_to(Vector2(_touches[keys[1]]))
                _pinch_start_zoom = zoom
        else:
            if _touches.size() == 1 and not bool(_touch_moved.get(event.index,false)):
                _handle_tap(event.position)
            _touches.erase(event.index)
            _touch_moved.erase(event.index)
        accept_event()
    elif event is InputEventScreenDrag:
        if _touches.has(event.index):
            var previous: Vector2 = _touches[event.index]
            if event.position.distance_to(previous) > 4.0:
                _touch_moved[event.index] = true
            _touches[event.index] = event.position
            if _touches.size() >= 2:
                var keys: Array = _touches.keys()
                var current_distance := Vector2(_touches[keys[0]]).distance_to(Vector2(_touches[keys[1]]))
                if _pinch_start_distance > 1.0:
                    zoom = clampf(_pinch_start_zoom * current_distance / _pinch_start_distance, 0.16, 5.0)
            else:
                var fit := minf(size.x / 1600.0, size.y / 1600.0)
                focus_position -= (event.position - previous) / (fit * zoom)
            accept_event()
            queue_redraw()

func _handle_tap(point: Vector2) -> void:
    map_tapped.emit()
    var marker := _nearest_marker(point)
    if not marker.is_empty():
        selected_location = marker
        location_selected.emit(marker)
    else:
        destination_position = _screen_to_world(point)
        destination_selected.emit(destination_position)
    queue_redraw()
