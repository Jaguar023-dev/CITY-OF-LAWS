extends Node
class_name CityAudioManager

var ambience_player: AudioStreamPlayer

func _ready() -> void:
    ambience_player = AudioStreamPlayer.new()
    ambience_player.name = "MwangazaCityAmbience"
    ambience_player.volume_db = -23.0
    add_child(ambience_player)
    var ambience_path := "res://assets/audio/mwangaza_ambience.wav"
    if ResourceLoader.exists(ambience_path):
        ambience_player.stream = load(ambience_path)
        ambience_player.finished.connect(_loop_ambience)
        ambience_player.play()

func _loop_ambience() -> void:
    if ambience_player != null and ambience_player.stream != null:
        ambience_player.play()
