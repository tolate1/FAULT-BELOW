extends RefCounted

const FLOOR = preload("res://h03_art_east_floor/east_floor.gdshader")
const ALBEDO_A = preload("res://h03_art_east_floor/concrete_01.jpg")
const ALBEDO_B = preload("res://h03_art_east_floor/concrete_02.jpg")
const ALBEDO_C = preload("res://h03_art_east_floor/concrete_03.jpg")
const ALBEDO_D = preload("res://h03_art_east_floor/concrete_04.jpg")
const NORMAL = preload("res://h03_art_east_floor/Floor_R01_Normal.png")

static func set_enabled(slab: MeshInstance3D, enabled: bool) -> void:
    if not enabled:
        if slab.has_meta("h03_floor_original"):
            slab.material_override = slab.get_meta("h03_floor_original")
        return
    if not slab.has_meta("h03_floor_original"):
        slab.set_meta("h03_floor_original", slab.material_override)
    var original: ShaderMaterial = slab.get_meta("h03_floor_original")
    var candidate := ShaderMaterial.new()
    candidate.shader = FLOOR
    candidate.set_shader_parameter("kind", 1)
    candidate.set_shader_parameter("primary_tex", original.get_shader_parameter("primary_tex"))
    candidate.set_shader_parameter("alternate_tex", original.get_shader_parameter("alternate_tex"))
    candidate.set_shader_parameter("service_floor_r01", true)
    candidate.set_shader_parameter("slab_a", ALBEDO_A)
    candidate.set_shader_parameter("slab_b", ALBEDO_B)
    candidate.set_shader_parameter("slab_c", ALBEDO_C)
    candidate.set_shader_parameter("slab_d", ALBEDO_D)
    candidate.set_shader_parameter("slab_normal", NORMAL)
    slab.material_override = candidate
