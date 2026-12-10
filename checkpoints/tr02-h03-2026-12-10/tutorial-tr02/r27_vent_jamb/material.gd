extends RefCounted

const MAT=preload("res://r27_vent_jamb/jamb_overlay.gdshader")
const BASE=preload("res://r27_vent_jamb/R27-V2-BaseColor.png")
const NORMAL_TEX=preload("res://r27_vent_jamb/R27-V2-Normal.png")
const AO_TEX=preload("res://r27_vent_jamb/R27-V2-AO.png")
const ROUGH=preload("res://r27_vent_jamb/R27-V2-Roughness.png")

static func mount(mesh:MeshInstance3D) -> void:
    if mesh==null or not mesh.mesh is BoxMesh:
        return
    if mesh.position.distance_to(Vector3(-.311,2.26,-9.88))>.001:
        return
    var slab:=mesh.mesh as BoxMesh
    if slab.size.distance_to(Vector3(.096,2.12,.263))>.001:
        return
    var old := mesh.material_override as ShaderMaterial
    if old==null or old.shader.resource_path!="res://materials/enamel.gdshader":
        return
    var material:=ShaderMaterial.new()
    material.shader=MAT
    material.set_shader_parameter("baked_base",BASE)
    material.set_shader_parameter("baked_normal",NORMAL_TEX)
    material.set_shader_parameter("baked_ao",AO_TEX)
    material.set_shader_parameter("baked_roughness",ROUGH)
    material.set_shader_parameter("tint",old.get_shader_parameter("tint"))
    material.set_shader_parameter("procedure_wear",old.get_shader_parameter("procedure_wear"))
    mesh.material_override=material
