extends CanvasLayer

var status_label: Label

func _ready() -> void:
    status_label = Label.new()
    status_label.position = Vector2(22, 18)
    status_label.add_theme_font_size_override("font_size", 20)
    status_label.add_theme_color_override("font_color", Color(0.92, 0.95, 0.98))
    status_label.text = "CITY OF LAWS  |  MWANGAZA CITY\nJAGUAR  •  Newcomer"
    add_child(status_label)

    var help := Label.new()
    help.position = Vector2(22, 88)
    help.add_theme_font_size_override("font_size", 14)
    help.add_theme_color_override("font_color", Color(0.8, 0.85, 0.9))
    help.text = "WASD move  •  SHIFT sprint  •  SPACE jump  •  Mouse look  •  ESC release cursor"
    add_child(help)
