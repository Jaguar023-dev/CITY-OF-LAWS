extends RefCounted
class_name MeshBoundsUtils
## Computes a mesh hierarchy's AABB in its root's local space.
## Safe both before and after the root enters the scene tree.

static func get_local_bounds(root: Node3D) -> AABB:
    if root == null:
        return AABB()
    var bounds := AABB()
    var found := false
    var mesh_nodes: Array[MeshInstance3D] = []
    if root is MeshInstance3D:
        mesh_nodes.append(root as MeshInstance3D)
    for child in root.find_children("*", "MeshInstance3D", true, false):
        if child is MeshInstance3D:
            mesh_nodes.append(child as MeshInstance3D)
    for mesh_instance in mesh_nodes:
        var mesh_resource: Mesh = mesh_instance.mesh
        if mesh_resource == null or not mesh_resource.get_rid().is_valid():
            _discard_invalid_mesh_instance(mesh_instance)
            continue
        if mesh_resource.get_surface_count() <= 0:
            _discard_invalid_mesh_instance(mesh_instance)
            continue
        var mesh_bounds := mesh_resource.get_aabb()
        var transform_to_root := Transform3D()
        if mesh_instance != root:
            transform_to_root = mesh_instance.transform
            var ancestor: Node = mesh_instance.get_parent()
            while ancestor != null and ancestor != root:
                if ancestor is Node3D:
                    transform_to_root = (ancestor as Node3D).transform * transform_to_root
                ancestor = ancestor.get_parent()
        for corner_index in range(8):
            var point: Vector3 = transform_to_root * mesh_bounds.get_endpoint(corner_index)
            if not found:
                bounds = AABB(point, Vector3.ZERO)
                found = true
            else:
                bounds = bounds.expand(point)
    return bounds if found else AABB()

static func _discard_invalid_mesh_instance(mesh_instance: MeshInstance3D) -> void:
    # Hide immediately so an invalid imported node cannot reach the renderer.
    mesh_instance.visible = false
    if mesh_instance.is_inside_tree():
        mesh_instance.queue_free()
    else:
        mesh_instance.free()
