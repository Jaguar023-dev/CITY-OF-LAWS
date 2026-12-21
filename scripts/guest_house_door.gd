extends StaticBody3D
class_name GuestHouseDoor

@export var destination: Vector3 = Vector3.ZERO
@export var arrival_message: String = "You have entered Sunrise Guest House."
@export var mission_objective: String = ""

func interact(actor: Node) -> void:
    if actor is Node3D:
        actor.global_position = destination
        if actor is CharacterBody3D:
            actor.velocity = Vector3.ZERO
        if not mission_objective.is_empty():
            MissionState.update_objective(mission_objective)
        MissionState.dialogue_requested.emit("Sunrise Guest House", arrival_message)
