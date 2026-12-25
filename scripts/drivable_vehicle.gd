extends VehicleBody3D
class_name MwangazaDrivableVehicle

const Catalog = preload("res://scripts/vehicle_catalog.gd")
const Bounds = preload("res://scripts/mesh_bounds_utils.gd")

@export var vehicle_id: String = "sedan"
@export var parked: bool = true

var profile: Dictionary = {}
var driver: Node3D
var vehicle_model: Node3D
var visual_wheels: Array[Node3D] = []
var brake_lamps: Array[MeshInstance3D] = []
var indicator_lamps: Array[OmniLight3D] = []
var wheel_physics: Array[VehicleWheel3D] = []
var driving_camera: Camera3D
var engine_audio: AudioStreamPlayer3D
var horn_audio: AudioStreamPlayer3D
var hud_layer: CanvasLayer
var speed_label: Label
var health: float = 100.0
var engine_health: float = 100.0
var engine_running: bool = false
var headlights_on: bool = false
var indicator_mode: int = 0
var indicator_clock: float = 0.0
var last_speed: float = 0.0
var impact_cooldown: float = 0.0
var saved_player_collision: bool = true
var damage_smoke: GPUParticles3D

func _ready() -> void:
    profile = Catalog.get_profile(vehicle_id)
    name = "Vehicle_" + vehicle_id
    add_to_group("drivable_vehicles")
    collision_layer = 10
    collision_mask = 3
    mass = float(profile.get("mass", 1400.0))
    center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
    center_of_mass = Vector3(0.0, -0.52 if vehicle_id in ["motorcycle", "scooter"] else -0.42, 0.08)
    gravity_scale = 1.0
    linear_damp = 0.12
    angular_damp = 3.2 if vehicle_id in ["motorcycle", "scooter"] else 1.8
    continuous_cd = true
    contact_monitor = true
    max_contacts_reported = 8
    can_sleep = true
    _build_vehicle_body()
    _build_wheels()
    _build_lights()
    _build_audio()
    _build_damage_effect()
    _build_camera()
    _build_hud()
    hud_layer.visible = false
    body_entered.connect(_on_body_entered)
    if parked:
        engine_running = false
        # A parked VehicleBody with active VehicleWheel suspension can receive
        # large solver impulses even with its control script disabled. Freeze
        # the complete rigid body until a driver explicitly takes control.
        freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
        freeze = true
        sleeping = true

func interact(actor: Node3D) -> void:
    if driver == actor:
        exit_vehicle()
    elif driver == null:
        enter_vehicle(actor)

func enter_vehicle(actor: Node3D) -> bool:
    if driver != null or actor == null or not is_instance_valid(actor):
        return false
    if not actor.is_in_group("player"):
        return false
    driver = actor
    freeze = false
    sleeping = false
    engine_running = true
    if engine_audio != null and engine_audio.stream != null:
        engine_audio.play()
    actor.set_meta("driving_vehicle", self)
    saved_player_collision = true
    var player_collision := actor.get_node_or_null("CollisionShape3D") as CollisionShape3D
    if player_collision != null:
        saved_player_collision = not player_collision.disabled
        player_collision.set_deferred("disabled", true)
    actor.visible = false
    actor.set_physics_process(false)
    actor.set_process_unhandled_input(false)
    var player_camera := actor.get_node_or_null("CameraPivot/Camera3D") as Camera3D
    if player_camera != null:
        player_camera.current = false
    var touch_controls: Control = actor.get_meta("mobile_touch_controls") as Control if actor.has_meta("mobile_touch_controls") else null
    if touch_controls != null:
        touch_controls.visible = false
    if driving_camera != null:
        driving_camera.current = true
    if hud_layer != null:
        hud_layer.visible = true
    _update_hud()
    set_physics_process(true)
    set_process(true)
    return true

func exit_vehicle() -> void:
    if driver == null or not is_instance_valid(driver):
        driver = null
        return
    var actor := driver
    driver = null
    engine_running = false
    if engine_audio != null:
        engine_audio.stop()
    engine_force = 0.0
    # Exiting is only permitted at a safe crawl. Once the driver leaves, make
    # the vehicle a stable parked body: clear residual chassis momentum and
    # hold it with its parking brake. This is especially important for the
    # narrow two-wheel chassis, whose suspension can otherwise kick the body
    # sideways as the rider is detached.
    if linear_velocity.length() > 2.0:
        driver = actor
        engine_running = true
        if engine_audio != null and engine_audio.stream != null and not engine_audio.playing:
            engine_audio.play()
        return
    linear_velocity = Vector3.ZERO
    angular_velocity = Vector3.ZERO
    brake = maxf(80.0, float(profile.get("brake_force", 50.0)) * 2.0)
    steering = 0.0
    if driving_camera != null:
        driving_camera.current = false
    if hud_layer != null:
        hud_layer.visible = false
    # Two-wheelers can lean substantially while steering. Use a horizontal
    # exit axis so the rider always clears the chassis instead of stepping
    # partly upward or back into the bike as its body rolls.
    var right := Vector3(global_transform.basis.x.x, 0.0, global_transform.basis.x.z)
    if right.length_squared() < 0.04:
        right = Vector3.RIGHT
    else:
        right = right.normalized()
    # Leave a generous body-length-independent gap. This also gives the
    # restored player capsule room when a two-wheeler is leaned or yawed.
    var exit_clearance := maxf(4.0, float(profile.get("width", 1.85)) * 0.5 + 2.5)
    var exit_position := global_position + right * exit_clearance + Vector3.UP * 0.9
    actor.global_position = exit_position
    actor.velocity = Vector3.ZERO
    actor.visible = true
    var player_collision := actor.get_node_or_null("CollisionShape3D") as CollisionShape3D
    if player_collision != null:
        player_collision.set_deferred("disabled", not saved_player_collision)
    actor.set_meta("driving_vehicle", null)
    actor.set_physics_process(true)
    actor.set_process_unhandled_input(true)
    var player_camera := actor.get_node_or_null("CameraPivot/Camera3D") as Camera3D
    if player_camera != null:
        player_camera.current = true
    var touch_controls: Control = actor.get_meta("mobile_touch_controls") as Control if actor.has_meta("mobile_touch_controls") else null
    if touch_controls != null:
        touch_controls.visible = true
    if DisplayServer.is_touchscreen_available() and hud_layer != null:
        hud_layer.visible = false
    driver = null
    # Freeze the rigid body as well as disabling its controller. VehicleWheel3D
    # suspension is solved by the physics server independently of this script;
    # sleeping alone does not prevent a two-wheel chassis from being kicked away.
    freeze = true
    sleeping = true
    set_physics_process(false)

func _physics_process(delta: float) -> void:
    if driver == null:
        engine_force = 0.0
        brake = maxf(80.0, float(profile.get("brake_force", 50.0)) * 2.0)
        steering = move_toward(steering, 0.0, delta * 1.8)
        return
    if Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("vehicle_exit"):
        exit_vehicle()
        return
    if Input.is_action_just_pressed("vehicle_engine"):
        engine_running = not engine_running
    if Input.is_action_just_pressed("vehicle_lights"):
        headlights_on = not headlights_on
        _set_headlights(headlights_on)
    if Input.is_action_just_pressed("vehicle_indicator_left"):
        indicator_mode = 1 if indicator_mode != 1 else 0
    if Input.is_action_just_pressed("vehicle_indicator_right"):
        indicator_mode = 2 if indicator_mode != 2 else 0
    if Input.is_action_just_pressed("vehicle_horn") and horn_audio != null:
        horn_audio.play()
    var accelerate := Input.get_action_strength("vehicle_accelerate")
    var brake_input := Input.get_action_strength("vehicle_brake")
    var reverse_input := Input.get_action_strength("vehicle_reverse")
    var handbrake_input := Input.get_action_strength("vehicle_handbrake")
    var steer_input := Input.get_action_strength("vehicle_steer_right") - Input.get_action_strength("vehicle_steer_left")
    var speed := linear_velocity.length()
    var reverse := reverse_input > 0.1 or (brake_input > 0.1 and speed < 1.2 and accelerate > 0.1)
    if not engine_running or health <= 0.0 or engine_health <= 0.0:
        engine_force = 0.0
    elif reverse:
        engine_force = -float(profile.get("engine_force", 2400.0)) * accelerate
    else:
        engine_force = float(profile.get("engine_force", 2400.0)) * accelerate
    var effective_brake := brake_input * float(profile.get("brake_force", 55.0))
    if handbrake_input > 0.1:
        effective_brake = maxf(effective_brake, float(profile.get("brake_force", 55.0)) * 1.65)
    if not engine_running or health <= 0.0:
        effective_brake = maxf(effective_brake, 3.0)
    brake = effective_brake
    _set_brake_lamps(effective_brake > 0.5)
    var steer_limit := float(profile.get("steer", 0.45))
    var speed_factor := clampf(1.0 - speed / 58.0, 0.34, 1.0)
    steering = move_toward(steering, steer_input * steer_limit * speed_factor, delta * 2.6)
    if vehicle_id in ["motorcycle", "scooter"]:
        # Two in-line wheels need active roll stabilization; lean gently into
        # turns at speed rather than using a four-wheel car's wide-track setup.
        var target_lean := -steering * clampf(speed / 10.0, 0.0, 1.0) * 0.16
        var roll_torque := (target_lean - rotation.z) * mass * 11.0 - angular_velocity.z * mass * 3.2
        apply_torque(Vector3(0.0, 0.0, roll_torque))
    if speed > float(profile.get("max_speed", 50.0)) / 3.6 and accelerate > 0.0:
        engine_force *= 0.25
    if engine_audio != null and engine_audio.playing:
        engine_audio.pitch_scale = clampf(0.82 + speed * 0.018 + accelerate * 0.16, 0.8, 1.65)
    if indicator_mode != 0:
        indicator_clock += delta
        if indicator_clock >= 0.45:
            indicator_clock = 0.0
            _set_indicator_lamps(not _indicator_lamps_on())
    else:
        _set_indicator_lamps(false)
    if driver != null:
        driver.global_position = global_position
        driver.rotation.y = rotation.y
    _animate_wheels(delta)
    _update_hud()
    if impact_cooldown > 0.0:
        impact_cooldown = maxf(0.0, impact_cooldown - delta)

func _build_vehicle_body() -> void:
    var collision := CollisionShape3D.new()
    collision.name = "VehicleChassisCollision"
    var shape := BoxShape3D.new()
    if vehicle_id in ["motorcycle", "scooter"]:
        shape.size = Vector3(0.58, 0.82, float(profile.get("length", 2.1)) * 0.72)
    else:
        shape.size = Vector3(float(profile.get("width", 1.85)) * 0.92, float(profile.get("height", 1.5)) * 0.58, float(profile.get("length", 4.4)) * 0.82)
    collision.shape = shape
    collision.position.y = 0.0
    add_child(collision)
    var path := str(profile.get("model_path", ""))
    if ResourceLoader.exists(path):
        var packed := load(path) as PackedScene
        if packed != null:
            vehicle_model = packed.instantiate() as Node3D
            if vehicle_model != null:
                var bounds: AABB = Bounds.get_local_bounds(vehicle_model)
                if bounds.size.length() > 0.01:
                    var fit := float(profile.get("length", 4.4)) / maxf(bounds.size.x, bounds.size.z)
                    vehicle_model.scale = Vector3.ONE * fit
                    vehicle_model.position.y = -bounds.position.y * fit - 0.18
                    vehicle_model.rotation.y = PI
                    add_child(vehicle_model)
                    _collect_wheels(vehicle_model)
    if vehicle_model == null:
        push_error("Drivable vehicle model is missing: " + path)

func _build_wheels() -> void:
    var wheelbase := float(profile.get("wheelbase", 2.7))
    var track := float(profile.get("track", 1.55))
    var radius := float(profile.get("wheel_radius", 0.34))
    var suspension := float(profile.get("suspension", 28.0))
    var drive := str(profile.get("drive", "rear"))
    var two_wheeler := vehicle_id in ["motorcycle", "scooter"]
    var wheel_count := 2.0 if two_wheeler else 4.0
    # Scale suspension capacity to the actual sprung mass. Godot's default
    # 6 kN wheel limit and light-car spring rates cannot support buses/trucks:
    # their tyres unload, lose road contact and receive no usable traction.
    var static_wheel_load := mass * 9.81 / wheel_count
    var mass_scaled_spring_rate := static_wheel_load / 120.0
    var mass_scaled_wheel_force := static_wheel_load * 2.5
    var wheel_sides: Array[float] = []
    if two_wheeler:
        wheel_sides.append(0.0)
    else:
        wheel_sides.append(-1.0)
        wheel_sides.append(1.0)
    for axle in range(2):
        for side in wheel_sides:
            var wheel := VehicleWheel3D.new()
            wheel.name = ("Front" if axle == 0 else "Rear") + ("Left" if side < 0.0 else "Right") + "WheelPhysics"
            wheel.position = Vector3(0.0 if two_wheeler else side * track * 0.5, -0.30, -wheelbase * 0.5 if axle == 0 else wheelbase * 0.5)
            wheel.wheel_radius = radius
            wheel.wheel_rest_length = 0.16 if vehicle_id in ["motorcycle", "scooter"] else 0.22
            wheel.suspension_stiffness = maxf(suspension, mass_scaled_spring_rate)
            wheel.suspension_max_force = maxf(6000.0, mass_scaled_wheel_force)
            wheel.damping_compression = 0.45
            wheel.damping_relaxation = 0.65
            wheel.wheel_friction_slip = float(profile.get("friction", 2.0))
            wheel.wheel_roll_influence = 0.92 if two_wheeler else 0.08
            wheel.use_as_steering = axle == 0
            wheel.use_as_traction = (drive == "all" or (drive == "front" and axle == 0) or (drive == "rear" and axle == 1))
            add_child(wheel)
            wheel_physics.append(wheel)

func _collect_wheels(node: Node) -> void:
    if node is Node3D and str(node.name).to_lower().contains("wheel"):
        visual_wheels.append(node as Node3D)
    for child in node.get_children():
        _collect_wheels(child)

func _animate_wheels(delta: float) -> void:
    var wheel_spin := linear_velocity.length() * delta / maxf(0.1, float(profile.get("wheel_radius", 0.34)))
    for wheel in visual_wheels:
        wheel.rotate_x(wheel_spin * (-1.0 if linear_velocity.dot(global_transform.basis.z) > 0.0 else 1.0))
        if str(wheel.name).to_lower().contains("fl") or str(wheel.name).to_lower().contains("fr"):
            wheel.rotation.y = steering

func _build_lights() -> void:
    for side in [-1.0, 1.0]:
        var headlight := SpotLight3D.new()
        headlight.name = "Headlight_" + str(side)
        headlight.position = Vector3(side * 0.58, 0.15, -float(profile.get("length", 4.4)) * 0.43)
        headlight.rotation.x = deg_to_rad(-5.0)
        headlight.spot_range = 34.0
        headlight.spot_angle = 28.0
        headlight.light_energy = 1.25
        headlight.visible = false
        add_child(headlight)
        var tail := MeshInstance3D.new()
        tail.name = "BrakeLamp_" + str(side)
        var mesh := BoxMesh.new()
        mesh.size = Vector3(0.22, 0.12, 0.055)
        tail.mesh = mesh
        tail.position = Vector3(side * 0.63, 0.18, float(profile.get("length", 4.4)) * 0.43)
        var mat := StandardMaterial3D.new()
        mat.albedo_color = Color(0.52, 0.025, 0.018)
        mat.emission_enabled = true
        mat.emission = Color(0.8, 0.015, 0.01)
        tail.material_override = mat
        add_child(tail)
        brake_lamps.append(tail)
        var indicator := OmniLight3D.new()
        indicator.name = "Indicator_" + str(side)
        indicator.position = Vector3(side * 0.72, 0.2, -float(profile.get("length", 4.4)) * 0.46)
        indicator.light_color = Color(1.0, 0.42, 0.025)
        indicator.light_energy = 0.8
        indicator.omni_range = 2.8
        indicator.visible = false
        add_child(indicator)
        indicator_lamps.append(indicator)

func _set_headlights(enabled: bool) -> void:
    for light in find_children("Headlight_*", "SpotLight3D", true, false):
        (light as SpotLight3D).visible = enabled

func _set_indicator_lamps(enabled: bool) -> void:
    for lamp in indicator_lamps:
        lamp.visible = enabled

func _indicator_lamps_on() -> bool:
    return not indicator_lamps.is_empty() and indicator_lamps[0].visible

func _set_brake_lamps(enabled: bool) -> void:
    for lamp in brake_lamps:
        var material := lamp.material_override as StandardMaterial3D
        if material != null:
            material.emission_energy_multiplier = 2.4 if enabled else 0.8

func _build_audio() -> void:
    engine_audio = AudioStreamPlayer3D.new()
    engine_audio.name = "EngineAudio"
    engine_audio.max_distance = 42.0
    engine_audio.volume_db = -16.0
    if ResourceLoader.exists("res://assets/audio/vehicle_engine.wav"):
        engine_audio.stream = load("res://assets/audio/vehicle_engine.wav")
    add_child(engine_audio)
    horn_audio = AudioStreamPlayer3D.new()
    horn_audio.name = "HornAudio"
    horn_audio.max_distance = 65.0
    if ResourceLoader.exists("res://assets/audio/vehicle_horn.wav"):
        horn_audio.stream = load("res://assets/audio/vehicle_horn.wav")
    add_child(horn_audio)

func _build_damage_effect() -> void:
    damage_smoke = GPUParticles3D.new()
    damage_smoke.name = "EngineDamageSmoke"
    damage_smoke.amount = 14
    damage_smoke.lifetime = 1.4
    damage_smoke.emitting = false
    damage_smoke.position = Vector3(0.0, float(profile.get("height", 1.5)) * 0.58, 0.35)
    var particle_material := ParticleProcessMaterial.new()
    particle_material.direction = Vector3(0.0, 1.0, 0.0)
    particle_material.spread = 24.0
    particle_material.initial_velocity_min = 0.35
    particle_material.initial_velocity_max = 1.1
    particle_material.gravity = Vector3(0.0, 0.55, 0.0)
    particle_material.scale_min = 0.35
    particle_material.scale_max = 0.9
    particle_material.color = Color(0.18, 0.19, 0.2, 0.48)
    damage_smoke.process_material = particle_material
    var particle_mesh := SphereMesh.new()
    particle_mesh.radius = 0.075
    particle_mesh.height = 0.15
    damage_smoke.draw_pass_1 = particle_mesh
    add_child(damage_smoke)

func _build_camera() -> void:
    var pivot := Node3D.new()
    pivot.name = "DrivingCameraPivot"
    pivot.position = Vector3(0.0, 1.4, 0.0)
    add_child(pivot)
    driving_camera = Camera3D.new()
    driving_camera.name = "DrivingCamera"
    driving_camera.position = Vector3(0.0, 3.0, float(profile.get("length", 4.4)) * 1.45)
    driving_camera.near = 0.08
    driving_camera.far = 1500.0
    pivot.add_child(driving_camera)
    driving_camera.look_at(Vector3(0.0, 0.8, 0.0), Vector3.UP)

func _build_hud() -> void:
    hud_layer = CanvasLayer.new()
    hud_layer.name = "VehicleHUD"
    hud_layer.layer = 30
    add_child(hud_layer)
    var root := Control.new()
    root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    root.mouse_filter = Control.MOUSE_FILTER_IGNORE
    hud_layer.add_child(root)
    speed_label = Label.new()
    speed_label.position = Vector2(24.0, 24.0)
    speed_label.add_theme_font_size_override("font_size", 24)
    speed_label.add_theme_color_override("font_color", Color(0.95, 0.96, 0.9))
    root.add_child(speed_label)
    if DisplayServer.is_touchscreen_available():
        var touch := Control.new()
        touch.set_script(load("res://scripts/vehicle_touch_controls.gd"))
        root.add_child(touch)

func _update_hud() -> void:
    if speed_label == null:
        return
    var kmh := int(round(linear_velocity.length() * 3.6))
    var gear := "R" if engine_force < -0.1 else ("D" if engine_running else "P")
    speed_label.text = "%s  %03d km/h   %s   CONDITION %d%%" % [str(profile.get("display_name", "Vehicle")), kmh, gear, int(health)]

func _on_body_entered(body: Node) -> void:
    if impact_cooldown > 0.0:
        return
    impact_cooldown = 0.6
    var impact_speed := linear_velocity.length()
    if impact_speed > 2.0:
        health = maxf(0.0, health - impact_speed * 1.6)
        if health <= 0.0:
            engine_health = 0.0
            engine_running = false
        if damage_smoke != null:
            damage_smoke.emitting = health <= 35.0 or engine_health <= 0.0
        if driver != null:
            _update_hud()

func repair(amount: float = 100.0) -> void:
    health = minf(100.0, health + amount)
    engine_health = minf(100.0, engine_health + amount)
    if damage_smoke != null:
        damage_smoke.emitting = health <= 35.0 or engine_health <= 0.0
    if health > 0.0 and engine_health > 0.0:
        engine_running = true
    _update_hud()
