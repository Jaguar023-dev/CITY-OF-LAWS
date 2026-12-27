extends Node
const MAX_INTRO_SECONDS: float = 30.0
const BOOT_BUDGET_SECONDS: float = 55.0
const CARDS: Array[Dictionary] = [
    {"title":"REPUBLIC OF KENIYAA","body":"A nation in motion."},
    {"title":"MWANGAZA CITY","body":"Twenty-one districts. One living city."},
    {"title":"A CITY THAT NEVER STANDS STILL","body":"Follow the roads. Meet its people. Make your own decisions."},
    {"title":"JAGUAR  •  NEWCOMER","body":"FIRST MISSION: A PLACE TO SLEEP"}
]
var player: CharacterBody3D
var hud: CanvasLayer
var pivot: Node3D
var touch_layer: CanvasLayer
var overlay: CanvasLayer
var title_label: Label
var body_label: Label
var progress_bar: ProgressBar
var elapsed := 0.0
var intro_duration := MAX_INTRO_SECONDS
var active := false
var base_yaw := 0.0
var base_pitch := 0.0
var finish_reason := ""

func _ready() -> void:
    call_deferred("_start_intro")

func _start_intro() -> void:
    if active:
        return
    player = get_tree().get_first_node_in_group("player") as CharacterBody3D
    hud = get_tree().get_first_node_in_group("game_hud") as CanvasLayer
    if player == null:
        push_error("Opening intro could not find the existing player.")
        return
    pivot = player.get_node_or_null("CameraPivot") as Node3D
    touch_layer = player.get_node_or_null("MobileTouchLayer") as CanvasLayer
    base_yaw = player.rotation.y
    base_pitch = pivot.rotation.x if pivot != null else 0.0
    var clock := get_node_or_null("/root/OpeningIntroClock")
    var boot_elapsed := float(clock.call("get_elapsed_seconds")) if clock != null else 0.0
    intro_duration = clampf(BOOT_BUDGET_SECONDS - boot_elapsed, 0.15, MAX_INTRO_SECONDS)
    player.set_physics_process(false)
    player.set_process_input(false)
    player.set_process_unhandled_input(false)
    if hud != null:
        hud.visible = false
    if touch_layer != null:
        touch_layer.visible = false
    if not DisplayServer.is_touchscreen_available():
        Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
    _build_overlay()
    active = true
    elapsed = 0.0
    set_process(true)
    set_process_input(true)

func _build_overlay() -> void:
    overlay = CanvasLayer.new()
    overlay.name = "OpeningIntroductionOverlay"
    overlay.layer = 100
    get_tree().root.add_child(overlay)
    var root := Control.new()
    root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    root.mouse_filter = Control.MOUSE_FILTER_STOP
    overlay.add_child(root)
    var shade := ColorRect.new()
    shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    shade.color = Color(0.015, 0.025, 0.035, 0.66)
    shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
    root.add_child(shade)
    var rule := ColorRect.new()
    rule.set_anchors_preset(Control.PRESET_TOP_WIDE)
    rule.offset_left = 36.0
    rule.offset_top = 42.0
    rule.offset_right = -36.0
    rule.offset_bottom = 45.0
    rule.color = Color(0.83, 0.66, 0.32, 0.95)
    root.add_child(rule)
    var content := VBoxContainer.new()
    content.set_anchors_preset(Control.PRESET_CENTER)
    content.anchor_left = 0.08
    content.anchor_right = 0.92
    content.anchor_top = 0.34
    content.anchor_bottom = 0.68
    content.alignment = BoxContainer.ALIGNMENT_CENTER
    content.add_theme_constant_override("separation", 18)
    root.add_child(content)
    title_label = Label.new()
    title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    title_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    title_label.add_theme_font_size_override("font_size", 38)
    title_label.add_theme_color_override("font_color", Color(0.96, 0.91, 0.78))
    title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    content.add_child(title_label)
    body_label = Label.new()
    body_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    body_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    body_label.add_theme_font_size_override("font_size", 19)
    body_label.add_theme_color_override("font_color", Color(0.91, 0.93, 0.92))
    body_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    content.add_child(body_label)
    progress_bar = ProgressBar.new()
    progress_bar.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
    progress_bar.offset_left = 36.0
    progress_bar.offset_right = -36.0
    progress_bar.offset_top = -24.0
    progress_bar.offset_bottom = -18.0
    progress_bar.max_value = 100.0
    progress_bar.show_percentage = false
    root.add_child(progress_bar)
    var skip := Button.new()
    skip.text = "SKIP INTRO  ›"
    skip.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
    skip.offset_left = -190.0
    skip.offset_top = -82.0
    skip.offset_right = -36.0
    skip.offset_bottom = -38.0
    skip.custom_minimum_size = Vector2(154, 42)
    skip.pressed.connect(func(): _finish_intro("skip_button"))
    root.add_child(skip)
    _show_card(0)

func _show_card(index: int) -> void:
    var card: Dictionary = CARDS[clampi(index, 0, CARDS.size() - 1)]
    title_label.text = str(card.title)
    body_label.text = str(card.body)

func _process(delta: float) -> void:
    if not active:
        return
    elapsed = minf(elapsed + delta, intro_duration)
    var progress := clampf(elapsed / maxf(intro_duration, 0.001), 0.0, 1.0)
    _show_card(mini(int(progress * CARDS.size()), CARDS.size() - 1))
    progress_bar.value = progress * 100.0
    if is_instance_valid(player):
        player.rotation.y = base_yaw + sin(progress * TAU) * 0.34
    if is_instance_valid(pivot):
        pivot.rotation.x = base_pitch - sin(progress * PI) * 0.055
    if elapsed >= intro_duration:
        _finish_intro("timeout")

func _input(event: InputEvent) -> void:
    if not active:
        return
    if event is InputEventKey and event.pressed and not event.echo:
        _finish_intro("keyboard")
        get_viewport().set_input_as_handled()
    elif event is InputEventMouseButton and event.pressed:
        _finish_intro("mouse")
        get_viewport().set_input_as_handled()
    elif event is InputEventScreenTouch and event.pressed:
        _finish_intro("touch")
        get_viewport().set_input_as_handled()

func _finish_intro(reason: String = "external") -> void:
    if not active:
        return
    active = false
    finish_reason = reason
    if is_instance_valid(player):
        player.rotation.y = base_yaw
        player.set_physics_process(true)
        player.set_process_input(true)
        player.set_process_unhandled_input(true)
    if is_instance_valid(pivot):
        pivot.rotation.x = base_pitch
    if is_instance_valid(hud):
        hud.visible = true
    if is_instance_valid(touch_layer):
        touch_layer.visible = true
    if not DisplayServer.is_touchscreen_available():
        Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
    if is_instance_valid(overlay):
        overlay.queue_free()
    set_process(false)
    set_process_input(false)
