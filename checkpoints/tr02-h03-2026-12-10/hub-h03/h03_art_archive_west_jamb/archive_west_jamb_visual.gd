extends RefCounted

const MODULE = preload("res://h03_art_archive_west_jamb/wall-w20.glb")
const WALL = preload("res://h03_art_archive_west_jamb/archive-west-jamb.gdshader")
const NORMAL = preload("res://h03_art_archive_west_jamb/Wall_W20_Normal.png")
const OCCLUSION = preload("res://h03_art_archive_west_jamb/Wall_W20_AO.png")
const TEXTURES = [
 preload("res://h03_art_e08_wall/cast_1.jpg"),
 preload("res://h03_art_e08_wall/cast_2.jpg"),
 preload("res://h03_art_e08_wall/cast_3.jpg"),
 preload("res://h03_art_e08_wall/cast_4.jpg"),
]

static func mount(segment: Node3D) -> void:
    var original := segment.get_child(0) as MeshInstance3D
    if original == null or not original.mesh is BoxMesh:
        return
    var shell_size: Vector3 = original.mesh.size
    var module := MODULE.instantiate() as Node3D
    if module == null:
        return
    var meshes := module.find_children("*", "MeshInstance3D", true, false)
    var visual := module as MeshInstance3D
    if visual == null and meshes.size() == 1:
        visual = meshes[0] as MeshInstance3D
    if visual == null or visual.mesh.get_aabb().size.distance_to(Vector3(1.1569498525073747, 4.45, .22)) > .002:
        module.free()
        return
    var material := ShaderMaterial.new()
    material.shader = WALL
    material.set_shader_parameter("span", 1.1569498525073747)
    material.set_shader_parameter("baked_normal", NORMAL)
    material.set_shader_parameter("baked_occlusion", OCCLUSION)
    for i in range(4):
        material.set_shader_parameter("cast_"+"abcd"[i], TEXTURES[i])
    visual.material_override = material
    module.name = "ArchiveWestJambVisualWall"
    segment.add_child(module)
    module.position.y = -shell_size.y*.5
    module.scale.x = shell_size.x/1.1569498525073747
    original.hide()
