extends Node3D
class_name SixCategoryExpansion

# Additive world layer for the six requested asset families. All placed content
# is local/offline and uses mobile-friendly collision primitives and LOD assets.

const ENGINEERING_DIR := "res://assets/external/security/engineering/"
const MILITARY_DIR := "res://assets/external/security/military/"
const PEOPLE_DIR := "res://assets/external/people/"
const RURAL_DIR := "res://assets/external/packs/rural-scavenging-settlements/"
const VOXEL_DIR := "res://assets/external/packs/voxel-city-districts/"
const BUNKER_DIR := "res://assets/external/packs/cold-war-missile-silo-and-command-bunker/"
const MILITARY_PACK_DIR := "res://assets/external/packs/armoured-column-and-field-camp/"
const ARMOURY_DIR := "res://assets/external/packs/fps-weapon-set-and-firing-range/"
const FACILITIES_DIR := "res://assets/external/packs/office-lobby-and-facilities/"
const MeshBoundsUtils = preload("res://scripts/mesh_bounds_utils.gd")

var flag_nodes: Array[Node3D] = []
var elapsed := 0.0

func _ready() -> void:
    name = "SixCategoryWorldExpansion"
    _build_military_compound()
    _build_military_support_areas()
    _build_engineering_yard()
    _build_rural_settlement()
    _build_civic_infrastructure()
    _install_national_flags()
    _spawn_expansion_citizens()

func _process(delta: float) -> void:
    elapsed += delta
    for index in range(flag_nodes.size()):
        var flag := flag_nodes[index]
        if is_instance_valid(flag):
            flag.rotation.z = sin(elapsed * 1.35 + float(index) * 0.7) * 0.075

func _material(color: Color, roughness := 0.84) -> StandardMaterial3D:
    var m := StandardMaterial3D.new()
    m.albedo_color = color
    m.roughness = roughness
    return m

func _box(parent: Node3D, label: String, pos: Vector3, size: Vector3, color: Color, collision := false) -> Node3D:
    var holder: Node3D = StaticBody3D.new() if collision else Node3D.new()
    holder.name = label
    holder.position = pos
    parent.add_child(holder)
    var mesh := MeshInstance3D.new()
    var shape_mesh := BoxMesh.new()
    shape_mesh.size = size
    mesh.mesh = shape_mesh
    mesh.material_override = _material(color)
    holder.add_child(mesh)
    if collision:
        var cs := CollisionShape3D.new()
        var shape := BoxShape3D.new()
        shape.size = size
        cs.shape = shape
        holder.add_child(cs)
    return holder

func _label(parent: Node3D, value: String, pos: Vector3, size := 30) -> void:
    var label := Label3D.new()
    label.text = value
    label.position = pos
    label.font_size = size
    label.pixel_size = 0.006
    label.modulate = Color(0.97, 0.91, 0.75)
    label.outline_size = 5
    label.outline_modulate = Color(0.05, 0.06, 0.05)
    parent.add_child(label)

func _place_asset(path: String, parent: Node3D, node_name: String, pos: Vector3, scale_value: float, yaw := 0.0) -> Node3D:
    if not ResourceLoader.exists(path):
        push_warning("Optional six-category asset missing: " + path)
        return null
    var packed := load(path) as PackedScene
    if packed == null:
        push_warning("Asset did not import as a PackedScene: " + path)
        return null
    var instance := packed.instantiate() as Node3D
    if instance == null:
        push_warning("Asset root is not Node3D: " + path)
        return null
    instance.name = node_name + "Visual" if node_name in ["VillageGoat_01", "VillageGoat_02", "VillageDairyCow", "VillageHen_01", "VillageHen_02"] else node_name
    instance.position = Vector3.ZERO if node_name in ["VillageGoat_01", "VillageGoat_02", "VillageDairyCow", "VillageHen_01", "VillageHen_02"] else pos
    instance.rotation.y = 0.0 if node_name in ["VillageGoat_01", "VillageGoat_02", "VillageDairyCow", "VillageHen_01", "VillageHen_02"] else yaw
    instance.scale = Vector3.ONE * scale_value
    if MeshBoundsUtils.sanitize_meshes(instance) <= 0:
        push_warning("Asset contains no renderable meshes: " + path)
        instance.free()
        return null
    if node_name in ["VillageGoat_01", "VillageGoat_02", "VillageDairyCow", "VillageHen_01", "VillageHen_02"]:
        var wildlife := CharacterBody3D.new()
        wildlife.name = node_name
        wildlife.position = pos
        wildlife.rotation.y = yaw
        wildlife.set_script(load("res://scripts/wildlife_actor.gd"))
        wildlife.set("species_id", "cow" if node_name == "VillageDairyCow" else ("chicken" if node_name.begins_with("VillageHen") else "goat"))
        wildlife.set("walk_speed", 0.32 if node_name == "VillageDairyCow" else (0.42 if node_name.begins_with("VillageHen") else 0.62))
        wildlife.set("wander_radius", 5.5 if node_name == "VillageDairyCow" else 6.5)
        wildlife.add_child(instance)
        parent.add_child(wildlife)
        return wildlife
    parent.add_child(instance)
    return instance

func _build_military_compound() -> void:
    var compound := Node3D.new()
    compound.name = "RepublicanDefenceCommandCompound"
    # The command compound belongs in the military district, not inside
    # the south-east expressway ramp's swept vehicle path.
    compound.position = Vector3(640.0, 0.0, 640.0)
    add_child(compound)
    _box(compound, "CommandCompoundApron", Vector3(0, -0.12, 0), Vector3(42, 0.22, 34), Color(0.28, 0.31, 0.27), true)
    # Keep the south entrance open for the vehicle gate.
    for side in [-1.0, 1.0]:
        _box(compound, "PerimeterWall", Vector3(side * 20.0, 1.5, 0), Vector3(0.6, 3.0, 34), Color(0.38, 0.40, 0.34), true)
    _box(compound, "PerimeterWallSouthWest", Vector3(-12.0, 1.5, 16.5), Vector3(16.0, 3.0, 0.6), Color(0.38, 0.40, 0.34), true)
    _box(compound, "PerimeterWallSouthEast", Vector3(12.0, 1.5, 16.5), Vector3(16.0, 3.0, 0.6), Color(0.38, 0.40, 0.34), true)
    _box(compound, "PerimeterWallNorth", Vector3(0, 1.5, -16.5), Vector3(40, 3.0, 0.6), Color(0.38, 0.40, 0.34), true)
    _place_asset(MILITARY_DIR + "army-base.glb", compound, "RepublicOfKENIYAAArmyBaseBuilding", Vector3(-8, 0, -7), 1.0)
    _place_asset(MILITARY_DIR + "military-barracks-building.glb", compound, "RepublicOfKENIYAABarracksBuilding", Vector3(11, 0, 7), 1.0)
    _box(compound, "CommandHQCollisionFootprint", Vector3(-8, 3.0, -7), Vector3(17, 6, 11), Color(0.64, 0.65, 0.58, 0.0), true)
    _box(compound, "BarracksCollisionFootprint", Vector3(11, 2.3, 7), Vector3(13, 4.6, 10), Color(0.53, 0.58, 0.48, 0.0), true)
    _place_asset(MILITARY_PACK_DIR + "armoured-column-and-field-camp-camp-gate-8eb20a37.glb", compound, "MainDefenceCompoundVehicleGate", Vector3(0, 0, 16.0), 1.1)
    _place_asset(MILITARY_PACK_DIR + "armoured-column-and-field-camp-checkpoint-hut-b8ad14ac.glb", compound, "MainGateGuardCheckpoint", Vector3(4.0, 0, 15.0), 0.9)
    _place_asset(MILITARY_PACK_DIR + "armoured-column-and-field-camp-guard-tower-0840fcb9.glb", compound, "NorthWestGuardTower", Vector3(-18.0, 0, -14.0), 0.9)
    _place_asset(MILITARY_PACK_DIR + "armoured-column-and-field-camp-guard-tower-0840fcb9.glb", compound, "NorthEastGuardTower", Vector3(18.0, 0, -14.0), 0.9)
    _place_asset(MILITARY_PACK_DIR + "armoured-column-and-field-camp-floodlight-86ab1674.glb", compound, "CompoundFloodlightWest", Vector3(-18.0, 0, 12.0), 0.9)
    _place_asset(MILITARY_PACK_DIR + "armoured-column-and-field-camp-floodlight-86ab1674.glb", compound, "CompoundFloodlightEast", Vector3(18.0, 0, 12.0), 0.9)
    _place_asset(MILITARY_PACK_DIR + "armoured-column-and-field-camp-field-office-ecddf835.glb", compound, "DefenceFieldOfficeAnnex", Vector3(-17.0, 0, 3.0), 0.9)
    _place_asset(MILITARY_PACK_DIR + "armoured-column-and-field-camp-mess-tent-ce387997.glb", compound, "DefencePersonnelMess", Vector3(16.0, 0, 1.0), 0.9)
    _place_asset(MILITARY_PACK_DIR + "armoured-column-and-field-camp-latrine-block-611d34f4.glb", compound, "DefencePersonnelSanitaryBlock", Vector3(17.0, 0, -7.0), 0.9)
    _place_asset(MILITARY_PACK_DIR + "armoured-column-and-field-camp-storage-container-8310d6ee.glb", compound, "DefenceLogisticsContainer", Vector3(-16.0, 0, -8.0), 0.9)
    _place_asset(MILITARY_PACK_DIR + "armoured-column-and-field-camp-generator-trailer-eddef7d9.glb", compound, "DefenceBackupGenerator", Vector3(-17.0, 0, -3.0), 0.85)
    _place_asset(MILITARY_PACK_DIR + "armoured-column-and-field-camp-radio-set-e2dd3ccc.glb", compound, "CompoundFieldRadioStation", Vector3(0, 0, -14.0), 0.8)
    _place_asset(BUNKER_DIR + "cold-war-missile-silo-and-command-bunker-perimeter-fen-25992505.glb", compound, "ReinforcedInnerSecurityFenceWest", Vector3(-19.2, 0, 0), 0.85, PI * 0.5)
    _place_asset(BUNKER_DIR + "cold-war-missile-silo-and-command-bunker-perimeter-fen-3aac4c43.glb", compound, "ReinforcedInnerSecurityFenceNorth", Vector3(0, 0, -15.6), 0.85)
    _place_asset(MILITARY_PACK_DIR + "armoured-column-and-field-camp-field-hospital-tent-47d1cc35.glb", compound, "DefenceMedicalAidStation", Vector3(-15.0, 0, 10.0), 0.85)
    _place_asset(MILITARY_PACK_DIR + "armoured-column-and-field-camp-field-ambulance-e6493b21.glb", compound, "DefenceMedicalAmbulance", Vector3(-13.0, 0, 13.0), 0.75)
    _place_asset(MILITARY_PACK_DIR + "armoured-column-and-field-camp-field-kitchen-f714a640.glb", compound, "DefenceFieldKitchen", Vector3(14.0, 0, 10.0), 0.85)
    _place_asset(MILITARY_PACK_DIR + "armoured-column-and-field-camp-supply-point-3ade4565.glb", compound, "DefenceQuartermasterSupplyPoint", Vector3(-15.0, 0, -11.0), 0.8)
    _place_asset(MILITARY_PACK_DIR + "armoured-column-and-field-camp-ration-crate-7a8b0c5d.glb", compound, "QuartermasterRationPallet", Vector3(-12.0, 0, -11.0), 0.7)
    _place_asset(MILITARY_PACK_DIR + "armoured-column-and-field-camp-water-bladder-b5ebc75e.glb", compound, "DefenceWaterReserve", Vector3(12.0, 0, -12.0), 0.8)
    _place_asset(MILITARY_PACK_DIR + "armoured-column-and-field-camp-fuel-dump-berm-1c456cc9.glb", compound, "SecuredFuelStorageBerm", Vector3(12.0, 0, -11.0), 0.65)
    _label(compound, "REPUBLIC OF KENIYAA • DEFENCE COMMAND", Vector3(-8, 6.5, -12.7), 26)
    _label(compound, "SERVICE BARRACKS", Vector3(11, 5.0, 1.6), 24)
    _build_enterable_room("Defence Command Headquarters", Vector3(320, 0, 0), Vector3(78, 0, 43) + Vector3(-8, 0, -7), Vector3(17, 6, 11), "HQ")
    _build_enterable_room("Military Barracks", Vector3(350, 0, 0), Vector3(78, 0, 43) + Vector3(11, 0, 7), Vector3(13, 4.6, 10), "BARRACKS")
    _build_enterable_room("Military Briefing and Operations Wing", Vector3(380, 0, 0), Vector3(78, 0, 43) + Vector3(-8, 0, 10), Vector3(12, 4.0, 8), "BRIEFING")
    # Dedicated support buildings inside the same compound.
    _place_asset(MILITARY_PACK_DIR + "armoured-column-and-field-camp-command-tent-5c85fae1.glb", compound, "DedicatedMilitaryBriefingBuilding", Vector3(-8, 0, 10), 0.95)
    _place_asset(MILITARY_PACK_DIR + "armoured-column-and-field-camp-field-office-ecddf835.glb", compound, "DedicatedMilitaryAdministrationBuilding", Vector3(11, 0, -7), 0.95)
    _place_asset(MILITARY_PACK_DIR + "armoured-column-and-field-camp-storage-container-8310d6ee.glb", compound, "DedicatedSecureStoresExterior", Vector3(7, 0, -9), 0.9)
    _place_asset(MILITARY_PACK_DIR + "armoured-column-and-field-camp-command-vehicle-8dff6e86.glb", compound, "DefenceCommandTransportParked", Vector3(2, 0, -10), 0.8)
    _place_asset(FACILITIES_DIR + "office-lobby-and-facilities-first-aid-station-45c261f6.glb", compound, "CompoundFirstAidCabinet", Vector3(-14, 0, 8), 0.7)
    _place_asset(FACILITIES_DIR + "office-lobby-and-facilities-fire-extinguisher-point-462a4c9a.glb", compound, "CompoundFireSafetyPoint", Vector3(-10, 0, 8), 0.7)
    _label(compound, "ENGINEERING WORKSHOP", Vector3(-7, 4.5, 8.2), 20)
    _label(compound, "SECURE STORES", Vector3(7, 4.3, -12.8), 20)
    _label(compound, "ADMINISTRATION", Vector3(11, 4.3, -10.8), 18)
    _build_enterable_room("Military Stores and Equipment Room", Vector3(410, 0, 0), Vector3(78, 0, 43) + Vector3(7, 0, -9), Vector3(9, 4, 7), "STORES")
    _build_enterable_room("Military Administration Office", Vector3(590, 0, 0), Vector3(78, 0, 43) + Vector3(11, 0, -7), Vector3(10, 4, 7), "OFFICE")

func _build_military_support_areas() -> void:
    var motor_pool := Node3D.new()
    motor_pool.name = "DefenceVehicleMotorPoolAndParking"
    motor_pool.position = Vector3(38.0, 0.0, 43.0)
    add_child(motor_pool)
    _box(motor_pool, "MotorPoolHardstand", Vector3(0, -0.10, 0), Vector3(34, 0.20, 24), Color(0.31, 0.33, 0.31), true)
    for row in range(2):
        for bay in range(5):
            _box(motor_pool, "ParkingBayLine", Vector3(-13.0 + float(bay) * 6.5, 0.015, -7.0 + float(row) * 13.0), Vector3(0.12, 0.025, 10.0), Color(0.88, 0.82, 0.57))
    _place_asset(MILITARY_DIR + "army-cargo-truck.glb", motor_pool, "MotorPoolArmyCargoTruck", Vector3(-11, 0, -6), 0.82)
    _place_asset(MILITARY_DIR + "cargo-truck-6x6.glb", motor_pool, "MotorPoolSixBySixTruck", Vector3(-4, 0, -6), 0.78)
    _place_asset(MILITARY_DIR + "apc-8x8.glb", motor_pool, "MotorPoolEightWheelAPC", Vector3(4, 0, -6), 0.72)
    _place_asset(MILITARY_DIR + "mrap-4x4.glb", motor_pool, "MotorPoolProtectedPatrolVehicle", Vector3(11, 0, -6), 0.78)
    _place_asset(MILITARY_PACK_DIR + "armoured-column-and-field-camp-recovery-vehicle-e6e1a9db.glb", motor_pool, "MotorPoolRecoveryVehicle", Vector3(-7, 0, 6), 0.8)
    _place_asset(MILITARY_PACK_DIR + "armoured-column-and-field-camp-supply-truck-a0414d94.glb", motor_pool, "MotorPoolSupplyTruck", Vector3(5, 0, 6), 0.8)
    _label(motor_pool, "DEFENCE MOTOR POOL • VEHICLE PARKING", Vector3(0, 3.2, -10.5), 20)

    var parade := Node3D.new()
    parade.name = "DefenceParadeAndAssemblyGround"
    parade.position = Vector3(78.0, 0.0, 10.0)
    add_child(parade)
    _box(parade, "ParadeGroundApron", Vector3(0, -0.10, 0), Vector3(42, 0.20, 24), Color(0.40, 0.42, 0.38), true)
    _box(parade, "ParadeGroundCentreLine", Vector3(0, 0.02, 0), Vector3(0.16, 0.025, 20), Color(0.91, 0.88, 0.75))
    for i in range(9):
        _box(parade, "AssemblyPositionMarker", Vector3(-16.0 + float(i) * 4.0, 0.025, 6.0), Vector3(1.2, 0.025, 0.12), Color(0.91, 0.88, 0.75))
    _make_flag(Vector3(0, 0.0, -9.0), "DefenceParadeNationalFlag", 1.0, parade)
    _label(parade, "REPUBLIC OF KENIYAA • PARADE & ASSEMBLY GROUND", Vector3(0, 3.2, -11.0), 19)

    var logistics := Node3D.new()
    logistics.name = "DefenceLogisticsAndLoadingArea"
    logistics.position = Vector3(112.0, 0.0, 43.0)
    add_child(logistics)
    _box(logistics, "LogisticsLoadingApron", Vector3(0, -0.10, 0), Vector3(30, 0.20, 22), Color(0.34, 0.35, 0.32), true)
    _place_asset(MILITARY_PACK_DIR + "armoured-column-and-field-camp-storage-container-8310d6ee.glb", logistics, "LogisticsStoresA", Vector3(-10, 0, -6), 0.85)
    _place_asset(MILITARY_PACK_DIR + "armoured-column-and-field-camp-storage-container-8310d6ee.glb", logistics, "LogisticsStoresB", Vector3(-2, 0, -6), 0.85)
    _place_asset(MILITARY_PACK_DIR + "armoured-column-and-field-camp-supply-truck-a0414d94.glb", logistics, "LoadingSupplyTruck", Vector3(8, 0, 5), 0.82)
    _place_asset(MILITARY_PACK_DIR + "armoured-column-and-field-camp-ration-crate-7a8b0c5d.glb", logistics, "LoadingRationPallet", Vector3(-10, 0, 5), 0.8)
    _place_asset(MILITARY_PACK_DIR + "armoured-column-and-field-camp-water-bladder-b5ebc75e.glb", logistics, "LogisticsWaterReserve", Vector3(5, 0, -7), 0.75)
    _label(logistics, "QUARTERMASTER • LOGISTICS & LOADING", Vector3(0, 3.0, -9.5), 18)

    var welfare := Node3D.new()
    welfare.name = "DefenceStaffWelfareAndAccommodation"
    welfare.position = Vector3(78.0, 0.0, 82.0)
    add_child(welfare)
    _box(welfare, "WelfareCourtyard", Vector3(0, -0.10, 0), Vector3(34, 0.20, 22), Color(0.37, 0.39, 0.34), true)
    _place_asset(MILITARY_PACK_DIR + "armoured-column-and-field-camp-squad-tent-347ece68.glb", welfare, "AccommodationTentAlpha", Vector3(-11, 0, -5), 1.0)
    _place_asset(MILITARY_PACK_DIR + "armoured-column-and-field-camp-squad-tent-347ece68.glb", welfare, "AccommodationTentBravo", Vector3(-2, 0, -5), 1.0)
    _place_asset(MILITARY_PACK_DIR + "armoured-column-and-field-camp-squad-tent-347ece68.glb", welfare, "AccommodationTentCharlie", Vector3(7, 0, -5), 1.0)
    _place_asset(MILITARY_PACK_DIR + "armoured-column-and-field-camp-mess-tent-ce387997.glb", welfare, "WelfareDiningAndMessTent", Vector3(-10, 0, 6), 0.9)
    _place_asset(MILITARY_PACK_DIR + "armoured-column-and-field-camp-latrine-block-611d34f4.glb", welfare, "WelfareWashroomBlock", Vector3(9, 0, 6), 0.9)
    _box(welfare, "RecreationShelter", Vector3(0, 2.0, 7), Vector3(8, 0.18, 4), Color(0.43, 0.36, 0.25))
    _box(welfare, "RecreationBench", Vector3(0, 0.55, 7), Vector3(5, 0.5, 0.6), Color(0.24, 0.28, 0.23))
    _label(welfare, "SERVICE PERSONNEL WELFARE & ACCOMMODATION", Vector3(0, 3.0, -9.5), 18)

    for post_x in [-18.0, 18.0]:
        _place_asset(MILITARY_PACK_DIR + "armoured-column-and-field-camp-checkpoint-hut-b8ad14ac.glb", motor_pool, "MotorPoolGuardPost", Vector3(post_x, 0, 10), 0.7)
    for fence_x in range(-3, 4):
        _place_asset(BUNKER_DIR + "cold-war-missile-silo-and-command-bunker-perimeter-fen-25992505.glb", parade, "ParadePerimeterFence_%02d" % (fence_x + 3), Vector3(float(fence_x) * 5.5, 0, -11.5), 0.65)

func _build_enterable_room(title: String, interior_origin: Vector3, exterior_origin: Vector3, dimensions: Vector3, kind: String) -> void:
    var room := Node3D.new()
    room.name = title.replace(" ", "") + "Interior"
    room.position = interior_origin
    add_child(room)
    var w := dimensions.x
    var d := dimensions.z
    var h := maxf(3.4, dimensions.y)
    _box(room, "InteriorFloor", Vector3(0, -0.18, 0), Vector3(w, 0.36, d), Color(0.38, 0.39, 0.35), true)
    _box(room, "BackWall", Vector3(0, h * 0.5, -d * 0.5), Vector3(w, h, 0.28), Color(0.68, 0.69, 0.63), true)
    _box(room, "LeftWall", Vector3(-w * 0.5, h * 0.5, 0), Vector3(0.28, h, d), Color(0.62, 0.64, 0.58), true)
    _box(room, "RightWall", Vector3(w * 0.5, h * 0.5, 0), Vector3(0.28, h, d), Color(0.62, 0.64, 0.58), true)
    _box(room, "FrontLeftWall", Vector3(-w * 0.34, h * 0.5, d * 0.5), Vector3(w * 0.32, h, 0.28), Color(0.62, 0.64, 0.58), true)
    _box(room, "FrontRightWall", Vector3(w * 0.34, h * 0.5, d * 0.5), Vector3(w * 0.32, h, 0.28), Color(0.62, 0.64, 0.58), true)
    _box(room, "Ceiling", Vector3(0, h, 0), Vector3(w, 0.2, d), Color(0.48, 0.50, 0.46), true)
    _label(room, title.to_upper(), Vector3(0, h - 0.45, -d * 0.5 + 0.4), 24)
    var desk_color := Color(0.24, 0.19, 0.13)
    if kind == "HQ":
        _box(room, "CommandConferenceTable", Vector3(0, 0.85, -0.2), Vector3(w * 0.48, 0.18, 2.4), desk_color)
        _place_asset(MILITARY_PACK_DIR + "armoured-column-and-field-camp-map-table-f2cad1bd.glb", room, "PhysicalOperationsMapTable", Vector3(0, 0, 1.6), 0.55)
        _place_asset(MILITARY_PACK_DIR + "armoured-column-and-field-camp-field-telephone-cda704df.glb", room, "CommandSecureFieldTelephone", Vector3(-w * 0.36, 0, d * 0.25), 0.55)
        _place_asset(BUNKER_DIR + "cold-war-missile-silo-and-command-bunker-teletype-mach-5fba0b7d.glb", room, "CommandMessageTerminal", Vector3(w * 0.34, 0, d * 0.23), 0.55)
        for x in [-w * 0.22, w * 0.22]:
            for z in [-1.7, 1.3]:
                _box(room, "BriefingChair", Vector3(x, 0.55, z), Vector3(0.7, 1.1, 0.7), Color(0.18, 0.23, 0.20))
        _box(room, "OperationsMapBoard", Vector3(0, 2.0, -d * 0.5 + 0.4), Vector3(w * 0.48, 1.3, 0.08), Color(0.16, 0.31, 0.25))
        _box(room, "CommandConsole", Vector3(-w * 0.32, 0.8, -d * 0.2), Vector3(2.2, 1.5, 0.8), Color(0.12, 0.17, 0.18))
        _place_asset(BUNKER_DIR + "cold-war-missile-silo-and-command-bunker-commander-cha-3b5c2575.glb", room, "CommandersErgonomicSeat", Vector3(-w * 0.28, 0, -d * 0.2), 0.65)
        _place_asset(BUNKER_DIR + "cold-war-missile-silo-and-command-bunker-communication-c7172f36.glb", room, "SecureCommunicationsConsole", Vector3(w * 0.28, 0, -d * 0.2), 0.55)
        _place_asset(BUNKER_DIR + "cold-war-missile-silo-and-command-bunker-wall-map-boar-b6bce47c.glb", room, "OperationalWallMap", Vector3(0, 0.2, -d * 0.5 + 0.65), 0.7)
    elif kind == "BARRACKS":
        _place_asset(MILITARY_PACK_DIR + "armoured-column-and-field-camp-mess-tins-78f0b9bb.glb", room, "BarracksPersonalMessEquipment", Vector3(0, 0, d * 0.32), 0.45)
        _place_asset(FACILITIES_DIR + "office-lobby-and-facilities-staff-locker-bank-aaf13317.glb", room, "BarracksSharedLockerBank", Vector3(0, 0, -d * 0.40), 0.65)
        _place_asset(FACILITIES_DIR + "office-lobby-and-facilities-canteen-table-6-seat-e4a98815.glb", room, "BarracksDiningTable", Vector3(0, 0, d * 0.05), 0.55)
        _place_asset(FACILITIES_DIR + "office-lobby-and-facilities-canteen-bench-90709384.glb", room, "BarracksDiningBench", Vector3(0, 0, d * 0.05 + 1.0), 0.55)
        _place_asset(FACILITIES_DIR + "office-lobby-and-facilities-water-dispenser-f53b156e.glb", room, "BarracksWaterDispenser", Vector3(w * 0.38, 0, -d * 0.40), 0.55)
        _place_asset(FACILITIES_DIR + "office-lobby-and-facilities-washroom-86555e34.glb", room, "BarracksWashroomModule", Vector3(-w * 0.38, 0, -d * 0.40), 0.55)
        _place_asset(BUNKER_DIR + "cold-war-missile-silo-and-command-bunker-ration-tin-st-05b0b951.glb", room, "BarracksRationStorage", Vector3(-w * 0.40, 0, -d * 0.36), 0.5)
        for x in [-w * 0.32, w * 0.32]:
            for z in [-d * 0.28, d * 0.24]:
                _box(room, "BunkBedFrame", Vector3(x, 0.5, z), Vector3(2.2, 0.35, 0.9), Color(0.20, 0.25, 0.21))
                _box(room, "BunkMattress", Vector3(x, 0.74, z), Vector3(2.05, 0.16, 0.82), Color(0.42, 0.48, 0.39))
                _box(room, "Locker", Vector3(x * 0.72, 1.1, z + 1.0), Vector3(0.7, 2.1, 0.7), Color(0.25, 0.31, 0.26))
                _place_asset(BUNKER_DIR + "cold-war-missile-silo-and-command-bunker-folding-cot-14cc0a5f.glb", room, "BarracksFoldableCot", Vector3(x, 0, z), 0.55)
    elif kind == "BRIEFING":
        _box(room, "BriefingTable", Vector3(0, 0.82, 0), Vector3(w * 0.58, 0.18, 2.0), desk_color)
        _place_asset(BUNKER_DIR + "cold-war-missile-silo-and-command-bunker-wall-map-boar-b6bce47c.glb", room, "BriefingOperationsWallMap", Vector3(0, 0.1, -d * 0.5 + 0.65), 0.65)
        _place_asset(MILITARY_PACK_DIR + "armoured-column-and-field-camp-radio-set-e2dd3ccc.glb", room, "BriefingRoomRadioSet", Vector3(w * 0.38, 0, -d * 0.20), 0.45)
        _place_asset(FACILITIES_DIR + "office-lobby-and-facilities-server-rack-42u-doors-02e5b888.glb", room, "BriefingWingSecureNetworkRack", Vector3(-w * 0.38, 0, -d * 0.25), 0.45)
        _place_asset(FACILITIES_DIR + "office-lobby-and-facilities-wall-clock-58c75f34.glb", room, "BriefingWingWallClock", Vector3(w * 0.35, 1.5, -d * 0.48), 0.5)
        _box(room, "BriefingDisplay", Vector3(0, 2.1, -d * 0.5 + 0.4), Vector3(w * 0.58, 1.3, 0.08), Color(0.12, 0.23, 0.26))
        for i in range(6):
            _box(room, "BriefingSeat", Vector3(-w * 0.34 + float(i) * 1.35, 0.5, 2.0), Vector3(0.65, 1.0, 0.65), Color(0.22, 0.27, 0.23))
    elif kind == "SCHOOL":
        _box(room, "TeacherDesk", Vector3(0, 0.85, -d * 0.28), Vector3(2.0, 0.16, 0.9), desk_color)
        _box(room, "ClassroomBlackboard", Vector3(0, 2.0, -d * 0.5 + 0.4), Vector3(w * 0.55, 1.15, 0.08), Color(0.08, 0.22, 0.16))
        for row in range(3):
            for col in range(3):
                _box(room, "StudentDesk", Vector3(-w * 0.30 + float(col) * 2.5, 0.72, -0.2 + float(row) * 1.45), Vector3(1.25, 0.14, 0.7), Color(0.34, 0.24, 0.14))
                _box(room, "StudentSeat", Vector3(-w * 0.30 + float(col) * 2.5, 0.4, 0.45 + float(row) * 1.45), Vector3(0.55, 0.55, 0.55), Color(0.22, 0.27, 0.24))
    elif kind == "CLINIC":
        for x in [-w * 0.27, w * 0.27]:
            _box(room, "ClinicExaminationBed", Vector3(x, 0.62, 0), Vector3(2.8, 0.25, 1.0), Color(0.80, 0.82, 0.78))
            _box(room, "ClinicPrivacyScreen", Vector3(x, 1.45, -1.2), Vector3(0.12, 1.7, 2.2), Color(0.68, 0.76, 0.72))
        _box(room, "ClinicReceptionCounter", Vector3(0, 0.8, d * 0.22), Vector3(w * 0.45, 1.4, 0.65), desk_color)
        _box(room, "ClinicMedicineCabinet", Vector3(0, 1.25, -d * 0.5 + 0.55), Vector3(1.4, 2.4, 0.65), Color(0.80, 0.83, 0.78))
    elif kind == "MARKET":
        for row in range(2):
            for col in range(3):
                var sx := -w * 0.30 + float(col) * w * 0.28
                var sz := -d * 0.22 + float(row) * 2.6
                _box(room, "MarketCounter", Vector3(sx, 0.72, sz), Vector3(2.4, 1.25, 1.25), Color(0.43, 0.25, 0.13))
                _box(room, "ProduceCrates", Vector3(sx, 1.42, sz), Vector3(1.8, 0.25, 0.9), Color(0.29, 0.43, 0.16))
    elif kind == "OFFICE":
        _box(room, "AdminDesk", Vector3(0, 0.85, -1.0), Vector3(3.2, 0.16, 1.1), desk_color)
        _place_asset(BUNKER_DIR + "cold-war-missile-silo-and-command-bunker-filing-cabine-7f691433.glb", room, "MilitaryPersonnelRecordsCabinet", Vector3(w * 0.34, 0, -d * 0.25), 0.55)
        _place_asset("res://assets/external/packs/office-lobby-and-facilities/office-lobby-and-facilities-large-format-printer-abcb3755.glb", room, "AdministrationDocumentPrinter", Vector3(-w * 0.34, 0, -d * 0.25), 0.45)
        _place_asset("res://assets/external/packs/office-lobby-and-facilities/office-lobby-and-facilities-office-waste-bin-4f708eb2.glb", room, "AdministrationWasteBin", Vector3(w * 0.38, 0, d * 0.32), 0.5)
        _place_asset(FACILITIES_DIR + "office-lobby-and-facilities-reception-desk-module-910ee715.glb", room, "MilitaryAdministrationReception", Vector3(0, 0, d * 0.30), 0.55)
        _place_asset(FACILITIES_DIR + "office-lobby-and-facilities-visitor-sign-in-kiosk-2321b7e6.glb", room, "MilitaryVisitorRegisterKiosk", Vector3(-w * 0.34, 0, d * 0.30), 0.5)
        _place_asset(FACILITIES_DIR + "office-lobby-and-facilities-comms-room-cf8b9842.glb", room, "MilitaryOfficeCommunicationsRoom", Vector3(0, 0, -d * 0.35), 0.45)
        _place_asset(FACILITIES_DIR + "office-lobby-and-facilities-confidential-waste-bin-40a689f4.glb", room, "SecureRecordsDisposal", Vector3(w * 0.38, 0, d * 0.30), 0.45)
        _box(room, "OfficeFilingCabinet", Vector3(-w * 0.34, 1.1, -d * 0.25), Vector3(0.9, 2.2, 0.7), Color(0.27, 0.32, 0.30))
        _box(room, "OfficeMeetingTable", Vector3(0, 0.82, 2.0), Vector3(w * 0.45, 0.16, 1.1), desk_color)
    elif kind == "TERMINAL":
        _box(room, "TerminalTicketCounter", Vector3(0, 0.9, -d * 0.28), Vector3(w * 0.55, 1.5, 0.8), desk_color)
        for i in range(5):
            _box(room, "TerminalWaitingSeat", Vector3(-w * 0.34 + float(i) * 2.0, 0.48, 1.7), Vector3(1.2, 0.55, 0.65), Color(0.22, 0.31, 0.34))
        _box(room, "DepartureInformationBoard", Vector3(0, 2.1, -d * 0.5 + 0.4), Vector3(w * 0.52, 1.0, 0.08), Color(0.10, 0.20, 0.22))
    elif kind == "WORKSHOP":
        _box(room, "WorkshopWorkbench", Vector3(0, 0.82, -1.0), Vector3(w * 0.55, 0.18, 1.0), desk_color)
        _box(room, "WorkshopToolCabinet", Vector3(-w * 0.34, 1.1, -d * 0.25), Vector3(0.8, 2.2, 0.7), Color(0.25, 0.30, 0.28))
        _box(room, "WorkshopServicePitCover", Vector3(0, 0.02, 1.9), Vector3(w * 0.45, 0.06, 1.4), Color(0.18, 0.20, 0.19))
    elif kind == "HOME":
        _box(room, "HomesteadBed", Vector3(-1.2, 0.52, -1.0), Vector3(2.4, 0.3, 1.4), Color(0.53, 0.42, 0.31))
        _box(room, "HomesteadTable", Vector3(1.4, 0.78, 1.0), Vector3(1.5, 0.15, 0.9), desk_color)
        _box(room, "HomesteadStorageChest", Vector3(1.8, 0.45, -1.7), Vector3(1.2, 0.8, 0.8), Color(0.31, 0.21, 0.12))
    elif kind == "STORES":
        for i in range(3):
            var rack_x := -w * 0.32 + float(i) * w * 0.32
            _place_asset(ARMOURY_DIR + "fps-weapon-set-and-firing-range-wall-weapon-rack-319c25b3.glb", room, "SecuredEquipmentRack_%02d" % i, Vector3(rack_x, 0, -d * 0.28), 0.55)
            _place_asset(ARMOURY_DIR + "fps-weapon-set-and-firing-range-ammo-shelf-ede2c0cc.glb", room, "SealedSupplyShelf_%02d" % i, Vector3(rack_x, 0, d * 0.20), 0.5)
        _place_asset(ARMOURY_DIR + "fps-weapon-set-and-firing-range-armourer-cabinet-a11c76c7.glb", room, "ArmourerSecureCabinet", Vector3(-w * 0.34, 0, d * 0.34), 0.5)
        _place_asset(ARMOURY_DIR + "fps-weapon-set-and-firing-range-gun-safe-a56b99f2.glb", room, "LockedEquipmentSafe", Vector3(w * 0.34, 0, d * 0.34), 0.5)
        _place_asset(BUNKER_DIR + "cold-war-missile-silo-and-command-bunker-code-authenti-8f0abaf2.glb", room, "ArmouryAccessControlTerminal", Vector3(0, 0, -d * 0.45), 0.4)
        _place_asset(BUNKER_DIR + "cold-war-missile-silo-and-command-bunker-clipboard-and-d6bed08e.glb", room, "ArmouryInventoryClipboard", Vector3(-w * 0.35, 0, d * 0.42), 0.45)
        _place_asset(FACILITIES_DIR + "office-lobby-and-facilities-fire-extinguisher-point-462a4c9a.glb", room, "ArmouryFireSafetyPoint", Vector3(w * 0.40, 0, -d * 0.38), 0.4)
        _place_asset(MILITARY_PACK_DIR + "armoured-column-and-field-camp-ammo-box-stack-75283474.glb", room, "SealedStoresCrates", Vector3(0, 0, d * 0.36), 0.5)
        _place_asset(BUNKER_DIR + "cold-war-missile-silo-and-command-bunker-filing-cabine-61f2d009.glb", room, "SecureDocumentCabinet", Vector3(0, 0, -d * 0.42), 0.45)
    else:
        for i in range(4):
            _box(room, "StorageRack", Vector3(-w * 0.32 + float(i) * 1.8, 1.1, -1.5), Vector3(1.3, 2.2, 0.45), Color(0.26, 0.32, 0.27))
        _place_asset(BUNKER_DIR + "cold-war-missile-silo-and-command-bunker-filing-cabine-61f2d009.glb", room, "SecureDocumentCabinet", Vector3(w * 0.32, 0, d * 0.15), 0.5)
    var inside := interior_origin + Vector3(0, 1.0, d * 0.5 - 1.4)
    var outside := exterior_origin + Vector3(0, 1.0, dimensions.z * 0.5 + 1.8)
    _door(title, exterior_origin + Vector3(0, 1.0, dimensions.z * 0.5 + 0.1), outside, inside, false)
    _door(title, interior_origin + Vector3(0, 1.0, d * 0.5 - 0.25), outside, inside, true)
    var light := OmniLight3D.new()
    light.position = Vector3(0, h - 0.35, 0)
    light.light_energy = 0.9
    light.omni_range = maxf(w, d) * 1.2
    room.add_child(light)

func _door(title: String, pos: Vector3, outside: Vector3, inside: Vector3, is_exit: bool) -> void:
    var door := StaticBody3D.new()
    door.name = title.replace(" ", "") + ("Exit" if is_exit else "Entrance")
    door.position = pos
    door.set_script(load("res://scripts/building_entrance.gd"))
    door.set("building_name", title)
    door.set("outside_position", outside)
    door.set("inside_position", inside)
    door.set("inside_door", is_exit)
    var mesh := MeshInstance3D.new()
    var box_mesh := BoxMesh.new()
    box_mesh.size = Vector3(1.5, 2.2, 0.16)
    mesh.mesh = box_mesh
    mesh.material_override = _material(Color(0.18, 0.24, 0.21))
    door.add_child(mesh)
    var cs := CollisionShape3D.new()
    var box_shape := BoxShape3D.new()
    box_shape.size = box_mesh.size
    cs.shape = box_shape
    door.add_child(cs)
    add_child(door)

func _build_engineering_yard() -> void:
    var yard := Node3D.new()
    yard.name = "MilitaryEngineeringAndRecoveryYard"
    # Keep the engineering yard inside the military district, clear of the CBD interchange ramps.
    yard.position = Vector3(430, 0, 640)
    add_child(yard)
    _box(yard, "EngineeringHardstand", Vector3(0, -0.1, 0), Vector3(38, 0.2, 23), Color(0.34, 0.35, 0.31), true)
    var equipment := [
        ["bulldozer-lod1.glb", Vector3(-12, 0, -5), 1.8],
        ["crawler-bulldozer.glb", Vector3(-3, 0, -5), 1.5],
        ["crawler-excavator-20t.glb", Vector3(7, 0, -5), 1.5],
        ["excavator-lod1.glb", Vector3(15, 0, 5), 1.8],
        ["mini-excavator.glb", Vector3(-3, 0, 6), 1.5],
        ["wheel-loader.glb", Vector3(8, 0, 6), 1.5]
    ]
    for item in equipment:
        _place_asset(ENGINEERING_DIR + str(item[0]), yard, str(item[0]).get_basename(), item[1], float(item[2]))
    var support_truck := _place_asset(MILITARY_DIR + "army-cargo-truck.glb", yard, "EngineeringSupportTruck", Vector3(-15, 0, 6), 1.2)
    var heavy_truck := _place_asset(MILITARY_DIR + "cargo-truck-6x6.glb", yard, "HeavyRecoverySupportTruck", Vector3(0, 0, 10), 1.0)
    _place_asset(VOXEL_DIR + "voxel-city-districts-flatbed-truck-8029d7e2.glb", yard, "EngineeringFlatbedTransport", Vector3(15, 0, -8), 1.4)
    _place_asset("res://assets/external/security/recovery/tow-truck-lod1.glb", yard, "DedicatedRotatorRecoveryTowTruck", Vector3(16, 0, 1), 1.35)
    if support_truck != null:
        _make_flag(Vector3(0, 3.0, 0), "OfficialEngineeringVehicleFlag", 0.55, support_truck)
    if heavy_truck != null:
        _make_flag(Vector3(0, 3.1, 0), "OfficialHeavySupportVehicleFlag", 0.55, heavy_truck)
    _label(yard, "DEFENCE ENGINEERING • PLANT & RECOVERY", Vector3(0, 3.2, -10), 22)
    _box(yard, "ServiceBay", Vector3(-18, 2, -10), Vector3(7, 4, 6), Color(0.48, 0.51, 0.46), true)
    _label(yard, "FLEET SERVICE BAY", Vector3(-18, 4.3, -13.2), 18)
    _build_enterable_room("Military Engineering Workshop", Vector3(620, 0, 0), yard.global_position + Vector3(-18, 0, -10), Vector3(7, 4, 6), "WORKSHOP")

func _build_rural_settlement() -> void:
    var village := Node3D.new()
    village.name = "KijijiChaMwangazaRuralSettlement"
    # Place the rural settlement inside its registered agricultural district,
    # not on top of the CBD east connector at x=118 m.
    village.position = Vector3(-640, 0, 320)
    add_child(village)
    _box(village, "VillageEarthRoad", Vector3(0, -0.08, 0), Vector3(75, 0.16, 10), Color(0.42, 0.34, 0.23), true)
    var houses := [
        Vector3(-25, 0, -15), Vector3(-10, 0, -18), Vector3(8, 0, -17),
        Vector3(24, 0, -12), Vector3(-23, 0, 15), Vector3(-5, 0, 18),
        Vector3(15, 0, 15), Vector3(30, 0, 13)
    ]
    for i in range(houses.size()):
        var pos: Vector3 = houses[i]
        var model := _place_asset("res://assets/external/buildings/african-village-house.glb", village, "VillageHome_%02d" % i, pos, 2.6, float(i % 3) * 0.18)
        if model == null:
            _box(village, "VillageHomeFallback", pos + Vector3(0, 1.6, 0), Vector3(7, 3.2, 6), Color(0.62, 0.48, 0.31), true)
    _place_asset(RURAL_DIR + "rural-scavenging-settlements-hand-pump-well-head-3d244b64.glb", village, "CommunityWaterWell", Vector3(-2, 0, 2), 1.5)
    _place_asset(RURAL_DIR + "rural-scavenging-settlements-barn-mansard-roof-34cb3c49.glb", village, "LivestockBarn", Vector3(34, 0, -20), 1.8)
    _place_asset(RURAL_DIR + "rural-scavenging-settlements-rural-water-trough-a5f61574.glb", village, "LivestockWaterTrough", Vector3(32, 0, -12), 1.5)
    _place_asset("res://assets/external/rural/animals/nubian-goat.glb", village, "VillageGoat_01", Vector3(38, 0, -8), 0.5, 0.4)
    _place_asset("res://assets/external/rural/animals/nubian-goat.glb", village, "VillageGoat_02", Vector3(42, 0, -8), 0.5, -0.3)
    _place_asset("res://assets/external/rural/animals/belted-galloway-cow.glb", village, "VillageDairyCow", Vector3(35, 0, -8), 0.85, PI * 0.5)
    _place_asset("res://assets/external/rural/animals/farm-chicken.glb", village, "VillageHen_01", Vector3(38, 0, -12), 0.24)
    _place_asset("res://assets/external/rural/animals/farm-chicken.glb", village, "VillageHen_02", Vector3(42, 0, -12), 0.24)
    _place_asset(RURAL_DIR + "rural-scavenging-settlements-market-notice-shelter-636d94cf.glb", village, "VillageMarketShelter", Vector3(4, 0, 3), 1.6)
    _place_asset(RURAL_DIR + "rural-scavenging-settlements-village-notice-board-8d9e4391.glb", village, "VillageNoticeBoard", Vector3(-9, 0, 4), 1.4)
    _place_asset(RURAL_DIR + "rural-scavenging-settlements-washhouse-shell-fc544348.glb", village, "VillageWashhouse", Vector3(24, 0, 23), 1.6)
    _box(village, "CommunityFarmPlot", Vector3(-28, 0.02, 29), Vector3(20, 0.08, 14), Color(0.25, 0.31, 0.16), false)
    for row in range(5):
        for col in range(8):
            _box(village, "CropRow", Vector3(-36 + float(col) * 2.2, 0.18, 24 + float(row) * 2.2), Vector3(0.12, 0.25, 1.3), Color(0.31, 0.44, 0.18))
    _box(village, "VillageSchool", Vector3(-33, 2.2, -25), Vector3(12, 4.4, 8), Color(0.76, 0.67, 0.46), true)
    _label(village, "KIJIJI PRIMARY SCHOOL", Vector3(-33, 4.8, -29.2), 20)
    _box(village, "VillageClinic", Vector3(34, 2.0, 20), Vector3(11, 4, 8), Color(0.73, 0.75, 0.68), true)
    _label(village, "COMMUNITY HEALTH CLINIC", Vector3(34, 4.4, 15.8), 18)
    _box(village, "VillageMarketStalls", Vector3(3, 1.2, 11), Vector3(18, 2.4, 5), Color(0.49, 0.28, 0.16), true)
    _label(village, "KIJIJI MARKET", Vector3(3, 2.7, 8.2), 20)
    _box(village, "LivestockPen", Vector3(40, 0.7, -8), Vector3(13, 1.4, 10), Color(0.48, 0.38, 0.25), true)
    for x in [-6.0, -3.0, 0.0, 3.0, 6.0]:
        _box(village, "PenRail", Vector3(40 + x, 0.75, -13), Vector3(0.12, 1.3, 0.12), Color(0.26, 0.18, 0.11))
        _box(village, "PenRail", Vector3(40 + x, 0.75, -3), Vector3(0.12, 1.3, 0.12), Color(0.26, 0.18, 0.11))
    _label(village, "LIVESTOCK & SMALLHOLDER FARMS", Vector3(20, 3.0, -28), 18)
    _build_enterable_room("Kijiji Primary School", Vector3(440, 0, 0), village.global_position + Vector3(-33, 0, -25), Vector3(12, 4.4, 8), "SCHOOL")
    _build_enterable_room("Kijiji Community Clinic", Vector3(470, 0, 0), village.global_position + Vector3(34, 0, 20), Vector3(11, 4, 8), "CLINIC")
    _build_enterable_room("Kijiji Market Cooperative", Vector3(500, 0, 0), village.global_position + Vector3(3, 0, 11), Vector3(18, 3.5, 8), "MARKET")
    _build_enterable_room("Kijiji Family Homestead", Vector3(530, 0, 0), village.global_position + Vector3(-25, 0, -15), Vector3(7, 3.2, 6), "HOME")

func _build_civic_infrastructure() -> void:
    var district := Node3D.new()
    district.name = "ExpandedCivicInfrastructureDistrict"
    district.position = Vector3(-82, 0, 82)
    add_child(district)
    _box(district, "BusTerminalApron", Vector3(0, -0.08, 0), Vector3(48, 0.16, 24), Color(0.25, 0.28, 0.27), true)
    _place_asset("res://assets/external/vehicles/city-bus-01.glb", district, "CivicBusTerminalVehicle", Vector3(-12, 0, 8), 1.6, PI * 0.5)
    _box(district, "BusTerminalConcourseExterior", Vector3(-12, 2, -5), Vector3(15, 4, 9), Color(0.67, 0.66, 0.57), true)
    _place_asset(VOXEL_DIR + "voxel-city-districts-arcade-market-80e7a9d7.glb", district, "CivicMarketArcade", Vector3(12, 0, -8), 1.7)
    _place_asset(VOXEL_DIR + "voxel-city-districts-market-stall-2214718c.glb", district, "CivicMarketStallA", Vector3(8, 0, 8), 1.5)
    _place_asset(VOXEL_DIR + "voxel-city-districts-market-stall-2214718c.glb", district, "CivicMarketStallB", Vector3(15, 0, 8), 1.5)
    _place_asset(VOXEL_DIR + "voxel-city-districts-clinic-cross-ea2616a4.glb", district, "CivicClinicLandmark", Vector3(-20, 0, -8), 1.8)
    _place_asset(VOXEL_DIR + "voxel-city-districts-primary-school-04d29a6e.glb", district, "CivicPrimarySchool", Vector3(-20, 0, 8), 1.8)
    _label(district, "MWANGAZA PUBLIC TRANSPORT & MARKET DISTRICT", Vector3(0, 3.4, -13), 20)
    _build_enterable_room("Mwangaza Bus Terminal Concourse", Vector3(560, 0, 0), district.global_position + Vector3(-12, 0, -5), Vector3(15, 4, 9), "TERMINAL")
    _build_enterable_room("Mwangaza Civic Market Arcade", Vector3(650, 0, 0), district.global_position + Vector3(12, 0, -8), Vector3(15, 4, 10), "MARKET")
    # Connect the existing urban grid to the rural settlement and civic extension.
    _box(self, "NorthRuralConnectorRoad", Vector3(101, 0.03, 8), Vector3(65, 0.12, 8), Color(0.075, 0.085, 0.095), true)
    _box(self, "WestCivicConnectorRoad", Vector3(-82, 0.03, 82), Vector3(55, 0.12, 8), Color(0.075, 0.085, 0.095), true)

func _install_national_flags() -> void:
    _make_flag(Vector3(78, 8.2, 30), "DefenceCommandNationalFlag")
    _make_flag(Vector3(-82, 7.2, 82), "MwangazaCivicFlag")
    _make_flag(Vector3(78, 4.0, 69), "EngineeringYardFlag")
    _make_flag(Vector3(0, 7.0, -14), "CentralGovernmentFlag")
    # Official support vehicle flag: a compact pole fixed to the engineering truck bay.
    

func _make_flag(pos: Vector3, flag_name: String, size_scale := 1.0, parent: Node3D = null) -> void:
    var assembly := Node3D.new()
    assembly.name = flag_name
    assembly.position = pos
    var flag_parent: Node3D = self if parent == null else parent
    flag_parent.add_child(assembly)
    _box(assembly, "Flagpole", Vector3(0, 2.0 * size_scale, 0), Vector3(0.09, 4.0 * size_scale, 0.09), Color(0.72, 0.74, 0.73))
    var cloth := Node3D.new()
    cloth.name = "AnimatedNationalFlag"
    cloth.position = Vector3(1.25 * size_scale, 3.65 * size_scale, 0)
    assembly.add_child(cloth)
    var width := 3.0 * size_scale
    var height := 2.0 * size_scale
    var official_flag := load("res://assets/national/keniyaa-national-flag.svg") as Texture2D
    if official_flag != null:
        var flag_surface := MeshInstance3D.new()
        flag_surface.name = "OfficialKENIYAAFlagArtwork"
        var flag_mesh := PlaneMesh.new()
        flag_mesh.size = Vector2(width, height)
        flag_surface.mesh = flag_mesh
        flag_surface.rotation.x = PI * 0.5
        flag_surface.position.z = 0.055 * size_scale
        var flag_material := StandardMaterial3D.new()
        flag_material.albedo_texture = official_flag
        flag_material.cull_mode = BaseMaterial3D.CULL_DISABLED
        flag_material.roughness = 0.92
        flag_surface.material_override = flag_material
        cloth.add_child(flag_surface)
    else:
        push_warning("Official KENIYAA flag SVG did not import; using a visible emergency flag marker.")
        _box(cloth, "FlagArtworkFallback", Vector3(0, 0, 0), Vector3(width, height, 0.05), Color(0.06, 0.28, 0.30))
    flag_nodes.append(cloth)

func _spawn_expansion_citizens() -> void:
    var citizen_script: Script = load("res://scripts/ambient_citizen.gd")
    if citizen_script == null:
        push_error("Six-category civilian population could not load ambient citizen controller.")
        return
    var residents := [
        ["Kendi", "Teacher", Vector3(85, 0, -17), Vector3(85, 0, -17), Vector3(100, 0, 0)],
        ["Musa", "Student", Vector3(91, 0, -19), Vector3(85, 0, -17), Vector3(100, 0, 0)],
        ["Achieng", "Doctor", Vector3(152, 0, 28), Vector3(152, 0, 28), Vector3(130, 0, 8)],
        ["Baraka", "Trader", Vector3(121, 0, 19), Vector3(121, 0, 19), Vector3(118, 0, 8)],
        ["Naliaka", "Market vendor", Vector3(118, 0, 13), Vector3(121, 0, 19), Vector3(118, 0, 8)],
        ["Kamau", "Driver", Vector3(111, 0, 7), Vector3(38, 0, 22), Vector3(118, 0, 8)],
        ["Tatu", "Road worker", Vector3(80, 0, 68), Vector3(80, 0, 68), Vector3(78, 0, 66)],
        ["Omari", "Mechanic", Vector3(83, 0, 69), Vector3(83, 0, 69), Vector3(78, 0, 66)],
        ["Defence Officer", "Military guard", Vector3(74, 0, 40), Vector3(74, 0, 40), Vector3(78, 0, 43)],
        ["Service Member", "Military", Vector3(88, 0, 48), Vector3(88, 0, 48), Vector3(78, 0, 43)],
        ["Commander Njoroge", "Military commander", Vector3(86, 0, 38), Vector3(70, 0, 36), Vector3(78, 0, 43)],
        ["Officer Wanjiku", "Military officer", Vector3(82, 0, 39), Vector3(75, 0, 40), Vector3(78, 0, 43)],
        ["Guard Otieno", "Military guard", Vector3(72, 0, 47), Vector3(72, 0, 47), Vector3(78, 0, 43)],
        ["Guard Mwangi", "Military guard", Vector3(95, 0, 42), Vector3(95, 0, 42), Vector3(78, 0, 43)],
        ["Quartermaster Asha", "Military administrator", Vector3(89, 0, 39), Vector3(89, 0, 39), Vector3(78, 0, 43)],
        ["Mechanic Kiptoo", "Military mechanic", Vector3(31, 0, 43), Vector3(31, 0, 43), Vector3(38, 0, 43)],
        ["Sergeant Barasa", "Military soldier", Vector3(91, 0, 49), Vector3(91, 0, 49), Vector3(78, 0, 43)]
    ]
    for row in residents:
        var actor := CharacterBody3D.new()
        actor.set_script(citizen_script)
        actor.set("citizen_name", str(row[0]))
        actor.set("occupation", str(row[1]))
        actor.set("home_position", row[2])
        actor.set("work_position", row[3])
        actor.set("leisure_position", row[4])
        actor.set("skin_color", Color(0.31, 0.18, 0.12))
        actor.set("clothing_color", Color(0.25, 0.34, 0.22) if str(row[1]).to_lower().contains("military") or str(row[1]).to_lower().contains("guard") else Color(0.48, 0.30, 0.18))
        actor.position = row[2]
        add_child(actor)
