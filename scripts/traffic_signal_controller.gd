extends Node3D
class_name MwangazaTrafficSignalController
## Two-phase city junction signals shared by all AI traffic actors.

const CYCLE_SECONDS := 20.0
const GREEN_SECONDS := 8.0
const AMBER_SECONDS := 2.0

var cycle_clock: float = 0.0
var signal_heads: Array[Dictionary] = []

func _ready() -> void:
    name = "CityTrafficSignals"
    add_to_group("city_traffic_signals")
    _build_signal_heads()
    _refresh_visuals()

func _process(delta: float) -> void:
    cycle_clock = fposmod(cycle_clock + delta, CYCLE_SECONDS)
    _refresh_visuals()

func is_green_for(direction: Vector3) -> bool:
    var phase := cycle_clock
    if phase < GREEN_SECONDS:
        return absf(direction.z) > absf(direction.x)
    if phase < GREEN_SECONDS + AMBER_SECONDS:
        return false
    if phase < GREEN_SECONDS * 2.0 + AMBER_SECONDS:
        return absf(direction.x) > absf(direction.z)
    return false

func get_phase_name() -> String:
    if cycle_clock < GREEN_SECONDS:
        return "NORTH_SOUTH_GREEN"
    if cycle_clock < GREEN_SECONDS + AMBER_SECONDS:
        return "NORTH_SOUTH_AMBER"
    if cycle_clock < GREEN_SECONDS * 2.0 + AMBER_SECONDS:
        return "EAST_WEST_GREEN"
    return "EAST_WEST_AMBER"

func _build_signal_heads() -> void:
    var junctions := [Vector3(-52.0, 0.0, -52.0), Vector3(52.0, 0.0, -52.0), Vector3(52.0, 0.0, 52.0), Vector3(-52.0, 0.0, 52.0)]
    for point in junctions:
        for axis_index in range(2):
            var vertical_axis := axis_index == 0
            var pole := Node3D.new()
            pole.position = point + Vector3(6.0 + float(axis_index) * 0.65, 0.0, 6.0)
            pole.rotation.y = 0.0 if vertical_axis else PI * 0.5
            add_child(pole)
            var post := MeshInstance3D.new()
            var post_mesh := CylinderMesh.new()
            post_mesh.top_radius = 0.055
            post_mesh.bottom_radius = 0.075
            post_mesh.height = 4.2
            post.mesh = post_mesh
            post.position.y = 2.1
            var metal := StandardMaterial3D.new()
            metal.albedo_color = Color(0.12, 0.14, 0.15)
            post.material_override = metal
            pole.add_child(post)
            var housing := MeshInstance3D.new()
            var housing_mesh := BoxMesh.new()
            housing_mesh.size = Vector3(0.34, 0.92, 0.25)
            housing.mesh = housing_mesh
            housing.position = Vector3(0.0, 4.25, 0.0)
            housing.material_override = metal
            pole.add_child(housing)
            var lamps: Array[MeshInstance3D] = []
            var colors := [Color(0.95, 0.025, 0.015), Color(1.0, 0.55, 0.015), Color(0.02, 0.85, 0.12)]
            for lamp_index in range(3):
                var lamp := MeshInstance3D.new()
                var lamp_mesh := SphereMesh.new()
                lamp_mesh.radius = 0.105
                lamp_mesh.height = 0.21
                lamp.mesh = lamp_mesh
                lamp.position = Vector3(0.0, 4.55 - float(lamp_index) * 0.29, 0.145)
                var material := StandardMaterial3D.new()
                material.albedo_color = colors[lamp_index]
                material.emission_enabled = true
                material.emission = colors[lamp_index]
                material.emission_energy_multiplier = 0.0
                lamp.material_override = material
                pole.add_child(lamp)
                lamps.append(lamp)
            signal_heads.append({"lamps": lamps, "vertical_axis": vertical_axis})

func _refresh_visuals() -> void:
    var phase := get_phase_name()
    for head in signal_heads:
        var vertical_axis := bool(head["vertical_axis"])
        var green := phase == ("NORTH_SOUTH_GREEN" if vertical_axis else "EAST_WEST_GREEN")
        var amber := phase == ("NORTH_SOUTH_AMBER" if vertical_axis else "EAST_WEST_AMBER")
        var active_index := 2 if green else (1 if amber else 0)
        var lamps: Array = head["lamps"]
        for index in range(lamps.size()):
            var material := (lamps[index] as MeshInstance3D).material_override as StandardMaterial3D
            material.emission_energy_multiplier = 1.6 if index == active_index else 0.04
