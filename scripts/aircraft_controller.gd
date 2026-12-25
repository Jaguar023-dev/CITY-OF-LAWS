extends RigidBody3D
class_name AircraftController
## Force-based flight model: thrust, gravity, lift, drag and aerodynamic control
## are integrated by Godot physics. It is intentionally not a spline/animation mover.

const Catalog = preload("res://scripts/aircraft_catalog.gd")
@export var profile_id: String = "light_trainer"
@export var player_operated: bool = true

var profile: Dictionary = {}
var throttle: float = 0.0
var engine_running: bool = false
var gear_down: bool = true
var flap_setting: float = 0.0
var brake_applied: bool = true
var pilot: Node3D
var _pilot_saved_collision_layer: int = 0
var _pilot_saved_collision_mask: int = 0
var _pilot_collision_state_saved: bool = false
var cockpit_camera: Camera3D
var external_camera: Camera3D
var model_root: Node3D
var interaction_area: Area3D
var hud_layer: CanvasLayer
var hud_label: Label
var aviation_touch_controls: Control
var camera_mode: int = 0
var ground_contact: bool = true
var airspeed: float = 0.0
var altitude: float = 0.0
var vertical_speed: float = 0.0
var heading_degrees: float = 0.0
var _last_altitude: float = 0.0
var _hud_clock: float = 0.0
var _rotor: Node3D
var _propeller: Node3D
var _rotors: Array[Node3D] = []
var _propellers: Array[Node3D] = []
var _tail_rotor: Node3D
var _gear_visual: Node3D
var _gear_nodes: Array[Node3D] = []
var _gear_collision_shapes: Array[CollisionShape3D] = []
var _flap_pivots: Array[Node3D] = []
var _model_flaps: Array[Node3D] = []
var _aileron_left: Node3D
var _aileron_right: Node3D
var _elevator: Node3D
var _rudder: Node3D
var lod_model_root: Node3D
var engine_audio: AudioStreamPlayer3D

func configure(id: String, operated: bool = true) -> void:
    profile_id = id
    player_operated = operated

func _ready() -> void:
    profile = Catalog.get_profile(profile_id)
    if profile.is_empty():
        push_error("Unknown aircraft profile: " + profile_id)
        queue_free()
        return
    mass = float(profile.get("mass", 1200.0))
    gear_down = bool(profile.get("gear", true))
    gravity_scale = 1.0
    linear_damp = 0.12
    angular_damp = 1.6
    # Landing wheels are collision cylinders rigidly attached to this RigidBody3D,
    # not WheelJoint3D assemblies. Keep their runway rolling resistance low so
    # the aircraft can taxi; braking is applied explicitly and mass-scaled below.
    var ground_contact_material := PhysicsMaterial.new()
    ground_contact_material.friction = 0.001
    ground_contact_material.rough = false
    ground_contact_material.bounce = 0.0
    physics_material_override = ground_contact_material
    can_sleep = false
    contact_monitor = true
    max_contacts_reported = 8
    collision_layer = 2
    collision_mask = 7
    add_to_group("airport_aircraft")
    if player_operated:
        add_to_group("playable_aircraft")
    else:
        freeze = true
    _build_airframe()
    _build_interaction()
    _build_cameras()
    _build_hud()
    engine_audio = AudioStreamPlayer3D.new()
    engine_audio.name = "AircraftEngineAudio"
    engine_audio.volume_db = -8.0
    engine_audio.max_distance = 240.0
    engine_audio.unit_size = 18.0
    if ResourceLoader.exists("res://assets/audio/vehicle_engine.wav"):
        engine_audio.stream = load("res://assets/audio/vehicle_engine.wav")
    add_child(engine_audio)
    _last_altitude = global_position.y
    set_physics_process(true)
    set_process(true)

func _build_airframe() -> void:
    var asset_path := str(profile.get("asset", ""))
    if ResourceLoader.exists(asset_path):
        var packed := load(asset_path) as PackedScene
        if packed != null:
            model_root = packed.instantiate() as Node3D
            if model_root != null:
                model_root.name = "AircraftModel"
                model_root.scale = Vector3.ONE * float(profile.get("scale", 1.0))
                add_child(model_root)
                for visual_node in model_root.find_children("*", "VisualInstance3D", true, false):
                    var visual := visual_node as VisualInstance3D
                    visual.layers = 2
                var model_nodes := model_root.find_children("*", "Node3D", true, false)
                for model_node in model_nodes:
                    var node_3d := model_node as Node3D
                    if node_3d == null:
                        continue
                    var node_name := node_3d.name.to_lower().replace("-", "_").replace(" ", "_")
                    if node_name.contains("tail") and node_name.contains("rotor"):
                        _tail_rotor = node_3d
                    elif node_name.contains("rotor") and not _rotors.has(node_3d):
                        _rotors.append(node_3d)
                    if (node_name.contains("propeller") or node_name.begins_with("prop_")) and not _propellers.has(node_3d):
                        _propellers.append(node_3d)
                    if node_name.contains("gear") and (node_name.contains("main") or node_name.contains("nose") or node_name.contains("wheel")) and not _gear_nodes.has(node_3d):
                        _gear_nodes.append(node_3d)
                    if node_name.contains("flap") and not _model_flaps.has(node_3d):
                        _model_flaps.append(node_3d)
                _rotor = _rotors[0] if not _rotors.is_empty() else null
                _propeller = _propellers[0] if not _propellers.is_empty() else null
                _gear_visual = _find_named_node(model_root, ["landinggear", "landing_gear", "gear"])
                _aileron_left = _find_named_node(model_root, ["aileron_l", "left_aileron", "aileronleft", "elevon_l"])
                _aileron_right = _find_named_node(model_root, ["aileron_r", "right_aileron", "aileronright", "elevon_r"])
                _elevator = _find_named_node(model_root, ["elevator", "stabilator", "tailplane"])
                _rudder = _find_named_node(model_root, ["rudder"])
                if bool(profile.get("helicopter", false)) and _rotors.is_empty():
                    _build_procedural_rotor()
                elif bool(profile.get("helicopter", false)) and _tail_rotor == null:
                    _build_procedural_tail_rotor()
                if _propellers.is_empty() and int(profile.get("propeller_count", 0)) > 0:
                    _build_procedural_propeller()
                if bool(profile.get("flaps", false)) and _model_flaps.is_empty():
                    _build_procedural_flaps()
                var lod_path := str(profile.get("lod_asset", ""))
                if not lod_path.is_empty() and ResourceLoader.exists(lod_path):
                    var lod_packed := load(lod_path) as PackedScene
                    if lod_packed != null:
                        lod_model_root = lod_packed.instantiate() as Node3D
                        if lod_model_root != null:
                            lod_model_root.name = "AircraftLOD2"
                            lod_model_root.scale = model_root.scale
                            add_child(lod_model_root)
                            for lod_visual_node in lod_model_root.find_children("*", "VisualInstance3D", true, false):
                                var lod_visual := lod_visual_node as VisualInstance3D
                                lod_visual.layers = 2
                                var lod_geometry := lod_visual_node as GeometryInstance3D
                                if lod_geometry != null:
                                    lod_geometry.visibility_range_begin = 260.0
                                    lod_geometry.visibility_range_end = 900.0
                            for near_visual_node in model_root.find_children("*", "VisualInstance3D", true, false):
                                var near_geometry := near_visual_node as GeometryInstance3D
                                if near_geometry != null:
                                    near_geometry.visibility_range_end = 260.0
    else:
        push_error("Aircraft asset missing: " + asset_path)
    var body_shape := CollisionShape3D.new()
    body_shape.name = "AircraftHullCollision"
    var capsule := CapsuleShape3D.new()
    capsule.radius = float(profile.get("hull_radius", 1.15 if bool(profile.get("helicopter", false)) else 1.55))
    capsule.height = float(profile.get("hull_length", 7.0 if bool(profile.get("helicopter", false)) else 12.0))
    body_shape.shape = capsule
    body_shape.rotation.x = PI * 0.5
    add_child(body_shape)
    var wing_span := float(profile.get("wing_span", 0.0))
    if wing_span > 0.0 and not bool(profile.get("helicopter", false)):
        var wing_collision := CollisionShape3D.new()
        wing_collision.name = "AircraftWingCollision"
        var wing_box := BoxShape3D.new()
        wing_box.size = Vector3(wing_span, 0.55, float(profile.get("wing_chord", 5.0)))
        wing_collision.shape = wing_box
        wing_collision.position = Vector3(0.0, -0.05, 0.35)
        add_child(wing_collision)
    if bool(profile.get("helicopter", false)):
        if _gear_visual == null:
            _build_helicopter_skids()
        if _gear_collision_shapes.is_empty():
            _build_helicopter_skid_collisions()
    else:
        if _gear_visual == null:
            _build_landing_gear_visual()
        if _gear_collision_shapes.is_empty():
            _build_landing_gear_collisions()
    if model_root == null:
        var placeholder := MeshInstance3D.new()
        placeholder.name = "MissingAircraftAssetDiagnostic"
        var mesh := BoxMesh.new()
        mesh.size = Vector3(2.5, 1.2, 7.0)
        placeholder.mesh = mesh
        placeholder.material_override = _diagnostic_material()
        add_child(placeholder)

func _build_procedural_rotor() -> void:
    _rotor = Node3D.new()
    _rotor.name = "ProceduralMainRotor"
    _rotor.position = Vector3(0.0, float(profile.get("rotor_height", 2.2)), 0.0)
    add_child(_rotor)
    _rotors.append(_rotor)
    var blade_count := int(profile.get("rotor_blade_count", 4))
    var blade_length := float(profile.get("rotor_diameter", 12.0)) * 0.5
    for blade_index in range(blade_count):
        var blade := MeshInstance3D.new()
        blade.name = "RotorBlade_%d" % blade_index
        blade.layers = 2
        var mesh := BoxMesh.new()
        mesh.size = Vector3(blade_length, 0.10, 0.22)
        blade.mesh = mesh
        blade.rotation.y = float(blade_index) * TAU / float(blade_count)
        blade.material_override = _gear_material(Color(0.14, 0.16, 0.17))
        _rotor.add_child(blade)
    _tail_rotor = Node3D.new()
    _tail_rotor.name = "ProceduralTailRotor"
    _tail_rotor.position = Vector3(0.65, 0.9, float(profile.get("tail_rotor_z", 4.2)))
    add_child(_tail_rotor)
    for blade_index in range(2):
        var tail_blade := MeshInstance3D.new()
        tail_blade.name = "TailRotorBlade_%d" % blade_index
        tail_blade.layers = 2
        var tail_mesh := BoxMesh.new()
        tail_mesh.size = Vector3(0.12, 1.8, 0.14)
        tail_blade.mesh = tail_mesh
        tail_blade.rotation.x = float(blade_index) * PI * 0.5
        tail_blade.material_override = _gear_material(Color(0.12, 0.14, 0.16))
        _tail_rotor.add_child(tail_blade)

func _build_procedural_tail_rotor() -> void:
    _tail_rotor = Node3D.new()
    _tail_rotor.name = "ProceduralTailRotor"
    _tail_rotor.position = Vector3(0.65, 0.9, float(profile.get("tail_rotor_z", 4.2)))
    add_child(_tail_rotor)
    for blade_index in range(2):
        var tail_blade := MeshInstance3D.new()
        tail_blade.name = "TailRotorBlade_%d" % blade_index
        tail_blade.layers = 2
        var tail_mesh := BoxMesh.new()
        tail_mesh.size = Vector3(0.12, 1.8, 0.14)
        tail_blade.mesh = tail_mesh
        tail_blade.rotation.x = float(blade_index) * PI * 0.5
        tail_blade.material_override = _gear_material(Color(0.12, 0.14, 0.16))
        _tail_rotor.add_child(tail_blade)

func _build_procedural_propeller() -> void:
    var count := maxi(1, int(profile.get("propeller_count", 1)))
    var positions: Array[Vector3] = []
    if count == 1:
        positions.append(Vector3(0.0, 0.15, -4.0))
    elif count == 2:
        positions.append(Vector3(-3.2, 0.15, -2.8))
        positions.append(Vector3(3.2, 0.15, -2.8))
    else:
        positions.append(Vector3(-10.0, 0.15, -2.5))
        positions.append(Vector3(-5.0, 0.15, -2.5))
        positions.append(Vector3(5.0, 0.15, -2.5))
        positions.append(Vector3(10.0, 0.15, -2.5))
    for prop_index in range(mini(count, positions.size())):
        var propeller := Node3D.new()
        propeller.name = "ProceduralPropeller_%d" % prop_index
        propeller.position = positions[prop_index]
        add_child(propeller)
        _propellers.append(propeller)
        for blade_index in range(2):
            var blade := MeshInstance3D.new()
            blade.name = "PropellerBlade_%d" % blade_index
            blade.layers = 2
            var mesh := BoxMesh.new()
            mesh.size = Vector3(float(profile.get("propeller_diameter", 2.7)), 0.14, 0.09)
            blade.mesh = mesh
            blade.rotation.z = float(blade_index) * PI * 0.5
            blade.material_override = _gear_material(Color(0.10, 0.12, 0.14))
            propeller.add_child(blade)
    _propeller = _propellers[0] if not _propellers.is_empty() else null

func _build_procedural_flaps() -> void:
    for side in [-1.0, 1.0]:
        var pivot := Node3D.new()
        pivot.name = "ProceduralFlap_" + ("Left" if side < 0.0 else "Right")
        pivot.position = Vector3(side * 2.0, 0.0, 0.85)
        add_child(pivot)
        var flap := MeshInstance3D.new()
        flap.layers = 2
        var mesh := BoxMesh.new()
        mesh.size = Vector3(1.65, 0.12, 0.48)
        flap.mesh = mesh
        flap.position.z = 0.22
        flap.material_override = _gear_material(Color(0.32, 0.35, 0.38))
        pivot.add_child(flap)
        _flap_pivots.append(pivot)

func _build_landing_gear_visual() -> void:
    _gear_visual = Node3D.new()
    _gear_visual.name = "ProceduralLandingGear"
    add_child(_gear_visual)
    var hull_radius := float(profile.get("hull_radius", 1.55))
    var hull_length := float(profile.get("hull_length", 12.0))
    var wheel_y := -hull_radius + 0.16
    var wheel_track := maxf(1.1, hull_radius * 1.2)
    var main_gear_z := hull_length * 0.16
    var nose_gear_z := -hull_length * 0.24
    for wheel_position in [Vector3(-wheel_track, wheel_y, main_gear_z), Vector3(wheel_track, wheel_y, main_gear_z), Vector3(0.0, wheel_y, nose_gear_z)]:
        var strut := MeshInstance3D.new()
        strut.layers = 2
        var strut_mesh := CylinderMesh.new()
        strut_mesh.top_radius = 0.055
        strut_mesh.bottom_radius = 0.055
        strut_mesh.height = maxf(0.42, hull_radius - 0.2)
        strut.mesh = strut_mesh
        strut.position = wheel_position + Vector3(0.0, strut_mesh.height * 0.5, 0.0)
        strut.material_override = _gear_material(Color(0.34, 0.36, 0.38))
        _gear_visual.add_child(strut)
        var wheel := MeshInstance3D.new()
        wheel.layers = 2
        var wheel_mesh := CylinderMesh.new()
        wheel_mesh.top_radius = 0.28
        wheel_mesh.bottom_radius = 0.28
        wheel_mesh.height = 0.16
        wheel.mesh = wheel_mesh
        wheel.rotation.z = PI * 0.5
        wheel.position = wheel_position
        wheel.material_override = _gear_material(Color(0.055, 0.06, 0.065))
        _gear_visual.add_child(wheel)
        var wheel_collision := CollisionShape3D.new()
        wheel_collision.name = "LandingGearWheelCollision"
        var wheel_cylinder := CylinderShape3D.new()
        wheel_cylinder.radius = 0.28
        wheel_cylinder.height = 0.16
        wheel_collision.shape = wheel_cylinder
        wheel_collision.rotation.z = PI * 0.5
        wheel_collision.position = wheel_position
        wheel_collision.disabled = not gear_down
        add_child(wheel_collision)
        _gear_collision_shapes.append(wheel_collision)
    _gear_visual.visible = gear_down


func _build_landing_gear_collisions() -> void:
    var hull_radius := float(profile.get("hull_radius", 1.55))
    var hull_length := float(profile.get("hull_length", 12.0))
    var wheel_y := -hull_radius + 0.16
    var wheel_track := maxf(1.1, hull_radius * 1.2)
    var main_gear_z := hull_length * 0.16
    var nose_gear_z := -hull_length * 0.24
    for wheel_position in [Vector3(-wheel_track, wheel_y, main_gear_z), Vector3(wheel_track, wheel_y, main_gear_z), Vector3(0.0, wheel_y, nose_gear_z)]:
        var wheel_collision := CollisionShape3D.new()
        wheel_collision.name = "LandingGearWheelCollision"
        var wheel_cylinder := CylinderShape3D.new()
        wheel_cylinder.radius = 0.28
        wheel_cylinder.height = 0.16
        wheel_collision.shape = wheel_cylinder
        wheel_collision.rotation.z = PI * 0.5
        wheel_collision.position = wheel_position
        wheel_collision.disabled = not gear_down
        add_child(wheel_collision)
        _gear_collision_shapes.append(wheel_collision)

func _build_helicopter_skid_collisions() -> void:
    var hull_radius := float(profile.get("hull_radius", 1.8))
    var hull_length := float(profile.get("hull_length", 12.0))
    var skid_x := maxf(0.9, hull_radius * 0.72)
    var skid_y := -hull_radius - 0.02
    var skid_length := hull_length * 0.78
    for side in [-1.0, 1.0]:
        var skid_collision := CollisionShape3D.new()
        skid_collision.name = "HelicopterSkidCollision"
        var skid_box := BoxShape3D.new()
        skid_box.size = Vector3(0.17, 0.12, skid_length)
        skid_collision.shape = skid_box
        skid_collision.position = Vector3(side * skid_x, skid_y, 0.0)
        skid_collision.disabled = not gear_down
        add_child(skid_collision)
        _gear_collision_shapes.append(skid_collision)

func _build_helicopter_skids() -> void:
    _gear_visual = Node3D.new()
    _gear_visual.name = "ProceduralHelicopterSkids"
    add_child(_gear_visual)
    var hull_radius := float(profile.get("hull_radius", 1.8))
    var hull_length := float(profile.get("hull_length", 12.0))
    var skid_x := maxf(0.9, hull_radius * 0.72)
    var skid_y := -hull_radius - 0.02
    var skid_length := hull_length * 0.78
    for side in [-1.0, 1.0]:
        var rail := MeshInstance3D.new()
        rail.layers = 2
        var rail_mesh := CylinderMesh.new()
        rail_mesh.top_radius = 0.085
        rail_mesh.bottom_radius = 0.085
        rail_mesh.height = skid_length
        rail.mesh = rail_mesh
        rail.rotation.x = PI * 0.5
        rail.position = Vector3(side * skid_x, skid_y, 0.0)
        rail.material_override = _gear_material(Color(0.12, 0.14, 0.16))
        _gear_visual.add_child(rail)
        var skid_collision := CollisionShape3D.new()
        skid_collision.name = "HelicopterSkidCollision"
        var skid_box := BoxShape3D.new()
        skid_box.size = Vector3(0.17, 0.12, skid_length)
        skid_collision.shape = skid_box
        skid_collision.position = Vector3(side * skid_x, skid_y, 0.0)
        skid_collision.disabled = not gear_down
        add_child(skid_collision)
        _gear_collision_shapes.append(skid_collision)
        for fore_aft in [-1.0, 1.0]:
            var support := MeshInstance3D.new()
            support.layers = 2
            var support_mesh := CylinderMesh.new()
            support_mesh.top_radius = 0.055
            support_mesh.bottom_radius = 0.055
            support_mesh.height = maxf(0.45, hull_radius * 0.72)
            support.mesh = support_mesh
            support.position = Vector3(side * skid_x, -hull_radius * 0.52, fore_aft * hull_length * 0.23)
            support.material_override = _gear_material(Color(0.18, 0.20, 0.22))
            _gear_visual.add_child(support)
    _gear_visual.visible = gear_down

func _gear_material(tint: Color) -> StandardMaterial3D:
    var material := StandardMaterial3D.new()
    material.albedo_color = tint
    material.roughness = 0.82
    return material

func _build_interaction() -> void:
    interaction_area = Area3D.new()
    interaction_area.name = "PilotAccess"
    interaction_area.collision_layer = 8
    interaction_area.collision_mask = 0
    interaction_area.monitoring = false
    interaction_area.monitorable = true
    interaction_area.set_script(load("res://scripts/aircraft_interaction.gd"))
    var shape := CollisionShape3D.new()
    var sphere := SphereShape3D.new()
    sphere.radius = 3.5
    shape.shape = sphere
    interaction_area.add_child(shape)
    add_child(interaction_area)

func _build_cameras() -> void:
    cockpit_camera = Camera3D.new()
    cockpit_camera.name = "CockpitCamera"
    cockpit_camera.position = Vector3(0.0, 1.0, -1.1)
    cockpit_camera.current = false
    cockpit_camera.fov = 76.0
    cockpit_camera.cull_mask = 1
    add_child(cockpit_camera)
    external_camera = Camera3D.new()
    external_camera.name = "ExternalAircraftCamera"
    external_camera.position = Vector3(0.0, 7.0, 18.0)
    external_camera.rotation.x = deg_to_rad(-12.0)
    external_camera.current = false
    external_camera.fov = 70.0
    external_camera.cull_mask = 3
    add_child(external_camera)
    var panel := MeshInstance3D.new()
    panel.layers = 1
    panel.name = "CockpitInstrumentPanel"
    var panel_mesh := BoxMesh.new()
    panel_mesh.size = Vector3(1.65, 0.32, 0.10)
    panel.mesh = panel_mesh
    panel.position = Vector3(0.0, -0.58, -1.35)
    panel.material_override = _gear_material(Color(0.035, 0.045, 0.05))
    cockpit_camera.add_child(panel)

func _build_hud() -> void:
    hud_layer = CanvasLayer.new()
    hud_layer.name = "FlightHud"
    hud_layer.layer = 25
    add_child(hud_layer)
    hud_label = Label.new()
    hud_label.position = Vector2(18.0, 18.0)
    hud_label.add_theme_font_size_override("font_size", 18)
    hud_label.add_theme_color_override("font_color", Color(0.9, 0.96, 0.82))
    hud_label.add_theme_color_override("font_shadow_color", Color(0.02, 0.04, 0.05, 0.9))
    hud_label.add_theme_constant_override("shadow_offset_x", 2)
    hud_label.add_theme_constant_override("shadow_offset_y", 2)
    hud_layer.add_child(hud_label)
    if DisplayServer.is_touchscreen_available():
        aviation_touch_controls = Control.new()
        aviation_touch_controls.name = "AircraftTouchControls"
        aviation_touch_controls.set_script(load("res://scripts/aviation_touch_controls.gd"))
        hud_layer.add_child(aviation_touch_controls)
    hud_layer.visible = false

func interact(player: Node3D) -> void:
    if not player_operated or pilot != null or player == null:
        return
    if global_position.distance_to(player.global_position) > 8.0:
        return
    enter_cockpit(player)

func enter_cockpit(player: Node3D) -> bool:
    if pilot != null or player == null or not player.is_in_group("player"):
        return false
    pilot = player
    if pilot is CollisionObject3D:
        var pilot_body := pilot as CollisionObject3D
        _pilot_saved_collision_layer = pilot_body.collision_layer
        _pilot_saved_collision_mask = pilot_body.collision_mask
        _pilot_collision_state_saved = true
        # The hidden pilot must not remain a physical obstacle inside the aircraft.
        # Aircraft collision with runway, taxiway and world geometry remains unchanged.
        pilot_body.collision_layer = 0
        pilot_body.collision_mask = 0
    pilot.set_physics_process(false)
    pilot.set_process(false)
    pilot.set_process_unhandled_input(false)
    var foot_touch: Control = pilot.get_meta("mobile_touch_controls") if pilot.has_meta("mobile_touch_controls") else null
    if foot_touch != null:
        foot_touch.visible = false
    pilot.visible = false
    var player_camera := pilot.get_node_or_null("CameraPivot/Camera3D") as Camera3D
    if player_camera != null:
        player_camera.current = false
    cockpit_camera.current = true
    hud_layer.visible = true
    brake_applied = true
    set_meta("pilot_entered", true)
    return true

func exit_cockpit() -> bool:
    if pilot == null:
        return false
    if linear_velocity.length() > 2.5 or global_position.y > 3.5:
        return false
    var player := pilot
    pilot = null
    cockpit_camera.current = false
    external_camera.current = false
    hud_layer.visible = false
    player.global_position = global_position + global_basis * Vector3(2.5, 1.2, 0.0)
    if player is CollisionObject3D and _pilot_collision_state_saved:
        var player_body := player as CollisionObject3D
        player_body.collision_layer = _pilot_saved_collision_layer
        player_body.collision_mask = _pilot_saved_collision_mask
    _pilot_collision_state_saved = false
    player.visible = true
    player.set_physics_process(true)
    player.set_process(true)
    player.set_process_unhandled_input(true)
    var foot_touch: Control = player.get_meta("mobile_touch_controls") if player.has_meta("mobile_touch_controls") else null
    if foot_touch != null:
        foot_touch.visible = true
    var player_camera := player.get_node_or_null("CameraPivot/Camera3D") as Camera3D
    if player_camera != null:
        player_camera.current = true
    set_meta("pilot_entered", false)
    return true

func _process(delta: float) -> void:
    if pilot != null:
        pilot.global_position = global_position
        pilot.global_rotation = global_rotation
    if camera_mode == 1 and pilot != null:
        _update_external_camera_collision()
    if engine_running:
        var spin_rate := 10.0 + throttle * 42.0
        for rotor in _rotors:
            rotor.rotate_y(delta * spin_rate)
        for propeller in _propellers:
            propeller.rotate_z(delta * spin_rate)
        if _tail_rotor != null:
            _tail_rotor.rotate_x(delta * spin_rate * 1.7)
    if pilot != null:
        var pitch_input := Input.get_axis("flight_pitch_down", "flight_pitch_up")
        var roll_input := Input.get_axis("flight_roll_left", "flight_roll_right")
        var yaw_input := Input.get_axis("flight_yaw_left", "flight_yaw_right")
        if _aileron_left != null:
            _aileron_left.rotation.z = roll_input * 0.24
        if _aileron_right != null:
            _aileron_right.rotation.z = -roll_input * 0.24
        if _elevator != null:
            _elevator.rotation.x = -pitch_input * 0.22
        if _rudder != null:
            _rudder.rotation.y = yaw_input * 0.20
        for flap in _model_flaps:
            flap.rotation.x = deg_to_rad(18.0) * flap_setting
    if engine_audio != null and engine_audio.stream != null:
        if engine_running and not engine_audio.playing:
            engine_audio.play()
        elif not engine_running and engine_audio.playing:
            engine_audio.stop()
        if engine_audio.playing:
            engine_audio.pitch_scale = 0.78 + throttle * 0.58

func _physics_process(delta: float) -> void:
    ground_contact = get_contact_count() > 0
    if pilot == null:
        _update_passive_aircraft(delta)
        return
    if not ground_contact:
        ground_contact = _has_landing_gear_ground_contact()
    _read_pilot_controls(delta)
    _apply_flight_forces(delta)
    if bool(get_meta("aviation_validation_trace", false)):
        var trace_frame := int(get_meta("aviation_trace_frame", 0)) + 1
        set_meta("aviation_trace_frame", trace_frame)
        if trace_frame <= 3 or trace_frame % 30 == 0:
            print("[AVIATION PROPULSION TRACE] frame=%d profile=%s pilot=%s engine=%s throttle=%.3f brake=%s ground=%s freeze=%s mass=%.1f thrust=%.1f vel=%s" % [
                trace_frame, profile_id, str(pilot != null), str(engine_running), throttle,
                str(brake_applied), str(ground_contact), str(freeze), mass,
                float(profile.get("max_thrust", 0.0)), str(linear_velocity)
            ])
    _update_flight_instruments(delta)


func _has_landing_gear_ground_contact() -> bool:
    if not gear_down or _gear_collision_shapes.is_empty() or not is_inside_tree():
        return false
    var space := get_world_3d().direct_space_state
    for gear_shape in _gear_collision_shapes:
        if gear_shape == null or not is_instance_valid(gear_shape) or gear_shape.disabled:
            continue
        var wheel_center := gear_shape.global_position
        var query := PhysicsRayQueryParameters3D.create(
            wheel_center + Vector3.UP * 0.30,
            wheel_center - Vector3.UP * 0.70
        )
        query.collision_mask = 1
        query.exclude = [get_rid()]
        query.collide_with_areas = false
        if not space.intersect_ray(query).is_empty():
            return true
    return false

func _read_pilot_controls(delta: float) -> void:
    if Input.is_action_just_pressed("flight_engine"):
        engine_running = not engine_running
    if Input.is_action_pressed("flight_throttle_up"):
        throttle = move_toward(throttle, 1.0, delta * 0.35)
    if Input.is_action_pressed("flight_throttle_down"):
        throttle = move_toward(throttle, 0.0, delta * 0.45)
    if Input.is_action_just_pressed("flight_gear") and bool(profile.get("gear", true)) and not bool(profile.get("helicopter", false)):
        gear_down = not gear_down
        if _gear_visual != null:
            _gear_visual.visible = gear_down
        for gear_node in _gear_nodes:
            gear_node.visible = gear_down
        for gear_shape in _gear_collision_shapes:
            gear_shape.disabled = not gear_down
        if _gear_visual != null:
            _gear_visual.visible = gear_down
    if Input.is_action_just_pressed("flight_flaps") and bool(profile.get("flaps", false)):
        flap_setting = 0.0 if flap_setting > 0.0 else 1.0
        for flap in _flap_pivots:
            flap.rotation.x = deg_to_rad(18.0) * flap_setting
    if Input.is_action_just_pressed("flight_camera"):
        camera_mode = 1 - camera_mode
        cockpit_camera.current = camera_mode == 0
        external_camera.current = camera_mode == 1
    brake_applied = Input.is_action_pressed("flight_brake") or (ground_contact and throttle < 0.02)
    if Input.is_action_just_pressed("flight_exit"):
        exit_cockpit()

func _apply_flight_forces(_delta: float) -> void:
    var forward := -global_basis.z.normalized()
    var up := global_basis.y.normalized()
    var right := global_basis.x.normalized()
    var speed := linear_velocity.length()
    var forward_speed := maxf(0.0, linear_velocity.dot(forward))
    var is_helicopter := bool(profile.get("helicopter", false))
    if engine_running and not is_helicopter:
        apply_central_force(forward * float(profile.get("max_thrust", 4000.0)) * throttle)
    if is_helicopter:
        var collective := throttle
        if engine_running:
            var rotor_lift := float(profile.get("max_thrust", 18000.0)) * collective
            if global_position.y < 9.0:
                rotor_lift *= 1.08
            apply_central_force(Vector3.UP * rotor_lift)
        var cyclic_pitch := Input.get_axis("flight_pitch_down", "flight_pitch_up")
        var cyclic_roll := Input.get_axis("flight_roll_left", "flight_roll_right")
        apply_central_force(forward * cyclic_pitch * mass * 3.0)
        apply_central_force(right * cyclic_roll * mass * 3.0)
        _apply_rotational_controls(float(profile.get("turn_rate", 0.65)))
    else:
        var density := exp(-maxf(0.0, global_position.y) / 9000.0)
        var dynamic_pressure := 0.5 * 1.225 * density * forward_speed * forward_speed
        var aoa := clampf(-linear_velocity.dot(up) / maxf(forward_speed, 2.0), -0.32, 0.32)
        var flap_lift_increment := float(profile.get("flap_lift_increment", 0.45))
        var cl := float(profile.get("lift_coefficient", 1.0)) * (1.0 + aoa * 3.2 + flap_setting * flap_lift_increment)
        cl = clampf(cl, 0.08, float(profile.get("max_lift_coefficient", 1.85)))
        var lift := dynamic_pressure * float(profile.get("wing_area", 20.0)) * cl
        if global_position.y < 8.0:
            lift *= 1.10
        # Lift follows the aircraft wing plane rather than world-up, so pitch
        # attitude changes the lift vector during rotation and climb.
        var lift_direction := up if up.dot(Vector3.UP) >= 0.0 else -up
        apply_central_force(lift_direction * lift)
        var drag_coefficient := float(profile.get("drag_coefficient", 0.04))
        if forward_speed > float(profile.get("max_speed", 180.0)):
            drag_coefficient *= 2.8
        var drag := dynamic_pressure * float(profile.get("wing_area", 20.0)) * drag_coefficient
        apply_central_force(-linear_velocity.normalized() * drag)
        _apply_rotational_controls(float(profile.get("turn_rate", 0.4)))
        if forward_speed < float(profile.get("stall_speed", 25.0)) and global_position.y > 3.0:
            apply_torque(global_basis.x * mass * -0.8)
    if get_contact_count() > 0 and not is_helicopter:
        # Suppress sideways tyre scrub and collision-induced yaw only while
        # the physics solver reports actual wheel/body contact. The short
        # landing-gear ray used for braking can remain true just after liftoff.
        # This does not oppose forward acceleration or airborne manoeuvring.
        var lateral_speed := linear_velocity.dot(right)
        if absf(lateral_speed) > 0.02:
            apply_central_force(-right * lateral_speed * mass * 2.0)
        angular_velocity.y = move_toward(angular_velocity.y, 0.0, 2.5 * _delta)
    if brake_applied and ground_contact:
        # Apply runway/ground braking as a bounded horizontal deceleration.
        # Wheel-contact rays keep this active across brief solver contact gaps;
        # the force remains mass-scaled so aircraft of different classes stop
        # at a comparable rate without braking vertical motion.
        var ground_velocity := Vector3(linear_velocity.x, 0.0, linear_velocity.z)
        if ground_velocity.length() > 0.15:
            apply_central_force(-ground_velocity.normalized() * mass * 9.0)
    if not gear_down and ground_contact:
        apply_central_force(Vector3.DOWN * mass * 2.5)

func _apply_rotational_controls(class_factor: float) -> void:
    var pitch := Input.get_axis("flight_pitch_down", "flight_pitch_up")
    var roll := Input.get_axis("flight_roll_left", "flight_roll_right")
    var yaw := Input.get_axis("flight_yaw_left", "flight_yaw_right")
    var speed_factor := clampf(linear_velocity.length() / 45.0, 0.12, 1.0)
    apply_torque(global_basis.x * pitch * mass * 1.8 * class_factor * speed_factor)
    apply_torque(global_basis.z * roll * mass * 1.8 * class_factor * speed_factor)
    # Rudder authority must remain useful on large, high-inertia aircraft.
    # turn_rate still differentiates handling, but a low airliner value must not
    # reduce pilot yaw input to an imperceptible torque. Helicopters use a
    # separate, gentler heading authority because they do not rely on airflow.
    var is_helicopter := bool(profile.get("helicopter", false))
    var yaw_authority := maxf(class_factor, 0.55)
    var yaw_torque_scale := 8.0 if not is_helicopter else 2.5
    apply_torque(global_basis.y.normalized() * yaw * mass * yaw_torque_scale * yaw_authority * speed_factor)

func _update_external_camera_collision() -> void:
    if external_camera == null:
        return
    var origin := global_position + Vector3(0.0, 2.0, 0.0)
    external_camera.position = Vector3(0.0, 7.0, 18.0)
    var desired := external_camera.global_position
    var offset := desired - origin
    var distance := offset.length()
    if distance < 0.5:
        return
    var space := get_world_3d().direct_space_state
    var safe_fraction := 1.0
    var right := external_camera.global_basis.x.normalized()
    var up := external_camera.global_basis.y.normalized()
    var exclusions: Array[RID] = [get_rid()]
    if pilot is CollisionObject3D:
        exclusions.append((pilot as CollisionObject3D).get_rid())
    for ray_offset in [Vector3.ZERO, right * 0.18, -right * 0.18, up * 0.18, -up * 0.18]:
        var query := PhysicsRayQueryParameters3D.create(origin + ray_offset, desired + ray_offset)
        query.collision_mask = 1
        query.exclude = exclusions
        query.collide_with_areas = false
        var hit := space.intersect_ray(query)
        if not hit.is_empty():
            var hit_position: Vector3 = hit.get("position", origin)
            safe_fraction = minf(safe_fraction, origin.distance_to(hit_position) / distance)
    if safe_fraction < 1.0:
        external_camera.global_position = origin + offset * maxf(0.08, safe_fraction - 0.06)
    external_camera.look_at(global_position + Vector3(0.0, 1.0, 0.0), Vector3.UP)

func _update_passive_aircraft(_delta: float) -> void:
    if get_contact_count() > 0:
        linear_velocity = Vector3(linear_velocity.x * 0.85, minf(linear_velocity.y, 0.0), linear_velocity.z * 0.85)
        angular_velocity = angular_velocity.move_toward(Vector3.ZERO, 1.2 * _delta)
        ground_contact = true
    else:
        ground_contact = false

func _update_flight_instruments(delta: float) -> void:
    _hud_clock += delta
    if _hud_clock < 0.1:
        return
    var sample_delta := maxf(_hud_clock, 0.001)
    _hud_clock = 0.0
    altitude = global_position.y
    vertical_speed = (altitude - _last_altitude) / sample_delta
    _last_altitude = altitude
    airspeed = maxf(0.0, linear_velocity.dot(-global_basis.z.normalized())) * 1.94384
    heading_degrees = fposmod(rad_to_deg(atan2(-global_basis.z.x, -global_basis.z.z)), 360.0)
    ground_contact = get_contact_count() > 0
    if hud_label != null:
        hud_label.text = "%s  |  %s\nIAS %03d kt   ALT %05d ft\nHDG %03d°   VS %+04d ft/min\nTHR %03d%%   GEAR %s   FLAPS %s\nENGINE %s   %s" % [
            str(profile.get("display_name", profile_id)),
            "HELICOPTER" if bool(profile.get("helicopter", false)) else "AIRCRAFT",
            int(airspeed), int(altitude * 3.28084), int(heading_degrees),
            int(vertical_speed * 196.85), int(throttle * 100.0),
            "DOWN" if gear_down else "UP", str(int(flap_setting * 100.0)),
            "ON" if engine_running else "OFF",
            "GROUND" if ground_contact else "AIRBORNE"
        ]

func _find_named_node(root: Node, aliases: Array[String]) -> Node3D:
    for child in root.get_children():
        if child is Node3D:
            var child_name := str(child.name).to_lower().replace("_", "").replace(" ", "")
            for alias in aliases:
                if child_name.contains(alias):
                    return child as Node3D
            var nested := _find_named_node(child, aliases)
            if nested != null:
                return nested
    return null

func _diagnostic_material() -> StandardMaterial3D:
    var material := StandardMaterial3D.new()
    material.albedo_color = Color(0.8, 0.1, 0.08)
    material.roughness = 0.9
    return material

func get_asset_capabilities() -> Dictionary:
    return {
        "lod_available": lod_model_root != null,
        "rotor_nodes": _rotors.size(),
        "propeller_nodes": _propellers.size(),
        "tail_rotor": _tail_rotor != null,
        "gear_nodes": _gear_nodes.size() + _gear_collision_shapes.size(),
        "flap_nodes": _model_flaps.size() + _flap_pivots.size(),
        "aileron_left": _aileron_left != null,
        "aileron_right": _aileron_right != null,
        "elevator": _elevator != null,
        "rudder": _rudder != null
    }

func get_flight_state() -> Dictionary:
    return {
        "profile_id": profile_id, "engine_running": engine_running,
        "throttle": throttle, "airspeed_mps": linear_velocity.length(),
        "altitude_m": global_position.y, "heading_degrees": heading_degrees,
        "gear_down": gear_down, "flaps": flap_setting,
        "helicopter": bool(profile.get("helicopter", false)),
        "pilot_entered": pilot != null
    }
