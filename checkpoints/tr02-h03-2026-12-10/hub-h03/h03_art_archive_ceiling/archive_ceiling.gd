extends RefCounted

const MAT=preload("res://h03_art_archive_ceiling/archive_ceiling.gdshader")
const NORMAL_TEX=preload("res://h03_art_archive_ceiling/W18-Ceiling-Normal.png")
const AO_TEX=preload("res://h03_art_archive_ceiling/W18-Ceiling-AO.png")
const CAST=[
    preload("res://h03_art_e08_wall/cast_1.jpg"),
    preload("res://h03_art_e08_wall/cast_2.jpg"),
    preload("res://h03_art_e08_wall/cast_3.jpg"),
    preload("res://h03_art_e08_wall/cast_4.jpg"),
]

static func mount(shell:Node3D) -> void:
    var mesh:=shell.get_node_or_null("Ceiling/Ceiling plane") as MeshInstance3D
    if mesh==null or not mesh.material_override is ShaderMaterial:
        return
    var old:=mesh.material_override as ShaderMaterial
    if old.shader.resource_path!="res://h03_shell.gdshader" or int(old.get_shader_parameter("kind"))!=2:
        return
    var patch:=ShaderMaterial.new()
    patch.shader=MAT
    patch.set_shader_parameter("kind",2)
    for k in ["primary_tex","alternate_tex"]:
        patch.set_shader_parameter(k,old.get_shader_parameter(k))
    patch.set_shader_parameter("w18_min",shell.point(Vector2(813,396)))
    patch.set_shader_parameter("w18_max",shell.point(Vector2(947,496)))
    patch.set_shader_parameter("w18_feather",11./33.9)
    patch.set_shader_parameter("baked_normal",NORMAL_TEX)
    patch.set_shader_parameter("baked_occlusion",AO_TEX)
    for i in range(4):
        patch.set_shader_parameter("cast_"+"abcd"[i],CAST[i])
    mesh.material_override=patch
