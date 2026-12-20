extends StaticBody3D

@export var interaction_title: String = "Information"
@export_multiline var interaction_text: String = ""
@export var mission_update: String = ""

func interact(_actor: Node) -> void:
    if not MissionState.has_interacted(name):
        MissionState.record_interaction(name)
        if not mission_update.is_empty():
            MissionState.update_objective(mission_update)
        MissionState.dialogue_requested.emit(interaction_title, interaction_text)
