extends CanvasLayer

class CityMiniMap extends Control:
    var player_ref: Node3D

    func _process(_delta: float) -> void:
        queue_redraw()

    func _draw() -> void:
        var map_size := size
        draw_rect(Rect2(Vector2.ZERO, map_size), Color(0.035, 0.055, 0.065, 0.94), true)
        var scale_factor := minf(map_size.x, map_size.y) / 180.0
        var centre := map_size * 0.5
        # The map mirrors the actual 180 m city grid and its seven-by-seven roads.
        for index in range(-3, 4):
            var road_x := centre.x + float(index) * 18.0 * scale_factor
            var road_y := centre.y + float(index) * 18.0 * scale_factor
            draw_rect(Rect2(Vector2(road_x - 4.0 * scale_factor, 0.0), Vector2(8.0 * scale_factor, map_size.y)), Color(0.20, 0.23, 0.24), true)
            draw_rect(Rect2(Vector2(0.0, road_y - 4.0 * scale_factor), Vector2(map_size.x, 8.0 * scale_factor)), Color(0.20, 0.23, 0.24), true)
        # Civic destinations and the opening mission's guest house.
        _point(Vector3(9.0, 0.0, -9.0), centre, scale_factor, Color(0.35, 0.72, 0.95), 4.0)
        _point(Vector3(27.0, 0.0, 27.0), centre, scale_factor, Color(0.35, 0.72, 0.95), 4.0)
        _point(Vector3(-27.0, 0.0, 27.0), centre, scale_factor, Color(0.35, 0.72, 0.95), 4.0)
        _point(Vector3(45.0, 0.0, 45.0), centre, scale_factor, Color(1.0, 0.78, 0.25), 5.0)
        _point(Vector3(-27.0, 0.0, 9.0), centre, scale_factor, Color(0.95, 0.66, 0.28), 4.0)
        _point(Vector3(-9.0, 0.0, 45.0), centre, scale_factor, Color(0.35, 0.80, 0.72), 4.0)
        _point(Vector3(9.0, 0.0, -27.0), centre, scale_factor, Color(0.88, 0.82, 0.48), 4.0)
        _point(Vector3(45.0, 0.0, 9.0), centre, scale_factor, Color(0.70, 0.72, 0.76), 4.0)
        if player_ref == null or not is_instance_valid(player_ref):
            return
        for citizen in get_tree().get_nodes_in_group("ambient_citizens"):
            if citizen is Node3D:
                _point(citizen.global_position, centre, scale_factor, Color(0.42, 0.82, 0.62), 2.0)
        var player_point := _map_position(player_ref.global_position, centre, scale_factor)
        draw_circle(player_point, 6.0, Color(1.0, 1.0, 1.0))
        var forward := -player_ref.global_transform.basis.z
        var direction := Vector2(forward.x, forward.z).normalized()
        draw_line(player_point, player_point + direction * 13.0, Color(1.0, 0.88, 0.48), 3.0)
        draw_rect(Rect2(Vector2.ZERO, map_size), Color(0.65, 0.72, 0.70, 0.85), false, 2.0)

    func _map_position(world_position: Vector3, centre: Vector2, scale_factor: float) -> Vector2:
        return centre + Vector2(world_position.x, world_position.z) * scale_factor

    func _point(world_position: Vector3, centre: Vector2, scale_factor: float, colour: Color, radius: float) -> void:
        draw_circle(_map_position(world_position, centre, scale_factor), radius, colour)


var objective_label: Label
var dialogue_panel: PanelContainer
var dialogue_label: Label
var dialogue_close_button: Button

func _ready() -> void:
    add_to_group("game_hud")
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

    var minimap_panel := PanelContainer.new()
    minimap_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
    minimap_panel.position = Vector2(-212.0, 16.0)
    minimap_panel.custom_minimum_size = Vector2(196.0, 214.0)
    minimap_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
    root.add_child(minimap_panel)
    var map_content := VBoxContainer.new()
    map_content.add_theme_constant_override("separation", 3)
    minimap_panel.add_child(map_content)
    var map_title := Label.new()
    map_title.text = "MWANGAZA  •  CITY MAP"
    map_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    map_title.add_theme_font_size_override("font_size", 12)
    map_content.add_child(map_title)
    var minimap := CityMiniMap.new()
    minimap.custom_minimum_size = Vector2(180.0, 180.0)
    minimap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    minimap.player_ref = get_tree().get_first_node_in_group("player") as Node3D
    map_content.add_child(minimap)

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

    var mission_state: Node = get_node_or_null("/root/MissionState")
    if mission_state != null:
        var objective_signal: Signal = mission_state.get("objective_changed")
        var dialogue_signal: Signal = mission_state.get("dialogue_requested")
        objective_signal.connect(_on_objective_changed)
        dialogue_signal.connect(_on_dialogue_requested)
        _on_objective_changed(str(mission_state.get("current_objective")))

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
        var save_manager: Node = get_node_or_null("/root/SaveManager")
        if save_manager != null:
            save_manager.call("save_game", players[0])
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

func show_world_message(speaker: String, line: String) -> void:
    _on_dialogue_requested(speaker, line)
