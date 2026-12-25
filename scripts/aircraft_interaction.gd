extends Area3D
## Thin interaction proxy; forwards the player's interact ray to its aircraft body.
func interact(player: Node3D) -> void:
    var aircraft := get_parent()
    if aircraft != null and aircraft.has_method("interact"):
        aircraft.call("interact", player)
