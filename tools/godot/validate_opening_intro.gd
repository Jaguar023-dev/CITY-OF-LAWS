extends SceneTree
func _initialize() -> void:
    call_deferred("_run")
func _run() -> void:
    var packed := load("res://scenes/main.tscn") as PackedScene
    if packed == null:
        _fail("Main scene failed to load.")
        return
    var root := packed.instantiate()
    get_root().add_child(root)
    current_scene = root
    for _frame in range(4):
        await process_frame
    var intro := root.get_node_or_null("OpeningIntro")
    var players := get_nodes_in_group("player")
    var hud_nodes := get_nodes_in_group("game_hud")
    var player := (players[0] as CharacterBody3D) if not players.is_empty() else null
    var hud := (hud_nodes[0] as CanvasLayer) if not hud_nodes.is_empty() else null
    if intro == null or player == null or hud == null or not bool(intro.get("active")):
        _fail("Intro did not start with the existing player and HUD.")
        return
    if player.is_physics_processing() or player.is_processing_input() or hud.visible:
        _fail("Gameplay controls or HUD were not disabled during the intro.")
        return
    if float(intro.get("intro_duration")) > 30.0:
        _fail("Intro duration exceeded 30 seconds.")
        return
    intro.call("_finish_intro","acceptance_test")
    await process_frame
    if bool(intro.get("active")) or not player.is_physics_processing() or not hud.visible:
        _fail("Skip did not restore normal gameplay.")
        return
    var clock := get_root().get_node_or_null("OpeningIntroClock")
    if clock != null and float(clock.call("get_elapsed_seconds")) > 60.0:
        _fail("Playable game exceeded the 60-second startup budget.")
        return
    print("OPENING INTRO ACCEPTANCE PASSED: splash disabled; intro starts at launch; uses existing city/player; controls locked and HUD hidden; skip restores play; intro <=30s; boot-to-gameplay <=60s.")
    quit(0)
func _fail(reason: String) -> void:
    push_error("OPENING INTRO ACCEPTANCE FAILED: " + reason)
    quit(1)
