extends Node3D
class_name MwangazaTransportInfrastructure
## Collision-backed eastern bypass flyover and transport furniture. Built once with the persistent world.

const Network = preload("res://scripts/transport_network.gd")
const MeshBoundsUtils = preload("res://scripts/mesh_bounds_utils.gd")
const SIGNAL_ASSET := "res://assets/external/packs/voxel-city-districts/voxel-city-districts-traffic-signal-20c5e7c5.glb"
const BUS_SHELTER_ASSET := "res://assets/external/packs/voxel-city-districts/voxel-city-districts-bus-shelter-7afe36b9.glb"

func _ready() -> void:
    name = "MwangazaTransportInfrastructure"
    _build_eastern_bypass_flyover()
    _build_cbd_crossings()
    _build_core_signals()
    _build_bus_stop_assets()

func _deck_height(z_value: float) -> float:
    if z_value < 445.0:
        return 5.5 * smoothstep(320.0,445.0,z_value)
    if z_value > 515.0:
        return 5.5 * (1.0 - smoothstep(515.0,640.0,z_value))
    return 5.5

func _build_eastern_bypass_flyover() -> void:
    var flyover := Node3D.new()
    flyover.name = "MwangazaEasternBypassFlyover"
    flyover.add_to_group("transport_flyovers")
    add_child(flyover)
    const SEGMENTS: int = 32
    for index in range(SEGMENTS):
        var z_start := 320.0 + 320.0 * float(index) / float(SEGMENTS)
        var z_end := 320.0 + 320.0 * float(index + 1) / float(SEGMENTS)
        var y_start := _deck_height(z_start)
        var y_end := _deck_height(z_end)
        var delta := Vector3(0.0, y_end - y_start, z_end - z_start)
        var length := delta.length()
        var midpoint := Vector3(480.0, (y_start + y_end) * 0.5, (z_start + z_end) * 0.5)
        var body := StaticBody3D.new()
        body.name = "FlyoverDeckSegment_%02d" % index
        body.position = midpoint
        body.rotation.x = -atan2(delta.y, delta.z)
        body.collision_layer = 1
        body.collision_mask = 1
        body.add_to_group("transport_flyover_surfaces")
        var deck_mesh := BoxMesh.new()
        deck_mesh.size = Vector3(10.0, 0.48, length + 0.18)
        var deck := MeshInstance3D.new()
        deck.mesh = deck_mesh
        deck.material_override = _material(Color(0.075,0.085,0.092))
        body.add_child(deck)
        var deck_collision := CollisionShape3D.new()
        var deck_shape := BoxShape3D.new()
        deck_shape.size = deck_mesh.size
        deck_collision.shape = deck_shape
        body.add_child(deck_collision)
        flyover.add_child(body)
        for side in [-1.0, 1.0]:
            var rail := StaticBody3D.new()
            rail.name = "FlyoverCrashBarrier"
            rail.position = midpoint + Vector3(side * 5.15, 0.58, 0.0)
            rail.rotation.x = body.rotation.x
            rail.collision_layer = 1
            rail.collision_mask = 1
            rail.add_to_group("transport_flyover_barriers")
            var rail_mesh := BoxMesh.new()
            rail_mesh.size = Vector3(0.22, 0.85, length * 0.96)
            var rail_visual := MeshInstance3D.new()
            rail_visual.mesh = rail_mesh
            rail_visual.material_override = _material(Color(0.48,0.52,0.51))
            rail.add_child(rail_visual)
            var rail_collision := CollisionShape3D.new()
            var rail_shape := BoxShape3D.new()
            rail_shape.size = rail_mesh.size
            rail_collision.shape = rail_shape
            rail.add_child(rail_collision)
            flyover.add_child(rail)
    _add_ready_made_flyover_module(flyover)
    # Portal piers stand just outside the 14 m ground carriageway, preserving
    # a 5 m minimum vehicle clearance beneath the bypass deck.
    for z_value in [455.0,505.0]:
        var deck_y := _deck_height(z_value)
        for x_value in [471.5,488.5]:
            var pier := StaticBody3D.new()
            pier.name = "FlyoverSupportPier"
            pier.position = Vector3(x_value, (deck_y - 0.48) * 0.5, z_value)
            pier.collision_layer = 1
            pier.collision_mask = 1
            pier.add_to_group("transport_flyover_supports")
            var pier_mesh := BoxMesh.new()
            pier_mesh.size = Vector3(0.8, maxf(0.5, deck_y - 0.48), 0.9)
            var pier_visual := MeshInstance3D.new()
            pier_visual.mesh = pier_mesh
            pier_visual.material_override = _material(Color(0.48,0.49,0.47))
            pier.add_child(pier_visual)
            var pier_collision := CollisionShape3D.new()
            var pier_shape := BoxShape3D.new()
            pier_shape.size = pier_mesh.size
            pier_collision.shape = pier_shape
            pier.add_child(pier_collision)
            flyover.add_child(pier)
    _add_flyover_sign(Vector3(480.0, 0.0, 360.0), "EASTERN BYPASS\nFLYOVER")
    _add_flyover_sign(Vector3(480.0, 0.0, 600.0), "EASTERN BYPASS\nFLYOVER")

func _add_ready_made_flyover_module(parent: Node3D) -> void:
    # The CC0 30 m elevated expressway module supplies authentic deck,
    # shoulders, barriers and lamps. A matching simple collision deck remains
    # authoritative for reliable mobile physics.
    var asset_path := "res://assets/external/roads/elevated-expressway-straight.glb"
    if not ResourceLoader.exists(asset_path):
        return
    var packed := load(asset_path) as PackedScene
    if packed == null:
        return
    var model := packed.instantiate() as Node3D
    if model == null:
        return
    var bounds: AABB = MeshBoundsUtils.get_local_bounds(model)
    if bounds.size.y <= 0.1 or maxf(bounds.size.x, bounds.size.z) <= 0.1:
        model.queue_free()
        return
    var scale_factor := 5.5 / bounds.size.y
    var yaw := PI * 0.5 if bounds.size.x > bounds.size.z else 0.0
    model.rotation.y = yaw
    model.scale = Vector3.ONE * scale_factor
    var rotated_center: Vector3 = Basis(Vector3.UP, yaw) * bounds.get_center()
    model.position = Vector3(480.0 - rotated_center.x * scale_factor, 0.24 - bounds.position.y * scale_factor, 480.0 - rotated_center.z * scale_factor)
    model.name = "ReadyMadeCC0ElevatedExpresswayModule"
    model.add_to_group("transport_ready_made_road_assets")
    model.set_meta("source_asset", asset_path)
    parent.add_child(model)

func _add_flyover_sign(position_value: Vector3, caption: String) -> void:
    var post := StaticBody3D.new()
    post.name = "KENIYAA_FlyoverSignPost"
    post.position = position_value + Vector3(8.5, 2.1, 0.0)
    var post_mesh := BoxMesh.new()
    post_mesh.size = Vector3(0.16, 4.2, 0.16)
    var post_visual := MeshInstance3D.new()
    post_visual.mesh = post_mesh
    post_visual.material_override = _material(Color(0.28,0.31,0.30))
    post.add_child(post_visual)
    var post_collision := CollisionShape3D.new()
    var post_shape := BoxShape3D.new()
    post_shape.size = post_mesh.size
    post_collision.shape = post_shape
    post.add_child(post_collision)
    add_child(post)
    var board := MeshInstance3D.new()
    var board_mesh := BoxMesh.new()
    board_mesh.size = Vector3(4.5, 1.3, 0.12)
    board.mesh = board_mesh
    board.position = position_value + Vector3(8.5, 3.8, 0.0)
    board.material_override = _material(Color(0.025,0.25,0.15))
    add_child(board)
    var label := Label3D.new()
    label.text = caption + "\nREPUBLIC OF KENIYAA"
    label.font_size = 26
    label.pixel_size = 0.012
    label.position = board.position + Vector3(0.0,0.0,0.08)
    label.modulate = Color(1.0,1.0,0.94)
    add_child(label)

func _build_cbd_crossings() -> void:
    # Raised-free, flush zebra markings at the four core approaches.
    for z_value in [-12.0, 12.0]:
        for stripe in range(8):
            var mark := MeshInstance3D.new()
            var box := BoxMesh.new()
            box.size = Vector3(0.8, 0.025, 0.32)
            mark.mesh = box
            mark.position = Vector3(-3.2 + float(stripe) * 0.92, 0.073, z_value)
            mark.material_override = _material(Color(0.92,0.91,0.82))
            mark.add_to_group("pedestrian_crossing_markings")
            add_child(mark)

func _build_core_signals() -> void:
    if not ResourceLoader.exists(SIGNAL_ASSET):
        return
    var packed := load(SIGNAL_ASSET) as PackedScene
    if packed == null:
        return
    for position_value in [Vector3(-6.8,0.0,-6.8), Vector3(6.8,0.0,-6.8), Vector3(-6.8,0.0,6.8), Vector3(6.8,0.0,6.8)]:
        var signal_model := packed.instantiate() as Node3D
        if signal_model == null:
            continue
        signal_model.name = "MwangazaCBDTrafficSignal"
        signal_model.position = position_value
        signal_model.scale = Vector3.ONE * 1.15
        signal_model.add_to_group("transport_traffic_signals")
        signal_model.set_meta("junction_id", "cbd_central_four_way")
        add_child(signal_model)

func _build_bus_stop_assets() -> void:
    if not ResourceLoader.exists(BUS_SHELTER_ASSET):
        return
    var packed := load(BUS_SHELTER_ASSET) as PackedScene
    if packed == null:
        return
    for stop in [Vector3(-38.0,0.0,30.0), Vector3(38.0,0.0,-30.0)]:
        var shelter := packed.instantiate() as Node3D
        if shelter == null:
            continue
        shelter.name = "MwangazaCentralBusStopShelter"
        shelter.position = stop
        shelter.scale = Vector3.ONE * 1.0
        shelter.add_to_group("transport_bus_stops")
        add_child(shelter)

func _material(color: Color) -> StandardMaterial3D:
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    material.roughness = 0.88
    return material
