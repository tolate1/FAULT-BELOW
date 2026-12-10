extends RefCounted

const MAT=preload("res://r28_vent_left_jamb/jamb_overlay.gdshader")
const BASE=preload("res://r28_vent_left_jamb/R28-BaseColor.png")
const NORMAL_TEX=preload("res://r28_vent_left_jamb/R28-Normal.png")
const AO_TEX=preload("res://r28_vent_left_jamb/R28-AO.png")
const ROUGH=preload("res://r28_vent_left_jamb/R28-Roughness.png")

static func mount(mesh:MeshInstance3D) -> void:
    if mesh==null or not mesh.mesh is BoxMesh:
        return
    if mesh.position.distance_to(Vector3(1.211,2.26,-9.88))>.001:
        return
    var slab:=mesh.mesh as BoxMesh
    if slab.size.distance_to(Vector3(.096,2.12,.263))>.001:
        return
    var old:=mesh.material_override as ShaderMaterial
    if old==null or old.shader==null or old.shader.resource_path!="res://materials/enamel.gdshader":
        return
    var material:=ShaderMaterial.new()
    material.shader=MAT
    material.set_shader_parameter("baked_base",BASE)
    material.set_shader_parameter("baked_normal",NORMAL_TEX)
    material.set_shader_parameter("baked_ao",AO_TEX)
    material.set_shader_parameter("baked_roughness",ROUGH)
    for param in ["tint","procedure_wear"]:
        var value:Variant=old.get_shader_parameter(param)
        if value!=null:
            material.set_shader_parameter(param,value)
    mesh.material_override=material
