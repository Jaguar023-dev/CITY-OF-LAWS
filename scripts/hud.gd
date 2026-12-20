extends CanvasLayer

var status_label: Label
var objective_label: Label
var dialogue_panel: PanelContainer
var dialogue_label: Label

func _ready() -> void:
    var panel := PanelContainer.new()
    panel.position = Vector2(18.0, 16.0)
    panel.custom_minimum_size = Vector2(410.0, 132.0)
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
    objective_label.text = "FIRST MISSION: A PLACE TO SLEEP\nExplore the bus terminal and find someone who can help."
    objective_label.add_theme_font_size_override("font_size", 14)
    objective_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    content.add_child(objective_label)

    var controls := Label.new()
    controls.text = "WASD move  •  SHIFT sprint  •  SPACE jump  •  E interact  •  Drag to look"
    controls.position = Vector2(20.0, -38.0)
    controls.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
    controls.add_theme_font_size_override("font_size", 13)
    add_child(controls)

    dialogue_panel = PanelContainer.new()
    dialogue_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
    dialogue_panel.position = Vector2(-300.0, -155.0)
    dialogue_panel.custom_minimum_size = Vector2(600.0, 110.0)
    dialogue_panel.visible = false
    add_child(dialogue_panel)

    dialogue_label = Label.new()
    dialogue_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    dialogue_label.add_theme_font_size_override("font_size", 17)
    dialogue_panel.add_child(dialogue_label)

    if MissionState:
        MissionState.objective_changed.connect(_on_objective_changed)
        MissionState.dialogue_requested.connect(_on_dialogue_requested)
        _on_objective_changed(MissionState.current_objective)

func _on_objective_changed(objective: String) -> void:
    objective_label.text = "FIRST MISSION: A PLACE TO SLEEP\n" + objective

func _on_dialogue_requested(speaker: String, line: String) -> void:
    dialogue_label.text = speaker + "\n" + line
    dialogue_panel.visible = true
