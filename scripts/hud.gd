extends CanvasLayer

var status_label: Label
var objective_label: Label
var prompt_label: Label

func _ready() -> void:
    var panel := PanelContainer.new()
    panel.position = Vector2(18.0, 16.0)
    panel.custom_minimum_size = Vector2(390.0, 122.0)
    add_child(panel)

    var content := VBoxContainer.new()
    content.add_theme_constant_override("separation", 5)
    panel.add_child(content)

    var title := Label.new()
    title.text = "CITY OF LAWS  |  MWANGAZA CITY"
    title.add_theme_font_size_override("font_size", 19)
    content.add_child(title)

    status_label = Label.new()
    status_label.text = "JAGUAR  •  NEWCOMER"
    status_label.add_theme_font_size_override("font_size", 14)
    content.add_child(status_label)

    objective_label = Label.new()
    objective_label.text = "FIRST MISSION: A PLACE TO SLEEP\nFind your first lead in the city."
    objective_label.add_theme_font_size_override("font_size", 14)
    content.add_child(objective_label)

    prompt_label = Label.new()
    prompt_label.text = "WASD move  •  SHIFT sprint  •  SPACE jump  •  E interact  •  Drag to look"
    prompt_label.position = Vector2(20.0, -42.0)
    prompt_label.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
    prompt_label.add_theme_font_size_override("font_size", 13)
    add_child(prompt_label)

    if MissionState:
        MissionState.objective_changed.connect(_on_objective_changed)
        _on_objective_changed(MissionState.current_objective)

func _on_objective_changed(objective: String) -> void:
    objective_label.text = "FIRST MISSION: A PLACE TO SLEEP\n" + objective
