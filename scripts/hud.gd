extends CanvasLayer

var objective_label: Label
var dialogue_panel: PanelContainer
var dialogue_label: Label
var dialogue_close_button: Button

func _ready() -> void:
    var root := Control.new()
    root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    root.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(root)

    var panel := PanelContainer.new()
    panel.position = Vector2(18.0, 16.0)
    panel.custom_minimum_size = Vector2(410.0, 132.0)
    panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
    root.add_child(panel)

    var content := VBoxContainer.new()
    content.add_theme_constant_override("separation", 5)
    panel.add_child(content)

    var title := Label.new()
    title.text = "CITY OF LAWS  |  MWANGAZA CITY"
    title.add_theme_font_size_override("font_size", 19)
    content.add_child(title)

    var status_label := Label.new()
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
    controls.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
    controls.position = Vector2(18.0, -28.0)
    controls.add_theme_font_size_override("font_size", 13)
    root.add_child(controls)

    dialogue_panel = PanelContainer.new()
    dialogue_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
    dialogue_panel.position = Vector2(-300.0, -150.0)
    dialogue_panel.custom_minimum_size = Vector2(600.0, 112.0)
    dialogue_panel.visible = false
    dialogue_panel.mouse_filter = Control.MOUSE_FILTER_STOP
    root.add_child(dialogue_panel)

    var dialogue_content := VBoxContainer.new()
    dialogue_panel.add_child(dialogue_content)
    dialogue_label = Label.new()
    dialogue_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    dialogue_label.add_theme_font_size_override("font_size", 17)
    dialogue_content.add_child(dialogue_label)
    dialogue_close_button = Button.new()
    dialogue_close_button.text = "Continue"
    dialogue_close_button.custom_minimum_size = Vector2(110.0, 36.0)
    dialogue_close_button.size_flags_horizontal = Control.SIZE_SHRINK_END
    dialogue_close_button.pressed.connect(_close_dialogue)
    dialogue_content.add_child(dialogue_close_button)

    if DisplayServer.is_touchscreen_available():
        controls.visible = false
        _add_touch_controls(root)

    MissionState.objective_changed.connect(_on_objective_changed)
    MissionState.dialogue_requested.connect(_on_dialogue_requested)
    _on_objective_changed(MissionState.current_objective)

func _add_touch_controls(root: Control) -> void:
    _make_action_button(root, "↑", "move_forward", Vector2(94.0, -190.0), Vector2(62.0, 62.0))
    _make_action_button(root, "↓", "move_back", Vector2(94.0, -62.0), Vector2(62.0, 62.0))
    _make_action_button(root, "←", "move_left", Vector2(28.0, -126.0), Vector2(62.0, 62.0))
    _make_action_button(root, "→", "move_right", Vector2(160.0, -126.0), Vector2(62.0, 62.0))
    _make_action_button(root, "JUMP", "jump", Vector2(-220.0, -82.0), Vector2(86.0, 64.0))
    _make_action_button(root, "SPRINT", "sprint", Vector2(-310.0, -82.0), Vector2(82.0, 64.0))
    _make_action_button(root, "INTERACT", "interact", Vector2(-220.0, -156.0), Vector2(176.0, 58.0))
    var save_button := Button.new()
    save_button.text = "SAVE GAME"
    save_button.custom_minimum_size = Vector2(112.0, 48.0)
    save_button.set_anchors_preset(Control.PRESET_TOP_RIGHT)
    save_button.position = Vector2(-130.0, 18.0)
    save_button.pressed.connect(_save_local_game)
    root.add_child(save_button)

func _make_action_button(root: Control, caption: String, action: String, offset: Vector2, button_size: Vector2) -> void:
    var button := Button.new()
    button.text = caption
    button.custom_minimum_size = button_size
    button.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT if offset.x < 0.0 else Control.PRESET_BOTTOM_LEFT)
    button.position = offset
    button.add_theme_font_size_override("font_size", 15)
    button.button_down.connect(_press_action.bind(action))
    button.button_up.connect(_release_action.bind(action))
    root.add_child(button)

func _save_local_game() -> void:
    var players := get_tree().get_nodes_in_group("player")
    if not players.is_empty():
        SaveManager.save_game(players[0])
        _on_dialogue_requested("CITY OF LAWS", "Your progress has been saved on this device.")

func _press_action(action: String) -> void:
    Input.action_press(action)

func _release_action(action: String) -> void:
    Input.action_release(action)

func _close_dialogue() -> void:
    dialogue_panel.visible = false

func _on_objective_changed(objective: String) -> void:
    objective_label.text = "FIRST MISSION: A PLACE TO SLEEP\n" + objective

func _on_dialogue_requested(speaker: String, line: String) -> void:
    dialogue_label.text = speaker + "\n" + line
    dialogue_panel.visible = true
