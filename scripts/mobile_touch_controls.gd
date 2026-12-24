extends Control
## Lightweight Android touch overlay. The left thumb steers; the right thumb looks
## through the existing camera-drag handler and taps the three action controls.

var joystick_finger: int = -1
var joystick_origin: Vector2 = Vector2.ZERO
var joystick_vector: Vector2 = Vector2.ZERO
var action_fingers: Dictionary = {}
var action_centres: Dictionary = {}

func _ready() -> void:
    name = "MobileTouchControls"
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    mouse_filter = Control.MOUSE_FILTER_STOP
    z_index = 80
    _release_movement()
    queue_redraw()

func _process(_delta: float) -> void:
    queue_redraw()

func _gui_input(event: InputEvent) -> void:
    if event is InputEventScreenTouch:
        var touch := event as InputEventScreenTouch
        if touch.pressed:
            if touch.position.x <= size.x * 0.42 and joystick_finger == -1:
                joystick_finger = touch.index
                joystick_origin = touch.position
                _update_joystick(touch.position)
                accept_event()
                return
            var action := _action_at(touch.position)
            if action != "":
                action_fingers[touch.index] = action
                Input.action_press(action)
                accept_event()
                return
        else:
            if touch.index == joystick_finger:
                joystick_finger = -1
                joystick_vector = Vector2.ZERO
                _release_movement()
                accept_event()
                return
            if action_fingers.has(touch.index):
                Input.action_release(str(action_fingers[touch.index]))
                action_fingers.erase(touch.index)
                accept_event()
                return
    elif event is InputEventScreenDrag:
        var drag := event as InputEventScreenDrag
        if drag.index == joystick_finger:
            _update_joystick(drag.position)
            accept_event()

func _update_joystick(position_value: Vector2) -> void:
    var offset := position_value - joystick_origin
    var radius := 76.0
    joystick_vector = offset.limit_length(radius) / radius
    _set_action_strength("move_left", maxf(-joystick_vector.x, 0.0))
    _set_action_strength("move_right", maxf(joystick_vector.x, 0.0))
    _set_action_strength("move_forward", maxf(-joystick_vector.y, 0.0))
    _set_action_strength("move_back", maxf(joystick_vector.y, 0.0))

func _set_action_strength(action: String, strength: float) -> void:
    if strength > 0.08:
        Input.action_press(action, strength)
    else:
        Input.action_release(action)

func _release_movement() -> void:
    for action in ["move_left", "move_right", "move_forward", "move_back"]:
        Input.action_release(action)

func _action_at(position_value: Vector2) -> String:
    var width := size.x
    var height := size.y
    var buttons := {
        "jump": Vector2(width - 104.0, height - 112.0),
        "interact": Vector2(width - 224.0, height - 112.0),
        "sprint": Vector2(width - 104.0, height - 236.0)
    }
    for action in buttons:
        if position_value.distance_to(buttons[action]) <= 54.0:
            return str(action)
    return ""

func _draw() -> void:
    var width := size.x
    var height := size.y
    var base := joystick_origin if joystick_finger >= 0 else Vector2(112.0, height - 126.0)
    draw_circle(base, 76.0, Color(0.04, 0.07, 0.08, 0.24))
    draw_arc(base, 76.0, 0.0, TAU, 48, Color(0.85, 0.91, 0.88, 0.58), 3.0, true)
    draw_circle(base + joystick_vector * 76.0, 34.0, Color(0.78, 0.86, 0.82, 0.42))
    _draw_action_button(Vector2(width - 104.0, height - 112.0), "JUMP", Color(0.20, 0.55, 0.82, 0.48))
    _draw_action_button(Vector2(width - 224.0, height - 112.0), "USE", Color(0.18, 0.66, 0.49, 0.48))
    _draw_action_button(Vector2(width - 104.0, height - 236.0), "RUN", Color(0.78, 0.52, 0.18, 0.48))

func _draw_action_button(center: Vector2, caption: String, tint: Color) -> void:
    draw_circle(center, 52.0, tint)
    draw_arc(center, 52.0, 0.0, TAU, 40, Color(0.95, 0.97, 0.93, 0.78), 3.0, true)
    var font := ThemeDB.fallback_font
    if font != null:
        draw_string(font, center + Vector2(-font.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x * 0.5, 5.0), caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color.WHITE)
