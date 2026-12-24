extends Control
## Touch driving controls: left/right steering, accelerator, brake, reverse and handbrake.

var held: Dictionary = {}
var controls := {
    "vehicle_steer_left": Rect2(28, -180, 76, 76),
    "vehicle_steer_right": Rect2(116, -180, 76, 76),
    "vehicle_accelerate": Rect2(-110, -190, 82, 82),
    "vehicle_brake": Rect2(-205, -190, 82, 82),
    "vehicle_reverse": Rect2(-205, -95, 82, 72),
    "vehicle_handbrake": Rect2(-110, -95, 82, 72),
    "vehicle_horn": Rect2(-300, -95, 72, 72),
    "vehicle_exit": Rect2(-300, -190, 72, 72),
    "vehicle_lights": Rect2(-205, -280, 82, 64),
    "vehicle_indicator_left": Rect2(28, -280, 76, 64),
    "vehicle_indicator_right": Rect2(116, -280, 76, 64)
}

func _ready() -> void:
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    mouse_filter = Control.MOUSE_FILTER_STOP
    z_index = 90
    queue_redraw()

func _gui_input(event: InputEvent) -> void:
    if event is InputEventScreenTouch:
        var touch := event as InputEventScreenTouch
        if touch.pressed:
            var action := _action_at(touch.position)
            if action != "":
                held[touch.index] = action
                Input.action_press(action)
                accept_event()
        elif held.has(touch.index):
            Input.action_release(str(held[touch.index]))
            held.erase(touch.index)
            accept_event()

func _action_at(point: Vector2) -> String:
    var w := size.x
    var h := size.y
    var positions := {
        "vehicle_steer_left": Vector2(70, h - 140),
        "vehicle_steer_right": Vector2(158, h - 140),
        "vehicle_accelerate": Vector2(w - 72, h - 140),
        "vehicle_brake": Vector2(w - 168, h - 140),
        "vehicle_reverse": Vector2(w - 168, h - 52),
        "vehicle_handbrake": Vector2(w - 72, h - 52),
        "vehicle_horn": Vector2(w - 264, h - 52),
        "vehicle_exit": Vector2(w - 264, h - 140),
        "vehicle_lights": Vector2(w - 72, h - 238),
        "vehicle_indicator_left": Vector2(70, h - 238),
        "vehicle_indicator_right": Vector2(158, h - 238)
    }
    for key in positions:
        if point.distance_to(positions[key]) <= 48.0:
            return str(key)
    return ""

func _draw() -> void:
    var w := size.x
    var h := size.y
    _button(Vector2(70, h - 140), "LEFT")
    _button(Vector2(158, h - 140), "RIGHT")
    _button(Vector2(w - 72, h - 140), "GAS")
    _button(Vector2(w - 168, h - 140), "BRAKE")
    _button(Vector2(w - 168, h - 52), "REV")
    _button(Vector2(w - 72, h - 52), "HANDBRAKE")
    _button(Vector2(w - 264, h - 52), "HORN")
    _button(Vector2(w - 264, h - 140), "EXIT")
    _button(Vector2(w - 72, h - 238), "LIGHTS")
    _button(Vector2(70, h - 238), "LEFT IND")
    _button(Vector2(158, h - 238), "RIGHT IND")

func _button(center: Vector2, caption: String) -> void:
    draw_circle(center, 40.0, Color(0.04, 0.08, 0.09, 0.42))
    draw_arc(center, 40.0, 0.0, TAU, 32, Color(0.88, 0.94, 0.9, 0.76), 2.0, true)
    var font := ThemeDB.fallback_font
    if font != null:
        draw_string(font, center + Vector2(-font.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x * 0.5, 4), caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color.WHITE)

func _exit_tree() -> void:
    for action in held.values():
        Input.action_release(str(action))
