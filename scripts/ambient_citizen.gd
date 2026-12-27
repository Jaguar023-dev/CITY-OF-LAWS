extends CharacterBody3D
class_name AmbientCitizen

const MeshBoundsUtils = preload("res://scripts/mesh_bounds_utils.gd")

@export var citizen_name: String = "Citizen"
@export var occupation: String = "Resident"
@export var home_position: Vector3 = Vector3.ZERO
@export var work_position: Vector3 = Vector3(12.0, 0.0, 0.0)
@export var leisure_position: Vector3 = Vector3(0.0, 0.0, 12.0)
@export var skin_color: Color = Color(0.30, 0.18, 0.12)
@export var clothing_color: Color = Color(0.16, 0.28, 0.32)
@export var walking_speed: float = 1.15
@export var enable_conversations: bool = true
@export var use_low_detail_model: bool = false

var city_hour: float = 8.0
var destination: Vector3
var active_near_player: bool = false
var idle_phase: float = 0.0
var body_visual: Node3D
var conversation_partner: AmbientCitizen
var conversation_timer: float = 0.0
var conversation_search_clock: float = 0.0
var speech_bubble: Label3D
var name_tag: Label3D
var current_animation_name: String = ""
var speech_phase: float = 0.0
var animation_player: AnimationPlayer
var voice_player: AudioStreamPlayer3D
var pedestrian_route: Array[Vector3] = []
var pedestrian_route_index: int = 0
var routine_state: String = "work"
var schedule_revision: int = 0
var hazard_cooldown: float = 0.0
var last_saved_state: Dictionary = {}
var building_entry_door: Node3D
var building_exit_door: Node3D
var building_visit_timer: float = 0.0
var inside_building: bool = false
var weather_sheltering := false
var weather_return_destination := Vector3.ZERO
var weather_shelter_door: Node3D
var weather_shelter_exit_door: Node3D
var combat_health: float = 100.0
var combat_state: String = "normal"
var combat_target: Node3D
var combat_attack_clock: float = 0.0

func _ready() -> void:
    add_to_group("ambient_citizens")
    add_to_group("combatants")
    collision_layer = 4
    collision_mask = 5
    var body_collision := CollisionShape3D.new()
    var capsule := CapsuleShape3D.new()
    capsule.radius = 0.28
    capsule.height = 1.72
    body_collision.shape = capsule
    body_collision.position.y = 0.86
    add_child(body_collision)
    name = "Citizen_" + citizen_name.replace(" ", "")
    destination = work_position
    _build_visual()
    if body_visual == null:
        # A missing imported GLB must disable this citizen cleanly without
        # leaving an invisible collider or running conversation code.
        collision_layer = 0
        collision_mask = 0
        remove_from_group("ambient_citizens")
        set_process(false)
        set_physics_process(false)
        return
    _build_name_tag()
    _build_speech_bubble()
    voice_player = AudioStreamPlayer3D.new()
    voice_player.name = "CitizenVoice"
    voice_player.position.y = 1.0
    voice_player.volume_db = -6.0
    voice_player.max_distance = 24.0
    body_visual.add_child(voice_player)
    _build_interaction_area()
    set_city_hour(city_hour)

func set_city_hour(hour: float) -> void:
    city_hour = fposmod(hour, 24.0)
    var next_state := "work"
    var next_destination := work_position
    if city_hour >= 22.0 or city_hour < 5.5:
        next_state = "home"
        next_destination = home_position
    elif city_hour >= 5.5 and city_hour < 7.0:
        next_state = "commuting_to_work"
        next_destination = work_position
    elif city_hour >= 7.0 and city_hour < 17.0:
        next_state = "working"
        next_destination = work_position
    elif city_hour >= 17.0 and city_hour < 22.0:
        next_state = "leisure"
        next_destination = leisure_position
    if routine_state == next_state and destination.distance_squared_to(next_destination) < 0.25:
        return
    if inside_building:
        _try_exit_workplace()
    routine_state = next_state
    destination = next_destination
    building_entry_door = null
    building_exit_door = null
    if routine_state == "working" or routine_state == "commuting_to_work":
        _select_workplace_entrance()
    schedule_revision += 1
    _rebuild_pedestrian_route()
    set_meta("routine_state", routine_state)
    set_meta("schedule_revision", schedule_revision)

func set_building_occupancy(occupied: bool, building_name: String = "") -> void:
    inside_building = occupied
    if occupied:
        set_meta("inside_building", true)
        set_meta("inside_building_name", building_name)
    else:
        set_meta("inside_building", false)
        if has_meta("inside_building_name"):
            remove_meta("inside_building_name")

func _select_workplace_entrance() -> void:
    var nearest_distance := 42.0
    for candidate in get_tree().get_nodes_in_group("core_building_doors"):
        if not candidate is Node3D or bool(candidate.get("inside_door")):
            continue
        var door := candidate as Node3D
        var outside_position: Vector3 = door.get("outside_position")
        var distance := outside_position.distance_to(work_position)
        if distance < nearest_distance:
            nearest_distance = distance
            building_entry_door = door
    if building_entry_door != null:
        destination = building_entry_door.get("outside_position")
        var target_building := str(building_entry_door.get("building_name"))
        for candidate in get_tree().get_nodes_in_group("core_building_doors"):
            if not candidate is Node3D or not bool(candidate.get("inside_door")):
                continue
            if str(candidate.get("building_name")) == target_building:
                building_exit_door = candidate as Node3D
                break

func _try_enter_workplace() -> void:
    if inside_building or building_entry_door == null or not is_instance_valid(building_entry_door):
        return
    if global_position.distance_to(destination) > 1.8:
        return
    if building_entry_door.has_method("enter_civilian"):
        building_entry_door.call("enter_civilian", self)
        inside_building = true
        building_visit_timer = randf_range(24.0, 48.0)
        velocity = Vector3.ZERO
        set_meta("npc_building_activity", "inside:" + str(building_entry_door.get("building_name")))

func _try_exit_workplace() -> void:
    if not inside_building:
        return
    if building_exit_door != null and is_instance_valid(building_exit_door) and building_exit_door.has_method("exit_civilian"):
        building_exit_door.call("exit_civilian", self)
    else:
        set_meta("inside_building", false)
    inside_building = false
    building_visit_timer = 0.0
    set_meta("npc_building_activity", "exited")
    _rebuild_pedestrian_route()

func _rebuild_pedestrian_route() -> void:
    pedestrian_route.clear()
    pedestrian_route_index = 0
    var navigator := get_tree().get_first_node_in_group("pedestrian_navigation")
    if navigator != null and navigator.has_method("get_route"):
        var route: Array = navigator.call("get_route", global_position, destination)
        for waypoint in route:
            if waypoint is Vector3:
                pedestrian_route.append(waypoint)
    if pedestrian_route.is_empty():
        pedestrian_route = [global_position, destination]
    pedestrian_route_index = 1 if pedestrian_route.size() > 1 else 0

func _next_pedestrian_waypoint() -> Vector3:
    while pedestrian_route_index < pedestrian_route.size() - 1 and global_position.distance_to(pedestrian_route[pedestrian_route_index]) < 1.0:
        pedestrian_route_index += 1
    if pedestrian_route_index < pedestrian_route.size():
        return pedestrian_route[pedestrian_route_index]
    return destination

func _nearby_hazard_direction() -> Vector3:
    var away := Vector3.ZERO
    var checked := 0
    for group_name in ["ambient_traffic_vehicle_actors", "ai_traffic_vehicles", "traffic_vehicles", "emergency_vehicles", "drivable_vehicles"]:
        for actor in get_tree().get_nodes_in_group(group_name):
            if actor == self or not actor is Node3D:
                continue
            var other := actor as Node3D
            var offset := global_position - other.global_position
            offset.y = 0.0
            var distance := offset.length()
            if distance > 4.2 or distance < 0.05:
                continue
            var weight := 1.0 / maxf(0.4, distance)
            away += offset.normalized() * weight
            checked += 1
            if checked >= 12:
                break
        if checked >= 12:
            break
    return away.normalized() if checked > 0 else Vector3.ZERO

func _update_weather_shelter() -> bool:
    var rain_intensity := float(get_meta("environment_rain_intensity", 0.0))
    var outdoor_role := occupation in ["Construction worker", "Road worker", "Delivery rider", "Market vendor", "Trader"]
    var selected_for_shelter: bool = posmod(hash(citizen_name), 3) == 0
    if not weather_sheltering and not inside_building and outdoor_role and selected_for_shelter and rain_intensity >= 0.72:
        var nearest_door: Node3D
        var nearest_distance := 26.0
        for candidate in get_tree().get_nodes_in_group("core_building_doors"):
            if not candidate is Node3D or bool(candidate.get("inside_door")):
                continue
            var door := candidate as Node3D
            var outside_position: Vector3 = door.get("outside_position")
            var distance := global_position.distance_to(outside_position)
            if distance < nearest_distance:
                nearest_distance = distance
                nearest_door = door
        if nearest_door != null:
            weather_return_destination = destination
            weather_shelter_door = nearest_door
            var target_building := str(nearest_door.get("building_name"))
            for candidate in get_tree().get_nodes_in_group("core_building_doors"):
                if candidate is Node3D and bool(candidate.get("inside_door")) and str(candidate.get("building_name")) == target_building:
                    weather_shelter_exit_door = candidate as Node3D
                    break
            if weather_shelter_exit_door != null:
                weather_sheltering = true
                building_entry_door = weather_shelter_door
                building_exit_door = weather_shelter_exit_door
                destination = weather_shelter_door.get("outside_position")
                _rebuild_pedestrian_route()
                set_meta("weather_reaction", "seeking_shelter")
    if not weather_sheltering:
        return false
    if rain_intensity < 0.25:
        if inside_building:
            _try_exit_workplace()
        weather_sheltering = false
        weather_shelter_door = null
        weather_shelter_exit_door = null
        building_entry_door = null
        building_exit_door = null
        destination = weather_return_destination
        _rebuild_pedestrian_route()
        set_meta("weather_reaction", "returning_to_routine")
        return false
    if inside_building:
        return true
    if weather_shelter_door != null and is_instance_valid(weather_shelter_door) and global_position.distance_to(destination) < 1.8:
        if weather_shelter_door.has_method("enter_civilian"):
            weather_shelter_door.call("enter_civilian", self)
            inside_building = true
            building_visit_timer = randf_range(10.0, 22.0)
            set_meta("inside_building", true)
            set_meta("weather_reaction", "sheltered_from_rain")
            return true
    return false

func _physics_process(delta: float) -> void:
    var player := get_tree().get_first_node_in_group("player") as Node3D
    if player == null:
        return
    var player_distance_squared := global_position.distance_squared_to(player.global_position)
    active_near_player = player_distance_squared < 3600.0
    if name_tag != null:
        name_tag.visible = player_distance_squared < 625.0
    if not active_near_player:
        return
    if combat_state != "normal":
        _update_combat_state(delta)
        return
    if bool(get_meta("waiting_for_transit", false)) or bool(get_meta("inside_transit", false)):
        velocity = Vector3.ZERO
        _play_character_animation("Idle")
        return
    idle_phase += delta
    hazard_cooldown = maxf(0.0, hazard_cooldown - delta)
    if _update_weather_shelter():
        return
    if inside_building:
        building_visit_timer -= delta
        velocity = Vector3.ZERO
        _play_character_animation("Idle")
        if building_visit_timer <= 0.0:
            _try_exit_workplace()
        return
    if _update_conversation(delta):
        return
    conversation_search_clock += delta
    if enable_conversations and conversation_search_clock >= 4.0:
        conversation_search_clock = 0.0
        _try_start_conversation()

    var hazard_direction := _nearby_hazard_direction()
    var direction := Vector3.ZERO
    var walking := false
    if hazard_direction.length_squared() > 0.01:
        # Yield away from moving traffic and emergency vehicles; do not push
        # pedestrians into the carriageway if a clear sidewalk vector exists.
        direction = hazard_direction
        walking = true
        hazard_cooldown = 0.7
        set_meta("hazard_reaction", "yielding_to_vehicle")
    elif hazard_cooldown > 0.0:
        velocity.x = move_toward(velocity.x, 0.0, 10.0 * delta)
        velocity.z = move_toward(velocity.z, 0.0, 10.0 * delta)
    else:
        var target := _next_pedestrian_waypoint()
        var offset := target - global_position
        offset.y = 0.0
        if offset.length() > 0.65:
            direction = offset.normalized()
            walking = true
        else:
            pedestrian_route_index = mini(pedestrian_route_index + 1, pedestrian_route.size())
    if walking:
        velocity.x = move_toward(velocity.x, direction.x * walking_speed, 5.5 * delta)
        velocity.z = move_toward(velocity.z, direction.z * walking_speed, 5.5 * delta)
        if not is_on_floor():
            velocity.y -= 18.0 * delta
        else:
            velocity.y = 0.0
        move_and_slide()
        if get_slide_collision_count() > 0:
            var collision := get_slide_collision(0)
            var collider := collision.get_collider()
            if collider is Node and ((collider as Node).is_in_group("ambient_traffic_vehicle_actors") or (collider as Node).is_in_group("traffic_vehicles")):
                hazard_cooldown = 1.0
                set_meta("hazard_reaction", "collision_avoidance")
        if direction.length_squared() > 0.01:
            look_at(global_position + direction, Vector3.UP)
        if body_visual != null:
            body_visual.position.y = absf(sin(idle_phase * 7.0)) * 0.035
            body_visual.rotation.z = sin(idle_phase * 7.0) * 0.025
        _play_character_animation("Walk")
    else:
        velocity.x = move_toward(velocity.x, 0.0, 8.0 * delta)
        velocity.z = move_toward(velocity.z, 0.0, 8.0 * delta)
        if not is_on_floor():
            velocity.y -= 18.0 * delta
        else:
            velocity.y = 0.0
        move_and_slide()
        if body_visual != null:
            body_visual.position.y = sin(idle_phase * 1.7) * 0.012
            body_visual.rotation.z = 0.0
        _play_character_animation("Idle")
        if routine_state == "working" or routine_state == "commuting_to_work":
            _try_enter_workplace()

func take_combat_damage(amount: float) -> void:
    if amount <= 0.0 or combat_state == "incapacitated":
        return
    combat_health = maxf(0.0, combat_health - amount)
    combat_target = get_tree().get_first_node_in_group("player") as Node3D
    var role := occupation.to_lower()
    if combat_health <= 0.0:
        combat_state = "incapacitated"
        velocity = Vector3.ZERO
        collision_layer = 0
        collision_mask = 0
        set_meta("combat_state", combat_state)
        set_meta("incapacitated", true)
        return
    if role.contains("police") or role.contains("security") or role.contains("guard") or role.contains("military"):
        combat_state = "defending"
    elif role.contains("gang") or role.contains("criminal") or role.contains("hostile"):
        combat_state = "hostile"
    else:
        combat_state = "fleeing"
    combat_attack_clock = 0.35
    set_meta("combat_state", combat_state)
    set_meta("combat_health", combat_health)

func _update_combat_state(delta: float) -> void:
    if combat_state == "incapacitated":
        velocity = Vector3.ZERO
        return
    if combat_target == null or not is_instance_valid(combat_target):
        combat_target = get_tree().get_first_node_in_group("player") as Node3D
    if combat_target == null:
        combat_state = "normal"
        return
    var offset := combat_target.global_position - global_position
    offset.y = 0.0
    var distance := offset.length()
    if combat_state == "fleeing":
        if distance > 30.0:
            combat_state = "normal"
            combat_target = null
            velocity = Vector3.ZERO
            set_meta("combat_state", combat_state)
            return
        var escape := -offset.normalized() if distance > 0.1 else Vector3.RIGHT
        velocity.x = escape.x * walking_speed * 1.8
        velocity.z = escape.z * walking_speed * 1.8
        velocity.y = -18.0 * delta if not is_on_floor() else 0.0
        move_and_slide()
        look_at(global_position + escape, Vector3.UP)
        _play_character_animation("Walk")
        return
    if distance > 2.4:
        var approach := offset.normalized()
        velocity.x = approach.x * walking_speed * 1.35
        velocity.z = approach.z * walking_speed * 1.35
        velocity.y = -18.0 * delta if not is_on_floor() else 0.0
        move_and_slide()
        look_at(global_position + approach, Vector3.UP)
        _play_character_animation("Walk")
        return
    velocity = Vector3.ZERO
    combat_attack_clock -= delta
    if combat_attack_clock <= 0.0:
        var gameplay := get_node_or_null("/root/Batch10Gameplay")
        if gameplay != null and gameplay.has_method("apply_player_damage"):
            gameplay.call("apply_player_damage", 7.0 if combat_state == "defending" else 10.0, "hostile_npc")
        combat_attack_clock = 1.15 if combat_state == "defending" else 0.9
    _play_character_animation("Idle")

func get_persistent_citizen_id() -> String:
    return "%s|%s|%.1f|%.1f|%.1f|%.1f" % [citizen_name, occupation, home_position.x, home_position.z, work_position.x, work_position.z]

func get_persistent_civilian_state() -> Dictionary:
    return {
        "citizen_name": citizen_name,
        "persistent_id": get_persistent_citizen_id(),
        "occupation": occupation,
        "position": {"x": global_position.x, "y": global_position.y, "z": global_position.z},
        "routine_state": routine_state,
        "schedule_revision": schedule_revision,
        "player_interaction_count": int(get_meta("player_interaction_count", 0)),
        "last_player_interaction": str(get_meta("last_player_interaction", "")),
        "inside_building": inside_building,
        "building_name": str(get_meta("inside_building_name", "")),
        "combat_health": combat_health,
        "combat_state": combat_state
    }

func restore_persistent_civilian_state(state: Dictionary) -> void:
    var saved_id := str(state.get("persistent_id", ""))
    if saved_id != "" and saved_id != get_persistent_citizen_id():
        return
    if saved_id == "" and str(state.get("citizen_name", "")) != citizen_name:
        return
    var saved_position: Variant = state.get("position", {})
    if saved_position is Dictionary:
        global_position = Vector3(float(saved_position.get("x", global_position.x)), float(saved_position.get("y", global_position.y)), float(saved_position.get("z", global_position.z)))
    routine_state = str(state.get("routine_state", routine_state))
    schedule_revision = int(state.get("schedule_revision", schedule_revision))
    set_meta("player_interaction_count", int(state.get("player_interaction_count", 0)))
    set_meta("last_player_interaction", str(state.get("last_player_interaction", "")))
    combat_health = clampf(float(state.get("combat_health", 100.0)), 0.0, 100.0)
    combat_state = str(state.get("combat_state", "normal"))
    if not combat_state in ["normal", "fleeing", "defending", "hostile", "incapacitated"]:
        combat_state = "normal"
    if combat_state == "incapacitated":
        collision_layer = 0
        collision_mask = 0
    set_meta("combat_health", combat_health)
    set_meta("combat_state", combat_state)
    inside_building = bool(state.get("inside_building", false))
    if inside_building:
        var building_name := str(state.get("building_name", ""))
        for candidate in get_tree().get_nodes_in_group("core_building_doors"):
            if candidate is Node3D and bool(candidate.get("inside_door")) and str(candidate.get("building_name")) == building_name:
                building_exit_door = candidate as Node3D
                break
        building_visit_timer = 12.0
    _rebuild_pedestrian_route()

func set_crowd_lod(distance_to_player: float) -> void:
    if bool(get_meta("inside_transit", false)):
        visible = distance_to_player <= 140.0
        set_physics_process(false)
        collision_layer = 0
        collision_mask = 0
        var passenger_area := get_node_or_null("CivilianInteraction") as Area3D
        if passenger_area != null:
            passenger_area.collision_layer = 0
        if animation_player != null:
            animation_player.active = false
        return
    var near_range := distance_to_player <= 65.0
    var visible_range := distance_to_player <= 140.0
    visible = visible_range
    set_physics_process(near_range)
    collision_layer = 4 if near_range else 0
    collision_mask = 5 if near_range else 0
    var interaction_area := get_node_or_null("CivilianInteraction") as Area3D
    if interaction_area != null:
        interaction_area.collision_layer = 8 if distance_to_player <= 12.0 else 0
    if name_tag != null:
        name_tag.visible = distance_to_player <= 25.0
    if speech_bubble != null and not near_range:
        speech_bubble.visible = false
    if animation_player != null:
        animation_player.active = near_range

func _build_visual() -> void:
    # Imported, textured and rigged human models are mandatory for city NPCs.
    # Never hide an import failure by substituting primitive capsule people.
    var appearance_rng := RandomNumberGenerator.new()
    appearance_rng.seed = abs(hash(citizen_name)) + 17391
    if _build_imported_visual(appearance_rng):
        return
    push_error("NPC model unavailable for %s (%s). Citizen disabled; primitive fallback is prohibited." % [citizen_name, occupation])
    visible = false

func _build_imported_visual(appearance_rng: RandomNumberGenerator) -> bool:
    var asset_directory := "res://assets/external/people"
    var files := DirAccess.get_files_at(asset_directory)
    var available: Array[String] = []
    for file_name in files:
        if file_name.to_lower().ends_with(".glb"):
            available.append(file_name)
    if available.is_empty():
        return false

    # Match the visible character to the resident's actual role instead of
    # assigning a random uniform to everyone. Use deterministic variation for
    # roles with more than one suitable everyday model.
    var role := occupation.to_lower()
    var preferred: Array[String] = []
    if role.contains("nurse") or role.contains("doctor") or role.contains("medical"):
        preferred = ["doctor.glb", "business-woman.glb"]
    elif role.contains("mechanic") or role.contains("recovery") or role.contains("technician"):
        preferred = ["pit-crew-mechanic-lod1.glb" if use_low_detail_model else "pit-crew-mechanic-lod0.glb", "construction-worker.glb"]
    elif role.contains("road worker") or role.contains("engineer") or role.contains("construction"):
        preferred = ["road-worker-lod1.glb" if use_low_detail_model else "road-worker-lod0.glb", "construction-worker.glb"]
    elif role.contains("security") or role.contains("police") or role.contains("guard") or role.contains("military"):
        preferred = ["soldier.glb", "business-man.glb"]
    elif role.contains("teacher") or role.contains("office") or role.contains("clerk") or role.contains("manager"):
        preferred = ["business-woman.glb", "business-man.glb"]
    elif role.contains("student") or role.contains("runner"):
        preferred = ["runner-woman.glb", "casual-walker-lod1.glb" if use_low_detail_model else "casual-walker-lod0.glb", "casual-man.glb", "casual-woman.glb"]
    elif role.contains("vendor") or role.contains("trader") or role.contains("shop") or role.contains("taxi") or role.contains("driver") or role.contains("delivery"):
        preferred = ["casual-walker-lod1.glb" if use_low_detail_model else "casual-walker-lod0.glb", "casual-man.glb", "casual-woman.glb"]
    else:
        preferred = ["casual-walker-lod1.glb" if use_low_detail_model else "casual-walker-lod0.glb", "casual-man.glb", "casual-woman.glb", "business-man.glb", "business-woman.glb"]

    var suitable: Array[String] = []
    for candidate in preferred:
        if available.has(candidate):
            suitable.append(candidate)
    if suitable.is_empty():
        available.sort()
        suitable = available
    # Sorting makes seeded appearance selection stable across platforms.
    suitable.sort()
    var selected_file := suitable[appearance_rng.randi_range(0, suitable.size() - 1)]
    var selected_path := asset_directory + "/" + selected_file
    if role.contains("police"):
        var police_models := ["res://assets/external/security/police/swat-police-officer.glb", "res://assets/external/security/police/riot-police-officer.glb"]
        selected_path = police_models[appearance_rng.randi_range(0, police_models.size() - 1)]
    elif role.contains("military") or role.contains("soldier"):
        selected_path = "res://assets/external/people/soldier.glb"
    elif role.contains("fire") or role.contains("rescue"):
        selected_path = "res://assets/external/people/construction-worker.glb"
    elif role.contains("paramedic") or role.contains("medical"):
        selected_path = "res://assets/external/people/doctor.glb"
    elif role.contains("government") or role.contains("clerk") or role.contains("civil secretary"):
        var office_models := ["res://assets/external/people/business-man.glb", "res://assets/external/people/business-woman.glb"]
        selected_path = office_models[appearance_rng.randi_range(0, office_models.size() - 1)]
    var packed_character := load(selected_path) as PackedScene
    if packed_character == null:
        push_warning("Could not load external citizen model: " + selected_path)
        return false
    var imported_character := packed_character.instantiate() as Node3D
    if imported_character == null:
        push_warning("External citizen model has no Node3D root: " + selected_file)
        return false
    body_visual = Node3D.new()
    body_visual.name = "CitizenAppearance"
    add_child(body_visual)
    imported_character.name = "ImportedHuman"
    # The source pack faces +Z; the city actor's forward direction is -Z.
    imported_character.rotation.y = PI
    body_visual.add_child(imported_character)
    _apply_clothing_variation(imported_character, clothing_color)
    _fit_npc_to_ground(imported_character)
    set_meta("institutional_model_path", selected_path)
    _add_institutional_role_markings()
    if use_low_detail_model:
        for geometry_node in imported_character.find_children("*", "GeometryInstance3D", true, false):
            (geometry_node as GeometryInstance3D).visibility_range_end = 210.0
    animation_player = imported_character.find_child("AnimationPlayer", true, false) as AnimationPlayer
    if animation_player != null and not animation_player.get_animation_list().is_empty():
        _play_character_animation("Idle")
    return true


func _add_institutional_role_markings() -> void:
    var role := occupation.to_lower()
    var marking_text := ""
    var marking_color := Color(0.10, 0.16, 0.24)
    if role.contains("police"):
        marking_text = "KENIYAA POLICE"
        marking_color = Color(0.035, 0.075, 0.16)
    elif role.contains("military") or role.contains("soldier"):
        marking_text = "KENIYAA ARMY"
        marking_color = Color(0.16, 0.22, 0.12)
    elif role.contains("fire") or role.contains("rescue"):
        marking_text = "FIRE & RESCUE"
        marking_color = Color(0.72, 0.22, 0.035)
    elif role.contains("paramedic") or role.contains("medical"):
        marking_text = "KENIYAA EMS"
        marking_color = Color(0.035, 0.22, 0.34)
    elif role.contains("government") or role.contains("clerk") or role.contains("civil secretary"):
        marking_text = "KENIYAA CIVIL SERVICE"
        marking_color = Color(0.18, 0.23, 0.34)
    if marking_text.is_empty() or body_visual == null:
        return
    var patch := MeshInstance3D.new()
    patch.name = "InstitutionalRoleMarking"
    var patch_mesh := BoxMesh.new()
    patch_mesh.size = Vector3(0.46, 0.14, 0.025)
    patch.mesh = patch_mesh
    patch.position = Vector3(0.0, 1.42, -0.19)
    var patch_material := StandardMaterial3D.new()
    patch_material.albedo_color = marking_color
    patch_material.roughness = 0.8
    patch.material_override = patch_material
    body_visual.add_child(patch)
    var label := Label3D.new()
    label.name = "InstitutionalRoleText"
    label.text = marking_text
    label.font_size = 12
    label.pixel_size = 0.0025
    label.modulate = Color(1.0, 0.96, 0.82)
    label.position = Vector3(0.0, 1.42, -0.207)
    body_visual.add_child(label)
    if role.contains("police") or role.contains("military"):
        var flag_patch := MeshInstance3D.new()
        flag_patch.name = "KeniyaaFlagIdentification"
        var flag_mesh := BoxMesh.new()
        flag_mesh.size = Vector3(0.10, 0.16, 0.025)
        flag_patch.mesh = flag_mesh
        flag_patch.position = Vector3(0.29, 1.39, -0.12)
        var flag_material := StandardMaterial3D.new()
        flag_material.albedo_color = Color(0.08, 0.12, 0.10)
        flag_patch.material_override = flag_material
        body_visual.add_child(flag_patch)

func _apply_clothing_variation(node: Node, tint: Color) -> void:
    if node is MeshInstance3D:
        var mesh_instance := node as MeshInstance3D
        var mesh_name := mesh_instance.name.to_lower()
        var clothing_mesh := false
        for token in ["shirt", "pants", "trouser", "jacket", "coat", "dress", "uniform", "suit", "cloth", "skirt"]:
            if mesh_name.contains(token):
                clothing_mesh = true
                break
        if clothing_mesh and mesh_instance.mesh != null and mesh_instance.mesh.get_rid().is_valid():
            for surface_index in range(mesh_instance.mesh.get_surface_count()):
                var source_material := mesh_instance.get_active_material(surface_index)
                if source_material is StandardMaterial3D:
                    var varied := (source_material as StandardMaterial3D).duplicate() as StandardMaterial3D
                    varied.albedo_color = varied.albedo_color.lerp(tint, 0.42)
                    mesh_instance.set_surface_override_material(surface_index, varied)
    for child in node.get_children():
        _apply_clothing_variation(child, tint)

func _fit_npc_to_ground(model: Node3D) -> void:
    var bounds: AABB = MeshBoundsUtils.get_local_bounds(model)
    if bounds.size.y > 0.01:
        var factor := 1.76 / bounds.size.y
        model.scale *= factor
        model.position.y -= bounds.position.y * factor

func _play_character_animation(requested_name: String) -> void:
    if animation_player == null:
        return
    var aliases: Array[String] = []
    if requested_name.to_lower() == "idle":
        aliases.append("idle")
        aliases.append("stand")
        aliases.append("breath")
    else:
        aliases.append("walk")
        aliases.append("walking")
        aliases.append("locomotion")
    var selected := ""
    for alias in aliases:
        for animation_name in animation_player.get_animation_list():
            if animation_name.to_lower() == alias:
                selected = animation_name
                break
        if selected != "":
            break
    if selected == "":
        for alias in aliases:
            for animation_name in animation_player.get_animation_list():
                if animation_name.to_lower().contains(alias):
                    selected = animation_name
                    break
            if selected != "":
                break
    if selected != "":
        if current_animation_name != selected:
            animation_player.play(selected, 0.18)
            current_animation_name = selected
        animation_player.speed_scale = 1.0 if requested_name.to_lower() == "idle" else 0.95

func _build_interaction_area() -> void:
    # The player's existing interaction ray queries layer 4 (bit value 8).
    # A separate, small Area3D makes civilians targetable without changing
    # their physical body collision or blocking pedestrian movement.
    var interaction_area := Area3D.new()
    interaction_area.name = "CivilianInteraction"
    interaction_area.collision_layer = 8
    interaction_area.collision_mask = 0
    interaction_area.monitoring = false
    interaction_area.monitorable = true
    var interaction_shape := CollisionShape3D.new()
    var interaction_sphere := SphereShape3D.new()
    interaction_sphere.radius = 0.92
    interaction_shape.shape = interaction_sphere
    interaction_shape.position = Vector3(0.0, 1.0, 0.0)
    interaction_area.add_child(interaction_shape)
    add_child(interaction_area)


func interact(player: Node3D) -> void:
    if player == null or not is_instance_valid(player):
        return
    if global_position.distance_to(player.global_position) > 4.8:
        return
    var direction := player.global_position - global_position
    direction.y = 0.0
    if direction.length_squared() > 0.04:
        look_at(global_position + direction.normalized(), Vector3.UP)
    var message := _player_dialogue_for_occupation()
    var mission_state: Node = get_node_or_null("/root/MissionState")
    if mission_state != null:
        mission_state.call("record_interaction", "citizen:" + citizen_name)
        var dialogue_signal: Signal = mission_state.get("dialogue_requested")
        dialogue_signal.emit(citizen_name, message)
    set_meta("last_player_interaction", message)
    set_meta("player_interaction_count", int(get_meta("player_interaction_count", 0)) + 1)


func _player_dialogue_for_occupation() -> String:
    var role := occupation.to_lower()
    if role.contains("nurse") or role.contains("doctor") or role.contains("medical"):
        return "I work at the Mwangaza health facilities. The reception desk can direct you to the right department."
    if role.contains("teacher") or role.contains("lecturer") or role.contains("student"):
        return "The education district is nearby. Ask at the administration office for course and school information."
    if role.contains("vendor") or role.contains("trader") or role.contains("shop"):
        return "Karibu! Have a look around the market. Local traders and shops are open during the day."
    if role.contains("mechanic") or role.contains("engineer") or role.contains("construction"):
        return "I am on shift. The City Motor Works and construction offices handle repairs and site enquiries."
    if role.contains("police") or role.contains("security") or role.contains("guard"):
        return "Please keep public access areas clear. The nearest public service desk can help with enquiries."
    if role.contains("airport") or role.contains("pilot") or role.contains("cabin"):
        return "Airport information and passenger services are available inside the terminal."
    if role.contains("driver") or role.contains("taxi") or role.contains("delivery"):
        return "You can find local transport at the bus terminal. Please use the marked pedestrian crossings."
    if role.contains("farmer") or role.contains("agricultural"):
        return "The rural belt is beyond the city edge. Local farms and the co-operative serve nearby settlements."
    return "Welcome to Mwangaza City. If you need directions, check the city map for nearby public facilities."


func _build_name_tag() -> void:
    name_tag = Label3D.new()
    name_tag.name = "CitizenNameTag"
    name_tag.text = citizen_name + "\n" + occupation
    name_tag.position = Vector3(0.0, 2.05, 0.0)
    name_tag.font_size = 30
    name_tag.pixel_size = 0.0032
    name_tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    name_tag.modulate = Color(0.96, 0.97, 1.0, 0.96)
    name_tag.outline_size = 7
    name_tag.outline_modulate = Color(0.025, 0.035, 0.045, 0.96)
    name_tag.visible = false
    body_visual.add_child(name_tag)

func _build_speech_bubble() -> void:
    speech_bubble = Label3D.new()
    speech_bubble.name = "ConversationBubble"
    speech_bubble.position = Vector3(0.0, 2.28, 0.0)
    speech_bubble.font_size = 26
    speech_bubble.pixel_size = 0.0045
    speech_bubble.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    speech_bubble.modulate = Color(1.0, 0.96, 0.82)
    speech_bubble.outline_size = 8
    speech_bubble.outline_modulate = Color(0.04, 0.05, 0.06, 0.95)
    speech_bubble.visible = false
    body_visual.add_child(speech_bubble)

func _try_start_conversation() -> void:
    if conversation_partner != null:
        return
    # Only the lower instance ID initiates a pair, preventing duplicate conversations.
    for candidate in get_tree().get_nodes_in_group("ambient_citizens"):
        if candidate == self or not candidate is AmbientCitizen:
            continue
        var other := candidate as AmbientCitizen
        if not other.visible or other.speech_bubble == null:
            continue
        if get_instance_id() >= other.get_instance_id() or other.conversation_partner != null:
            continue
        var distance := global_position.distance_to(other.global_position)
        if distance >= 2.0 and distance <= 4.2:
            conversation_partner = other
            other.conversation_partner = self
            conversation_timer = 7.0
            other.conversation_timer = 7.0
            speech_phase = 0.0
            other.speech_phase = 1.2
            return

func _update_conversation(delta: float) -> bool:
    if conversation_partner == null or not is_instance_valid(conversation_partner):
        conversation_partner = null
        conversation_timer = 0.0
        if speech_bubble != null and is_instance_valid(speech_bubble):
            speech_bubble.visible = false
        return false
    if global_position.distance_to(conversation_partner.global_position) > 5.0:
        conversation_partner.conversation_partner = null
        if conversation_partner.speech_bubble != null and is_instance_valid(conversation_partner.speech_bubble):
            conversation_partner.speech_bubble.visible = false
        conversation_partner = null
        if speech_bubble != null and is_instance_valid(speech_bubble):
            speech_bubble.visible = false
        return false
    if speech_bubble == null or not is_instance_valid(speech_bubble):
        conversation_partner.conversation_partner = null
        conversation_partner = null
        return false
    conversation_timer -= delta
    speech_phase += delta
    var other_position := conversation_partner.global_position
    look_at(Vector3(other_position.x, global_position.y, other_position.z), Vector3.UP)
    # Citizens take turns speaking; the floating subtitle is visible only during a line.
    var speaking := fposmod(speech_phase, 3.2) < 1.65
    speech_bubble.visible = speaking
    if speaking:
        var lines := _social_dialogue_for_partner(conversation_partner)
        var voice_index := int(abs(hash(citizen_name + conversation_partner.citizen_name)) + int(speech_phase * 0.5)) % lines.size()
        speech_bubble.text = lines[voice_index]
        if voice_player != null and not voice_player.playing:
            var voice_path := "res://assets/audio/npc_line_%02d.wav" % voice_index
            if ResourceLoader.exists(voice_path):
                voice_player.stream = load(voice_path)
                voice_player.pitch_scale = randf_range(0.96, 1.04)
                voice_player.play()
    if conversation_timer <= 0.0:
        conversation_partner.conversation_partner = null
        conversation_partner.speech_bubble.visible = false
        conversation_partner = null
        speech_bubble.visible = false
    return true

func _social_dialogue_for_partner(other: AmbientCitizen) -> Array[String]:
    var first_role := occupation.to_lower()
    var second_role := other.occupation.to_lower()
    if (first_role.contains("nurse") or first_role.contains("doctor")) and (second_role.contains("driver") or second_role.contains("taxi")):
        return ["The hospital entrance needs to stay clear for ambulances.", "I will keep the pickup bay open. Thanks for the reminder.", "We have a busy shift today. Please drive carefully."]
    if (first_role.contains("teacher") or first_role.contains("student")) and (second_role.contains("teacher") or second_role.contains("student")):
        return ["Have you finished the assignment?", "I am on my way to class now.", "The library is quiet this afternoon."]
    if (first_role.contains("mechanic") or first_role.contains("engineer")) and (second_role.contains("driver") or second_role.contains("taxi")):
        return ["Your vehicle sounds like it needs a service.", "I will bring it by the workshop after my shift.", "The workshop can check the brakes and tyres."]
    if first_role.contains("vendor") or first_role.contains("trader") or second_role.contains("vendor") or second_role.contains("trader"):
        return ["Fresh produce came in this morning.", "I will stop by the market after work.", "The market is lively today."]
    return ["How is your shift going?", "Busy, but Mwangaza is doing well today.", "See you around the neighbourhood."]

func _capsule(parent: Node3D, part_name: String, pos: Vector3, radius: float, height: float, material: Material) -> void:
    var mesh := MeshInstance3D.new()
    mesh.name = part_name
    var shape := CapsuleMesh.new()
    shape.radius = radius
    shape.height = height
    mesh.mesh = shape
    mesh.position = pos
    mesh.material_override = material
    parent.add_child(mesh)

func _sphere(parent: Node3D, part_name: String, pos: Vector3, radius: float, material: Material, size: Vector3 = Vector3.ONE) -> void:
    var mesh := MeshInstance3D.new()
    mesh.name = part_name
    var shape := SphereMesh.new()
    shape.radius = radius
    shape.height = radius * 2.0
    mesh.mesh = shape
    mesh.scale = size
    mesh.position = pos
    mesh.material_override = material
    parent.add_child(mesh)

func _box(parent: Node3D, part_name: String, pos: Vector3, size: Vector3, material: Material) -> void:
    var mesh := MeshInstance3D.new()
    mesh.name = part_name
    var shape := BoxMesh.new()
    shape.size = size
    mesh.mesh = shape
    mesh.position = pos
    mesh.material_override = material
    parent.add_child(mesh)

func _material(color: Color) -> StandardMaterial3D:
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    material.roughness = 0.88
    return material
