extends Node3D
class_name MwangazaHighwayNetwork

const TransportNetwork = preload("res://scripts/transport_network.gd")

const RAMP_WIDTH: float = 8.0
const ROAD_COLOR := Color(0.055, 0.065, 0.075)
const MARK_COLOR := Color(0.92, 0.91, 0.82)
const RAIL_COLOR := Color(0.48, 0.51, 0.50)

var ramp_paths: Array[Array] = []
var expressway_traffic_paths: Array[Array] = []

func _ready() -> void:
    name = "HighwayInterchanges"
    _build_ramps()
    _build_expressway_traffic_paths()
    _build_interchange_signs()

func get_ramp_count() -> int:
    return ramp_paths.size()


func _build_expressway_traffic_paths() -> void:
    # The traffic system and future map share the exact lane endpoints.
    expressway_traffic_paths.clear()
    for route_data in TransportNetwork.get_highway_routes():
        expressway_traffic_paths.append([route_data["from"], route_data["to"]])

func _build_ramps() -> void:
    # Physical ramp geometry and traffic routes consume the same master path data.
    ramp_paths.clear()
    for route_value in TransportNetwork.get_ramp_routes():
        var route: Array[Vector3] = []
        for point_value in route_value:
            route.append(point_value)
        ramp_paths.append(route)
    for ramp_index in range(ramp_paths.size()):
        _build_ramp(ramp_paths[ramp_index], ramp_index)

func _build_ramp(points: Array[Vector3], ramp_index: int) -> void:
    for point_index in range(points.size() - 1):
        var start: Vector3 = points[point_index]
        var finish: Vector3 = points[point_index + 1]
        var delta: Vector3 = finish - start
        var segment_length: float = delta.length()
        if segment_length < 0.1:
            continue
        var yaw: float = atan2(delta.x, delta.z)
        var midpoint: Vector3 = (start + finish) * 0.5
        _add_road_segment(midpoint, segment_length + 0.8, yaw, ramp_index, point_index)
        _add_ramp_markings(midpoint, segment_length, yaw)
        _add_guardrails(midpoint, segment_length, yaw, delta.normalized(), ramp_index, point_index)

func _add_road_segment(midpoint: Vector3, length: float, yaw: float, ramp_index: int, segment_index: int) -> void:
    var body := StaticBody3D.new()
    body.name = "HighwayRampSurface_%02d_%02d" % [ramp_index, segment_index]
    body.position = Vector3(midpoint.x, 0.045, midpoint.z)
    body.rotation.y = yaw
    body.collision_layer = 1
    body.collision_mask = 1
    body.add_to_group("highway_ramp_surfaces")
    var mesh := MeshInstance3D.new()
    var box := BoxMesh.new()
    box.size = Vector3(RAMP_WIDTH, 0.16, length)
    mesh.mesh = box
    mesh.material_override = _material(ROAD_COLOR)
    body.add_child(mesh)
    var collision := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = Vector3(RAMP_WIDTH, 0.16, length)
    collision.shape = shape
    body.add_child(collision)
    add_child(body)

func _add_ramp_markings(midpoint: Vector3, length: float, yaw: float) -> void:
    for side in [-1.0, 1.0]:
        var edge := MeshInstance3D.new()
        var edge_mesh := BoxMesh.new()
        edge_mesh.size = Vector3(0.13, 0.025, length * 0.94)
        edge.mesh = edge_mesh
        edge.position = midpoint + Vector3(cos(yaw), 0.0, -sin(yaw)) * side * 3.45
        edge.position.y = 0.145
        edge.rotation.y = yaw
        edge.material_override = _material(MARK_COLOR)
        add_child(edge)
    var dash_count: int = maxi(1, int(length / 5.5))
    for dash_index in range(dash_count):
        var dash := MeshInstance3D.new()
        var dash_mesh := BoxMesh.new()
        dash_mesh.size = Vector3(0.12, 0.025, 1.8)
        dash.mesh = dash_mesh
        var along: float = (float(dash_index) + 0.5) / float(dash_count) - 0.5
        dash.position = midpoint + Vector3(sin(yaw), 0.0, cos(yaw)) * along * length
        dash.position.y = 0.148
        dash.rotation.y = yaw
        dash.material_override = _material(MARK_COLOR)
        add_child(dash)

func _add_guardrails(midpoint: Vector3, length: float, yaw: float, direction: Vector3, ramp_index: int, segment_index: int) -> void:
    var side_vector := Vector3(direction.z, 0.0, -direction.x)
    # The first ramp segment meets the CBD street at its start point. Keep a
    # deliberate vehicle-clearance opening at that merge: a full-length rail
    # here projects into the perpendicular city lane and blocks through traffic.
    # The remaining rail still protects the ramp immediately beyond the merge.
    var rail_midpoint := midpoint
    var rail_length: float = length * 0.78
    if segment_index == 0:
        rail_length = minf(rail_length, length * 0.35)
        rail_midpoint += direction * (length * 0.30)
    elif segment_index == 2:
        # This final connector segment merges directly into a live expressway
        # carriageway. A full-length end rail projects into the through lane
        # at the four interchange corners, trapping expressway traffic.
        # Leave the merge throat open; the preceding segment retains ramp-side
        # protection and the expressway's own median/outer rails protect lanes.
        return
    for side in [-1.0, 1.0]:
        var rail := StaticBody3D.new()
        rail.name = "HighwayRampGuardrail"
        rail.position = rail_midpoint + side_vector * side * (RAMP_WIDTH * 0.5 + 0.55)
        rail.position.y = 0.42
        rail.rotation.y = yaw
        rail.collision_layer = 1
        rail.collision_mask = 1
        rail.add_to_group("highway_ramp_barriers")
        var rail_mesh := MeshInstance3D.new()
        var rail_box := BoxMesh.new()
        rail_box.size = Vector3(0.20, 0.68, rail_length)
        rail_mesh.mesh = rail_box
        rail_mesh.material_override = _material(RAIL_COLOR)
        rail.add_child(rail_mesh)
        var rail_collision := CollisionShape3D.new()
        var rail_shape := BoxShape3D.new()
        rail_shape.size = rail_box.size
        rail_collision.shape = rail_shape
        rail.add_child(rail_collision)
        add_child(rail)

func _build_interchange_signs() -> void:
    var sign_positions: Array[Vector3] = [
        Vector3(-61.0, 0.0, -52.0), Vector3(61.0, 0.0, -52.0),
        Vector3(-61.0, 0.0, 52.0), Vector3(61.0, 0.0, 52.0)
    ]
    for sign_index in range(sign_positions.size()):
        var post := MeshInstance3D.new()
        var post_mesh := BoxMesh.new()
        post_mesh.size = Vector3(0.18, 3.8, 0.18)
        post.mesh = post_mesh
        post.position = sign_positions[sign_index] + Vector3(0.0, 1.9, 0.0)
        post.material_override = _material(Color(0.36, 0.39, 0.38))
        add_child(post)
        var board := MeshInstance3D.new()
        var board_mesh := BoxMesh.new()
        board_mesh.size = Vector3(4.2, 1.35, 0.16)
        board.mesh = board_mesh
        board.position = sign_positions[sign_index] + Vector3(0.0, 3.55, 0.0)
        board.material_override = _material(Color(0.035, 0.24, 0.15))
        add_child(board)
        var label := Label3D.new()
        label.text = "MWANGAZA\nEXPRESSWAY"
        label.font_size = 30
        label.pixel_size = 0.012
        label.position = sign_positions[sign_index] + Vector3(0.0, 3.55, 0.095)
        label.modulate = Color(1.0, 1.0, 0.92)
        add_child(label)

func _material(color: Color) -> StandardMaterial3D:
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    material.roughness = 0.82
    return material
