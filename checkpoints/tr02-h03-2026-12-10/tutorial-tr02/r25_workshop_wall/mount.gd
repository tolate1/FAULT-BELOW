extends RefCounted

const MAT=preload("res://r25_workshop_wall/return_wall.gdshader")
const NORMAL_TEX=preload("res://r25_workshop_wall/R25-Concrete-Normal.png")
const AO_TEX=preload("res://r25_workshop_wall/R25-Concrete-AO.png")
const LEGACY=[
    "base_a","base_b","base_c","norm_a","norm_b","norm_c","rough_a","rough_b","rough_c",
    "local_wear","use_slab_edge","pit_paint","route_paint","pit_soft_floor","edge_atlas","edge_normal",
    "floor_surface","workshop_floor","workshop_use","post_detail","painted","base_scale","tint",
]

static func patch(original:Material) -> Material:
    if not original is ShaderMaterial:
        return original
    var old:=original as ShaderMaterial
    if old.shader==null or old.shader.resource_path!="res://materials/concrete.gdshader":
        return original
    var mat:=ShaderMaterial.new()
    mat.shader=MAT
    for p in LEGACY:
        var value:Variant=old.get_shader_parameter(p)
        if value!=null:
            mat.set_shader_parameter(p,value)
    mat.set_shader_parameter("r25_normal",NORMAL_TEX)
    mat.set_shader_parameter("r25_ao",AO_TEX)
    return mat

static func mount(mesh:MeshInstance3D) -> void:
    if mesh==null or not mesh.mesh is BoxMesh:
        return
    if mesh.position.distance_to(Vector3(-.9475,2.675,-9.88))>.001:
        return
    var slab:=mesh.mesh as BoxMesh
    if slab.size.distance_to(Vector3(1.245,2.95,.21))>.001:
        return
    mesh.material_override=patch(mesh.material_override)
