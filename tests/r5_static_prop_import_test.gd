extends SceneTree

const AK_PATH := "res://assets/props/ak47_r5/AK47-Prop.tscn"
const GLOCK_PATH := "res://assets/props/glock_r2/FB-Glock-R2.glb"

func _initialize() -> void:
    var ak_ok := check_prop(AK_PATH, true)
    var glock_ok := check_prop(GLOCK_PATH, false)
    quit(0 if ak_ok and glock_ok else 1)

func check_prop(path: String, expect_static_body: bool) -> bool:
    var imported := load(path) as PackedScene
    if imported == null:
        push_error("Static prop not found: " + path)
        return false
    var node := imported.instantiate()
    var meshes := node.find_children("*", "MeshInstance3D", true, false)
    if node is MeshInstance3D:
        meshes.push_front(node)
    var textured := 0
    var normals := 0
    for part in meshes:
        for i in range(part.mesh.get_surface_count()):
            var material := part.mesh.surface_get_material(i) as StandardMaterial3D
            if material != null:
                if material.albedo_texture != null:
                    textured += 1
                if material.normal_texture != null:
                    normals += 1
    var collision := node.get_node_or_null("BroadPropCollision") as CollisionShape3D
    var bounds_ok: bool = not expect_static_body or (node is StaticBody3D and collision != null and collision.shape is BoxShape3D)
    var result: bool = meshes.size() > 0 and textured > 0 and normals > 0 and bounds_ok
    print("PROP CHECK ", path, " meshes=", meshes.size(), " textured=", textured, " normals=", normals, " passed=", result)
    node.free()
    return result
