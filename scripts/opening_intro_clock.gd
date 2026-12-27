extends Node
var boot_started_msec: int = 0
func _init() -> void:
    boot_started_msec = Time.get_ticks_msec()
func get_elapsed_seconds() -> float:
    return float(Time.get_ticks_msec() - boot_started_msec) / 1000.0
