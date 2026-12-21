extends SceneTree

func _initialize() -> void:
    var path := "res://assets/characters/jaguar-mpfb.glb"
    if not ResourceLoader.exists(path):
        push_error("MPFB Jaguar GLB is missing from the Godot import database.")
        quit(1)
        return
    var packed := load(path) as PackedScene
    if packed == null:
        push_error("Godot could not import MPFB Jaguar as a PackedScene.")
        quit(1)
        return
    var instance := packed.instantiate()
    if instance == null:
        push_error("Godot could not instantiate MPFB Jaguar.")
        quit(1)
        return
    var skeletons := []
    var meshes := []
    _collect(instance, skeletons, meshes)
    if skeletons.is_empty() or meshes.is_empty():
        push_error("MPFB Jaguar must contain both a Skeleton3D and visible mesh geometry.")
        instance.free()
        quit(1)
        return
    print("MPFB_JAGUAR_GODOT_IMPORT_OK skeletons=", skeletons.size(), " meshes=", meshes.size())
    instance.free()
    quit(0)

func _collect(node: Node, skeletons: Array, meshes: Array) -> void:
    if node is Skeleton3D:
        skeletons.append(node)
    elif node is MeshInstance3D and node.mesh != null:
        meshes.append(node)
    for child in node.get_children():
        _collect(child, skeletons, meshes)
