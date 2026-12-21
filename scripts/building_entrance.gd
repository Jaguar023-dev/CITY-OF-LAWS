extends StaticBody3D
class_name BuildingEntrance

@export var building_name: String = "Building"
@export var outside_position: Vector3 = Vector3.ZERO
@export var inside_position: Vector3 = Vector3.ZERO
@export var inside_door: bool = false

func interact(actor: Node) -> void:
    if not actor is CharacterBody3D:
        return
    var body := actor as CharacterBody3D
    if inside_door:
        body.global_position = outside_position
        body.rotation.y = 0.0
        body.set_meta("inside_building", false)
        MissionState.dialogue_requested.emit(building_name, "You have exited " + building_name + ".")
    else:
        body.global_position = inside_position
        body.rotation.y = PI
        body.set_meta("inside_building", true)
        MissionState.dialogue_requested.emit(building_name, "You have entered " + building_name + ". Explore the interior and use the exit door to return outside.")
    body.velocity = Vector3.ZERO
