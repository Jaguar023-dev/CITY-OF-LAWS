extends RefCounted
class_name MeshBoundsUtils
## Sanitizes imported mesh hierarchies and computes their AABB in root-local space.
## Safe before and after the root enters the scene tree.

static func _get_mesh_nodes(root: Node3D) -> Array[MeshInstance3D]:
    var mesh_nodes: Array[MeshInstance3D] = []
    if root == null:
        return mesh_nodes
    if root is MeshInstance3D:
        mesh_nodes.append(root as MeshInstance3D)
    for child in root.find_children("*", "MeshInstance3D", true, false):
        if child is MeshInstance3D:
            mesh_nodes.append(child as MeshInstance3D)
    return mesh_nodes

static func sanitize_meshes(root: Node3D) -> int:
    if root == null:
        return 0
    var valid_count := 0
    for mesh_instance in _get_mesh_nodes(root):
        if not is_instance_valid(mesh_instance) or mesh_instance.is_queued_for_deletion():
            continue
        var mesh_resource: Mesh = mesh_instance.mesh
        if mesh_resource == null:
            _discard_invalid_mesh_instance(mesh_instance, root)
            continue
        var mesh_rid: RID = mesh_resource.get_rid()
        if not mesh_rid.is_valid():
            _discard_invalid_mesh_instance(mesh_instance, root)
            continue
        if mesh_resource.get_surface_count() <= 0:
            _discard_invalid_mesh_instance(mesh_instance, root)
            continue
        valid_count += 1
    return valid_count

static func get_local_bounds(root: Node3D) -> AABB:
    if root == null:
        return AABB()
    sanitize_meshes(root)
    var bounds := AABB()
    var found := false
    for mesh_instance in _get_mesh_nodes(root):
        if not is_instance_valid(mesh_instance) or mesh_instance.is_queued_for_deletion():
            continue
        var mesh_resource: Mesh = mesh_instance.mesh
        if mesh_resource == null or not mesh_resource.get_rid().is_valid():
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

static func _discard_invalid_mesh_instance(mesh_instance: MeshInstance3D, root: Node3D) -> void:
    # Hide immediately so invalid imported nodes cannot reach the renderer.
    mesh_instance.visible = false
    if mesh_instance == root:
        return
    if mesh_instance.is_inside_tree():
        mesh_instance.queue_free()
    else:
        mesh_instance.free()
