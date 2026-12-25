extends Control
## Small virtual cockpit buttons. Press-and-hold controls feed Godot Input actions.

var buttons: Array[Button] = []
var action_map := {
    "THR +": "flight_throttle_up",
    "THR -": "flight_throttle_down",
    "PITCH +": "flight_pitch_up",
    "PITCH -": "flight_pitch_down",
    "ROLL L": "flight_roll_left",
    "ROLL R": "flight_roll_right",
    "YAW L": "flight_yaw_left",
    "YAW R": "flight_yaw_right",
    "BRAKE": "flight_brake"
}

func _ready() -> void:
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    var panel := HBoxContainer.new()
    panel.name = "FlightControlPanel"
    panel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
    panel.offset_top = -94.0
    panel.offset_bottom = -12.0
    panel.add_theme_constant_override("separation", 6)
    add_child(panel)
    for caption in action_map:
        var button := Button.new()
        button.text = caption
        button.custom_minimum_size = Vector2(78.0, 64.0)
        button.add_theme_font_size_override("font_size", 14)
        button.button_down.connect(_press_action.bind(str(action_map[caption])))
        button.button_up.connect(_release_action.bind(str(action_map[caption])))
        panel.add_child(button)
        buttons.append(button)
    var toggles := HBoxContainer.new()
    toggles.set_anchors_preset(Control.PRESET_TOP_RIGHT)
    toggles.position = Vector2(-310.0, 18.0)
    add_child(toggles)
    _toggle_button(toggles, "ENGINE", "flight_engine")
    _toggle_button(toggles, "GEAR", "flight_gear")
    _toggle_button(toggles, "FLAPS", "flight_flaps")
    _toggle_button(toggles, "VIEW", "flight_camera")
    _toggle_button(toggles, "EXIT", "flight_exit")

func _press_action(action: String) -> void:
    Input.action_press(action)

func _release_action(action: String) -> void:
    Input.action_release(action)

func _toggle_button(parent: Control, caption: String, action: String) -> void:
    var button := Button.new()
    button.text = caption
    button.custom_minimum_size = Vector2(76.0, 52.0)
    button.pressed.connect(func() -> void: Input.action_press(action); Input.action_release(action))
    parent.add_child(button)

func _exit_tree() -> void:
    for action in action_map.values():
        Input.action_release(str(action))
