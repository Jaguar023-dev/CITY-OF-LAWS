extends Node

signal objective_changed(new_objective: String)
signal dialogue_requested(speaker: String, line: String)

var current_objective: String = "Explore the bus terminal and find someone who can help."
var mission_started: bool = true
var completed_interactions: Array[String] = []

func update_objective(new_objective: String) -> void:
    if new_objective == current_objective:
        return
    current_objective = new_objective
    objective_changed.emit(current_objective)

func record_interaction(interaction_id: String) -> void:
    if not completed_interactions.has(interaction_id):
        completed_interactions.append(interaction_id)

func has_interacted(interaction_id: String) -> bool:
    return completed_interactions.has(interaction_id)
