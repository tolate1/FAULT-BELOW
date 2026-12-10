extends RefCounted

const MAT=preload("res://h03_art_range_ceiling/range_ceiling.gdshader")
const NORMAL_TEX=preload("res://h03_art_range_ceiling/W24-Ceiling-Normal.png")
const AO_TEX=preload("res://h03_art_range_ceiling/W24-Ceiling-AO.png")
const EXISTING_PARAMS=[
    "kind", "primary_tex", "alternate_tex", "w18_min", "w18_max", "w18_feather",
    "cast_a", "cast_b", "cast_c", "cast_d", "baked_normal", "baked_occlusion", "bake_window",
    "w19_min", "w19_max", "w19_feather", "baked_normal_east", "baked_occlusion_east", "bake_window_east",
    "w21_min", "w21_max", "w21_feather", "baked_normal_prep", "baked_occlusion_prep", "bake_window_prep",
    "w22_min", "w22_max", "w22_feather", "baked_normal_service", "baked_occlusion_service", "bake_window_service",
]

static func mount(shell:Node3D) -> void:
    var mesh:=shell.get_node_or_null("Ceiling/Ceiling plane") as MeshInstance3D
    if mesh==null or not mesh.material_override is ShaderMaterial:
        return
    var old:=mesh.material_override as ShaderMaterial
    if old.shader==null or old.shader.resource_path!="res://h03_art_service_ceiling/service_ceiling.gdshader" or int(old.get_shader_parameter("kind"))!=2:
        return
    var patch:=ShaderMaterial.new()
    patch.shader=MAT
    for p in EXISTING_PARAMS:
        var value:Variant=old.get_shader_parameter(p)
        if value!=null:
            patch.set_shader_parameter(p,value)
    patch.set_shader_parameter("w24_min",shell.point(Vector2(798,708)))
    patch.set_shader_parameter("w24_max",shell.point(Vector2(987,822)))
    patch.set_shader_parameter("w24_feather",11./33.9)
    patch.set_shader_parameter("baked_normal_range",NORMAL_TEX)
    patch.set_shader_parameter("baked_occlusion_range",AO_TEX)
    mesh.material_override=patch
