extends StaticBody3D
class_name GuestHouseDoor

@export var destination: Vector3 = Vector3.ZERO
@export var arrival_message: String = "You have entered Sunrise Guest House."

func interact(actor: Node) -> void:
    if actor is Node3D:
        actor.global_position = destination
        if actor is CharacterBody3D:
            actor.velocity = Vector3.ZERO
        MissionState.dialogue_requested.emit("Sunrise Guest House", arrival_message)
