extends CanvasLayer

class CityMiniMap extends Control:
    signal map_requested
    var player_ref: Node3D
    var map_data: Dictionary = {}
    var route_path: Array[Vector3] = []
    func _process(_delta: float) -> void:
        queue_redraw()
    func _draw() -> void:
        draw_rect(Rect2(Vector2.ZERO,size),Color(0.035,0.055,0.065,0.96),true)
        if player_ref == null or not is_instance_valid(player_ref):
            return
        var centre := size * 0.5
        var scale_factor := minf(size.x,size.y) / 190.0
        var player_position := player_ref.global_position
        for road in map_data.get("roads",[]):
            var points: Array = road.get("path",[road.get("from",Vector3.ZERO),road.get("to",Vector3.ZERO)])
            if points.size() < 2:
                continue
            var line := PackedVector2Array()
            for point in points:
                line.append(centre+Vector2(point.x-player_position.x,point.z-player_position.z)*scale_factor)
            if line.size() >= 2:
                var road_class := str(road.get("class","local"))
                var colour := Color(0.85,0.65,0.30) if road_class in ["highway","highway_ramp","flyover"] else Color(0.39,0.52,0.54)
                draw_polyline(line,colour,2.0 if road_class in ["highway","primary"] else 1.1,true)
        if route_path.size() >= 2:
            var route_line := PackedVector2Array()
            for route_point in route_path:
                route_line.append(centre+Vector2(route_point.x-player_position.x,route_point.z-player_position.z)*scale_factor)
            draw_polyline(route_line,Color(0.12,1.0,0.76),3.0,true)
        for marker in map_data.get("landmarks",[]):
            var position: Vector3 = marker.get("position",Vector3.ZERO)
            var offset := Vector2(position.x-player_position.x,position.z-player_position.z)
            if offset.length() < 88.0:
                draw_circle(centre+offset*scale_factor,2.3,Color(0.95,0.77,0.36))
        var emergency_services := get_tree().get_first_node_in_group("emergency_services")
        if emergency_services != null:
            for unit in emergency_services.call("get_unit_registry"):
                if str(unit.get("status","available")) == "available":
                    continue
                var unit_position: Vector3 = unit.get("current_position",Vector3.ZERO)
                var unit_offset := Vector2(unit_position.x-player_position.x,unit_position.z-player_position.z)
                if unit_offset.length() < 88.0:
                    var unit_colour := Color(0.28,0.58,1.0) if str(unit.get("service","")) == "police" else (Color(1.0,0.36,0.14) if str(unit.get("service","")) == "fire" else Color(0.96,0.94,0.80))
                    draw_circle(centre+unit_offset*scale_factor,4.0,unit_colour)
            for incident in emergency_services.call("get_active_incident_registry"):
                var target: Vector3 = incident.get("location",Vector3.ZERO)
                var target_offset := Vector2(target.x-player_position.x,target.z-player_position.z)
                if target_offset.length() < 88.0:
                    draw_circle(centre+target_offset*scale_factor,4.2,Color(1.0,0.12,0.10))
        var forward := -player_ref.global_transform.basis.z
        var direction := Vector2(forward.x,forward.z).normalized()
        draw_line(centre,centre+direction*13.0,Color(1.0,0.88,0.48),3.0)
        draw_circle(centre,5.5,Color(0.10,0.78,1.0))
        draw_rect(Rect2(Vector2.ZERO,size),Color(0.65,0.72,0.70,0.85),false,2.0)
    func _gui_input(event: InputEvent) -> void:
        if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
            map_requested.emit()
            accept_event()
        elif event is InputEventScreenTouch and event.pressed:
            map_requested.emit()
            accept_event()


var objective_label: Label
var dialogue_panel: PanelContainer
var dialogue_label: Label
var dialogue_close_button: Button
var map_data: Dictionary = {}
var map_overlay: Control
var map_view: MwangazaWorldMapView
var map_info_label: Label
var map_search: LineEdit
var map_destination := Vector3(INF,0.0,INF)
var selected_map_location: Dictionary = {}
var previous_mouse_mode := Input.MOUSE_MODE_VISIBLE
var minimap_view: CityMiniMap
var emergency_status_label: Label
var emergency_refresh_clock: float = 0.0
var mission_board_panel: PanelContainer
var mission_board_list: VBoxContainer
var gameplay_status_label: Label
var phone_panel: PanelContainer

func _ready() -> void:
    process_mode = Node.PROCESS_MODE_ALWAYS
    add_to_group("game_hud")
    var map_player := get_tree().get_first_node_in_group("player") as Node3D
    map_data = preload("res://scripts/map_data.gd").build()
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
    gameplay_status_label = Label.new()
    gameplay_status_label.add_theme_font_size_override("font_size", 13)
    content.add_child(gameplay_status_label)
    var mission_button := Button.new()
    mission_button.text = "MISSION BOARD  •  ECONOMY & PROGRESSION"
    mission_button.custom_minimum_size = Vector2(300, 38)
    mission_button.pressed.connect(_toggle_mission_board)
    content.add_child(mission_button)
    var phone_button := Button.new()
    phone_button.text = "SMARTPHONE  •  CONTACTS / SERVICES / CAMERA"
    phone_button.custom_minimum_size = Vector2(300, 38)
    phone_button.pressed.connect(_toggle_phone_panel)
    content.add_child(phone_button)
    _add_emergency_dispatch_controls(content)
    emergency_status_label = Label.new()
    emergency_status_label.text = "ACTIVE RESPONSES: none"
    emergency_status_label.add_theme_font_size_override("font_size", 11)
    emergency_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    content.add_child(emergency_status_label)

    var minimap_panel := PanelContainer.new()
    minimap_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
    minimap_panel.position = Vector2(-212.0, 16.0)
    minimap_panel.custom_minimum_size = Vector2(196.0, 214.0)
    minimap_panel.mouse_filter = Control.MOUSE_FILTER_STOP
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
    minimap_view = minimap
    minimap.custom_minimum_size = Vector2(180.0, 180.0)
    minimap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    minimap.player_ref = map_player
    minimap.map_data = map_data
    minimap.mouse_filter = Control.MOUSE_FILTER_STOP
    minimap.map_requested.connect(_open_world_map)
    map_content.add_child(minimap)
    var open_map_button := Button.new()
    open_map_button.text = "OPEN FULL WORLD MAP"
    open_map_button.custom_minimum_size = Vector2(180.0,36.0)
    open_map_button.pressed.connect(_open_world_map)
    map_content.add_child(open_map_button)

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

    _build_world_map_overlay(root,map_player)
    _build_mission_board(root)
    _build_phone_panel(root)
    _refresh_gameplay_status()

    var mission_state: Node = get_node_or_null("/root/MissionState")
    if mission_state != null:
        var objective_signal: Signal = mission_state.get("objective_changed")
        var dialogue_signal: Signal = mission_state.get("dialogue_requested")
        objective_signal.connect(_on_objective_changed)
        dialogue_signal.connect(_on_dialogue_requested)
        _on_objective_changed(str(mission_state.get("current_objective")))




func _process(delta: float) -> void:
    emergency_refresh_clock += delta
    if emergency_refresh_clock < 1.0:
        return
    emergency_refresh_clock = 0.0
    _refresh_gameplay_status()
    if emergency_status_label == null:
        return
    var services := get_tree().get_first_node_in_group("emergency_services")
    if services == null:
        emergency_status_label.text = "ACTIVE RESPONSES: unavailable"
        return
    var active: Array = services.call("get_active_incident_registry")
    if active.is_empty():
        emergency_status_label.text = "ACTIVE RESPONSES: none"
        return
    var lines: Array[String] = []
    for incident in active.slice(0, 3):
        lines.append("%s %s • %s" % [str(incident.get("id","")), str(incident.get("type","")).to_upper(), str(incident.get("status","")).replace("_"," ").to_upper()])
    emergency_status_label.text = "ACTIVE RESPONSES: " + " | ".join(lines)

func _build_mission_board(root: Control) -> void:
    mission_board_panel = PanelContainer.new()
    mission_board_panel.name = "MissionBoard"
    mission_board_panel.set_anchors_preset(Control.PRESET_CENTER)
    mission_board_panel.position = Vector2(-310.0, -260.0)
    mission_board_panel.custom_minimum_size = Vector2(620.0, 520.0)
    mission_board_panel.visible = false
    mission_board_panel.z_index = 30
    root.add_child(mission_board_panel)
    var content := VBoxContainer.new()
    mission_board_panel.add_child(content)
    var heading := Label.new()
    heading.text = "MWANGAZA CITY • MISSION BOARD"
    heading.add_theme_font_size_override("font_size", 20)
    content.add_child(heading)
    var help := Label.new()
    help.text = "Choose one available assignment. Reach its real city destination to complete it and receive the listed reward."
    help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    content.add_child(help)
    mission_board_list = VBoxContainer.new()
    content.add_child(mission_board_list)
    var close := Button.new()
    close.text = "CLOSE"
    close.custom_minimum_size = Vector2(120, 42)
    close.pressed.connect(func() -> void: mission_board_panel.visible = false)
    content.add_child(close)
    _refresh_mission_board()

func _toggle_mission_board() -> void:
    if mission_board_panel == null:
        return
    mission_board_panel.visible = not mission_board_panel.visible
    if mission_board_panel.visible:
        _refresh_mission_board()

func _refresh_mission_board() -> void:
    if mission_board_list == null:
        return
    for child in mission_board_list.get_children():
        child.queue_free()
    var state := get_node_or_null("/root/MissionState")
    if state == null:
        return
    var active_id := str(state.get("active_mission_id"))
    var summary: Dictionary = state.call("get_player_summary")
    var balance := Label.new()
    balance.text = "Cash: KSh %d    Level: %d    XP: %d" % [int(summary.get("cash", 0)), int(summary.get("level", 1)), int(summary.get("experience", 0))]
    mission_board_list.add_child(balance)
    if not active_id.is_empty():
        var active_label := Label.new()
        active_label.text = "ACTIVE: " + str(state.get("current_objective"))
        active_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        mission_board_list.add_child(active_label)
        var abandon := Button.new()
        abandon.text = "ABANDON ACTIVE ASSIGNMENT"
        abandon.pressed.connect(func() -> void: state.call("abandon_mission"); _refresh_mission_board())
        mission_board_list.add_child(abandon)
    for mission in state.call("get_mission_catalog"):
        var mission_id := str(mission.get("id", ""))
        var mission_state := str(mission.get("state", "available"))
        var row := HBoxContainer.new()
        mission_board_list.add_child(row)
        var detail := Label.new()
        detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        detail.text = "%s • %s\n%s\nKSh %d  |  %d XP  |  %s" % [str(mission.get("name", "")), str(mission.get("category", "")), str(mission.get("description", "")), int(mission.get("reward", 0)), int(mission.get("xp", 0)), mission_state.to_upper()]
        row.add_child(detail)
        if mission_state == "available" and active_id.is_empty():
            var accept := Button.new()
            accept.text = "ACCEPT"
            accept.custom_minimum_size = Vector2(92, 42)
            accept.pressed.connect(func() -> void: state.call("accept_mission", mission_id); _refresh_mission_board())
            row.add_child(accept)

func _refresh_gameplay_status() -> void:
    if gameplay_status_label == null:
        return
    var state := get_node_or_null("/root/MissionState")
    if state == null:
        return
    var summary: Dictionary = state.call("get_player_summary")
    gameplay_status_label.text = "CASH KSh %d  •  LEVEL %d  •  XP %d" % [int(summary.get("cash", 0)), int(summary.get("level", 1)), int(summary.get("experience", 0))]

func _input(event: InputEvent) -> void:
    if map_overlay != null and map_overlay.visible and event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
        _close_world_map()
        get_viewport().set_input_as_handled()


func _build_world_map_overlay(root: Control, map_player: Node3D) -> void:
    map_overlay = Control.new()
    map_overlay.name = "FullScreenWorldMap"
    map_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    map_overlay.visible = false
    map_overlay.process_mode = Node.PROCESS_MODE_ALWAYS
    map_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
    root.add_child(map_overlay)
    var background := ColorRect.new()
    background.color = Color(0.025,0.045,0.05,0.98)
    background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    background.mouse_filter = Control.MOUSE_FILTER_IGNORE
    map_overlay.add_child(background)
    map_view = preload("res://scripts/world_map_view.gd").new() as MwangazaWorldMapView
    map_view.name = "AuthoritativeMapCanvas"
    map_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    map_view.offset_top = 72.0
    map_view.offset_bottom = -104.0
    map_view.mouse_filter = Control.MOUSE_FILTER_STOP
    map_view.configure(map_data,map_player)
    map_view.location_selected.connect(_on_map_location_selected)
    map_view.destination_selected.connect(_on_map_destination_selected)
    map_overlay.add_child(map_view)
    var top := PanelContainer.new()
    top.set_anchors_preset(Control.PRESET_TOP_WIDE)
    top.offset_left = 10.0
    top.offset_top = 8.0
    top.offset_right = -10.0
    top.offset_bottom = 64.0
    map_overlay.add_child(top)
    var top_row := HBoxContainer.new()
    top_row.add_theme_constant_override("separation",8)
    top.add_child(top_row)
    var back := Button.new()
    back.text = "BACK"
    back.custom_minimum_size = Vector2(82,42)
    back.pressed.connect(_close_world_map)
    top_row.add_child(back)
    var map_title := Label.new()
    map_title.text = "MWANGAZA CITY  •  WORLD MAP"
    map_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    map_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    map_title.add_theme_font_size_override("font_size",16)
    top_row.add_child(map_title)
    map_search = LineEdit.new()
    map_search.placeholder_text = "Search locations"
    map_search.custom_minimum_size = Vector2(150,40)
    map_search.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    map_search.text_changed.connect(func(value: String): map_view.set_search_filter(value))
    top_row.add_child(map_search)
    var zoom_out := Button.new()
    zoom_out.text = "−"
    zoom_out.custom_minimum_size = Vector2(42,42)
    zoom_out.pressed.connect(func(): map_view.zoom_by(0.78))
    top_row.add_child(zoom_out)
    var zoom_in := Button.new()
    zoom_in.text = "+"
    zoom_in.custom_minimum_size = Vector2(42,42)
    zoom_in.pressed.connect(func(): map_view.zoom_by(1.28))
    top_row.add_child(zoom_in)
    var bottom := PanelContainer.new()
    bottom.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
    bottom.offset_left = 10.0
    bottom.offset_top = -96.0
    bottom.offset_right = -10.0
    bottom.offset_bottom = -8.0
    map_overlay.add_child(bottom)
    var bottom_row := HBoxContainer.new()
    bottom_row.add_theme_constant_override("separation",8)
    bottom.add_child(bottom_row)
    map_info_label = Label.new()
    map_info_label.text = "Tap a marker for details or an open map area to choose a destination."
    map_info_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    map_info_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    map_info_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    map_info_label.add_theme_font_size_override("font_size",12)
    bottom_row.add_child(map_info_label)
    var current_button := Button.new()
    current_button.text = "MY LOCATION"
    current_button.custom_minimum_size = Vector2(104,42)
    current_button.pressed.connect(map_view.focus_player)
    bottom_row.add_child(current_button)
    var route_button := Button.new()
    route_button.text = "ROUTE"
    route_button.custom_minimum_size = Vector2(82,42)
    route_button.pressed.connect(_request_map_route)
    bottom_row.add_child(route_button)
    var clear_button := Button.new()
    clear_button.text = "CLEAR"
    clear_button.custom_minimum_size = Vector2(72,42)
    clear_button.pressed.connect(_clear_map_route)
    bottom_row.add_child(clear_button)

func _open_world_map() -> void:
    if map_overlay == null or map_view == null:
        return
    previous_mouse_mode = Input.mouse_mode
    Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
    map_overlay.visible = true
    map_view.focus_player()
    map_info_label.text = "Tap a marker for details or an open map area to choose a destination."
    get_tree().paused = true

func _close_world_map() -> void:
    if map_overlay == null:
        return
    map_overlay.visible = false
    get_tree().paused = false
    if not DisplayServer.is_touchscreen_available():
        Input.mouse_mode = previous_mouse_mode

func _on_map_location_selected(location: Dictionary) -> void:
    selected_map_location = location
    map_destination = location.get("position",Vector3.ZERO)
    var access_text := " • Enterable interior" if bool(location.get("accessible",false)) else " • Exterior location"
    map_info_label.text = str(location.get("name","Location")) + " | " + str(location.get("category","landmark")) + access_text

func _on_map_destination_selected(position: Vector3) -> void:
    map_destination = position
    selected_map_location = {}
    map_info_label.text = "Destination selected at X %.0f, Z %.0f. Press ROUTE." % [position.x,position.z]

func _request_map_route() -> void:
    var players := get_tree().get_nodes_in_group("player")
    if players.is_empty() or not is_instance_valid(players[0]):
        map_info_label.text = "Route unavailable: player position is missing."
        return
    if is_inf(map_destination.x) or is_inf(map_destination.z):
        map_info_label.text = "Select a destination marker or tap the map first."
        return
    var result: Dictionary = preload("res://scripts/map_data.gd").find_route(players[0].global_position,map_destination,map_data.get("roads",[]))
    if not bool(result.get("ok",false)):
        map_view.clear_route()
        map_info_label.text = "No route: " + str(result.get("error","road graph disconnected"))
        return
    var path: Array[Vector3] = []
    for point in result.get("path",[]):
        path.append(point)
    map_view.set_route(path)
    if minimap_view != null:
        minimap_view.route_path = path
    map_info_label.text = "Route ready | %.0f m | %d route points" % [float(result.get("distance_m",0.0)),path.size()]

func _clear_map_route() -> void:
    map_destination = Vector3(INF,0.0,INF)
    selected_map_location = {}
    if map_view != null:
        map_view.clear_route()
    if minimap_view != null:
        minimap_view.route_path.clear()
    if map_info_label != null:
        map_info_label.text = "Route cleared. Choose another destination."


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
    save_button.position = Vector2(-130.0, 258.0)
    save_button.pressed.connect(_save_local_game)
    root.add_child(save_button)
    var load_button := Button.new()
    load_button.text = "LOAD GAME"
    load_button.custom_minimum_size = Vector2(112.0, 48.0)
    load_button.set_anchors_preset(Control.PRESET_TOP_RIGHT)
    load_button.position = Vector2(-130.0, 312.0)
    load_button.pressed.connect(_load_local_game)
    root.add_child(load_button)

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


func _add_emergency_dispatch_controls(parent: VBoxContainer) -> void:
    var title := Label.new()
    title.text = "EMERGENCY SERVICES  •  CALL FOR RESPONSE"
    title.add_theme_font_size_override("font_size", 12)
    parent.add_child(title)
    var row := HBoxContainer.new()
    row.add_theme_constant_override("separation", 5)
    parent.add_child(row)
    for entry in [{"label":"POLICE", "service":"police"}, {"label":"FIRE", "service":"fire"}, {"label":"AMBULANCE", "service":"medical"}]:
        var button := Button.new()
        button.text = str(entry["label"])
        button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        button.custom_minimum_size = Vector2(0.0, 34.0)
        button.pressed.connect(_request_emergency.bind(str(entry["service"])))
        row.add_child(button)

func _request_emergency(service: String) -> void:
    var players := get_tree().get_nodes_in_group("player")
    var services := get_tree().get_first_node_in_group("emergency_services")
    if players.is_empty() or services == null:
        _on_dialogue_requested("Emergency Dispatch", "Emergency dispatch is temporarily unavailable.")
        return
    var player := players[0] as Node3D
    var labels := {"police":"Police", "fire":"Fire and Rescue", "medical":"Ambulance / EMS"}
    var result: Dictionary = services.call("create_incident", service, player.global_position, "Player-requested assistance")
    if not bool(result.get("ok", false)):
        _on_dialogue_requested("Emergency Dispatch", str(result.get("error", "The request could not be sent.")))
        return
    _on_dialogue_requested("Emergency Dispatch", "%s response %s has been dispatched. Road route: %.0f metres. Incident: %s." % [str(labels.get(service, service)), str(result.get("unit_id", "")), float(result.get("route_distance_m", 0.0)), str(result.get("incident_id", ""))])

func _save_local_game() -> void:
    var players := get_tree().get_nodes_in_group("player")
    if players.is_empty():
        _on_dialogue_requested("CITY OF LAWS", "Save failed: the player is unavailable.")
        return
    var save_manager: Node = get_node_or_null("/root/SaveManager")
    if save_manager == null:
        _on_dialogue_requested("CITY OF LAWS", "Save failed: local storage service is unavailable.")
        return
    var saved := bool(save_manager.call("save_game", players[0]))
    _on_dialogue_requested("CITY OF LAWS", "Your progress has been saved on this device." if saved else "Save failed. Check available device storage and try again.")

func _load_local_game() -> void:
    var players := get_tree().get_nodes_in_group("player")
    if players.is_empty():
        _on_dialogue_requested("CITY OF LAWS", "Load failed: the player is unavailable.")
        return
    var save_manager: Node = get_node_or_null("/root/SaveManager")
    if save_manager == null:
        _on_dialogue_requested("CITY OF LAWS", "Load failed: local save service is unavailable.")
        return
    var data: Dictionary = save_manager.call("load_game")
    if data.is_empty():
        _on_dialogue_requested("CITY OF LAWS", "No compatible local save was found on this device.")
        return
    save_manager.call("apply_saved_mission", data)
    if not bool(save_manager.call("apply_saved_player_state", data, players[0])):
        _on_dialogue_requested("CITY OF LAWS", "Load failed: the saved player position is invalid.")
        return
    _on_dialogue_requested("CITY OF LAWS", "Your saved progress, city time, mission interactions and important civilian states have been restored.")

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


func _build_phone_panel(root: Control) -> void:
    phone_panel = PanelContainer.new()
    phone_panel.set_anchors_preset(Control.PRESET_CENTER)
    phone_panel.position = Vector2(-190.0,-225.0)
    phone_panel.custom_minimum_size = Vector2(380.0,450.0)
    phone_panel.visible = false
    phone_panel.mouse_filter = Control.MOUSE_FILTER_STOP
    root.add_child(phone_panel)
    var layout := VBoxContainer.new()
    layout.add_theme_constant_override("separation",8)
    phone_panel.add_child(layout)
    var heading := Label.new()
    heading.text = "MWANGAZA MOBILE  •  OFFLINE"
    heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    heading.add_theme_font_size_override("font_size",18)
    layout.add_child(heading)
    var info := Label.new()
    info.text = "Contacts, emergency calls, taxi dispatch, bills, missions and camera."
    info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    layout.add_child(info)
    _phone_action_button(layout,"CALL POLICE","_phone_report_police")
    _phone_action_button(layout,"CALL FIRE & RESCUE","_phone_report_fire")
    _phone_action_button(layout,"CALL AMBULANCE","_phone_report_medical")
    _phone_action_button(layout,"REQUEST TAXI TO MY LOCATION","_phone_request_taxi")
    _phone_action_button(layout,"PAY WATER BILL  •  KSh 180","_phone_pay_water")
    _phone_action_button(layout,"CHECK MISSION MESSAGES","_phone_mission_messages")
    _phone_action_button(layout,"TAKE GAMEPLAY PHOTO","_phone_take_photo")
    var close := Button.new()
    close.text = "CLOSE PHONE"
    close.pressed.connect(func(): phone_panel.visible = false)
    layout.add_child(close)

func _phone_action_button(parent: VBoxContainer, caption: String, method_name: String) -> void:
    var button := Button.new()
    button.text = caption
    button.custom_minimum_size = Vector2(0,38)
    button.pressed.connect(Callable(self,method_name))
    parent.add_child(button)

func _toggle_phone_panel() -> void:
    if phone_panel != null:
        phone_panel.visible = not phone_panel.visible

func _phone_report_police() -> void:
    _phone_report_incident("police","Police assistance requested from the player smartphone.")

func _phone_report_fire() -> void:
    _phone_report_incident("fire","Fire and rescue assistance requested from the player smartphone.")

func _phone_report_medical() -> void:
    _phone_report_incident("medical","Medical assistance requested from the player smartphone.")

func _phone_report_incident(kind: String, description: String) -> void:
    var phone := get_node_or_null("/root/PhoneSystem")
    var player := get_tree().get_first_node_in_group("player") as Node3D
    if phone == null or player == null:
        _on_dialogue_requested("Mobile","The call could not be placed.")
        return
    var result: Dictionary = phone.call("report_incident",kind,player.global_position,description)
    _on_dialogue_requested("Mobile",str(result.get("message","The call could not be completed.")))

func _phone_request_taxi() -> void:
    var phone := get_node_or_null("/root/PhoneSystem")
    var player := get_tree().get_first_node_in_group("player") as Node3D
    if phone == null or player == null:
        _on_dialogue_requested("Mobile","Taxi dispatch is unavailable.")
        return
    var result: Dictionary = phone.call("request_taxi",player.global_position)
    _on_dialogue_requested("Mobile",str(result.get("message","Taxi request failed.")))

func _phone_pay_water() -> void:
    var phone := get_node_or_null("/root/PhoneSystem")
    if phone == null:
        return
    var result: Dictionary = phone.call("pay_bill","water")
    _on_dialogue_requested("Mobile",str(result.get("message","Payment failed.")))

func _phone_mission_messages() -> void:
    var phone := get_node_or_null("/root/PhoneSystem")
    if phone == null:
        return
    var result: Dictionary = phone.call("refresh_mission_messages")
    _on_dialogue_requested("Mobile",str(result.get("message","No new mission messages.")))

func _phone_take_photo() -> void:
    var phone := get_node_or_null("/root/PhoneSystem")
    if phone == null:
        return
    var result: Dictionary = phone.call("take_gameplay_photo")
    _on_dialogue_requested("Mobile Camera",str(result.get("message","Camera unavailable.")))
