extends RefCounted

const MAT=preload("res://h03_art_archive_ceiling_east/archive_ceiling_east.gdshader")
const NORMAL_TEX=preload("res://h03_art_archive_ceiling_east/W19-Ceiling-Normal.png")
const AO_TEX=preload("res://h03_art_archive_ceiling_east/W19-Ceiling-AO.png")
const W18_PARAMS=[
    "kind", "primary_tex", "alternate_tex", "w18_min", "w18_max", "w18_feather",
    "cast_a", "cast_b", "cast_c", "cast_d", "baked_normal", "baked_occlusion", "bake_window",
]

static func mount(shell:Node3D) -> void:
    var mesh:=shell.get_node_or_null("Ceiling/Ceiling plane") as MeshInstance3D
    if mesh==null or not mesh.material_override is ShaderMaterial:
        return
    var old:=mesh.material_override as ShaderMaterial
    if old.shader==null or old.shader.resource_path!="res://h03_art_archive_ceiling/archive_ceiling.gdshader" or int(old.get_shader_parameter("kind"))!=2:
        return
    var patch:=ShaderMaterial.new()
    patch.shader=MAT
    for p in W18_PARAMS:
        var value:Variant=old.get_shader_parameter(p)
        if value!=null:
            patch.set_shader_parameter(p,value)
    patch.set_shader_parameter("w19_min",shell.point(Vector2(936,396)))
    patch.set_shader_parameter("w19_max",shell.point(Vector2(1062,496)))
    patch.set_shader_parameter("w19_feather",11./33.9)
    patch.set_shader_parameter("baked_normal_east",NORMAL_TEX)
    patch.set_shader_parameter("baked_occlusion_east",AO_TEX)
    mesh.material_override=patch
