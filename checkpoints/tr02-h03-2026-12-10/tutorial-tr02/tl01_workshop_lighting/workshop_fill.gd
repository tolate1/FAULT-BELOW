extends Node
## TR02 TL01: one camera-local ambient scalar, no lights or render nodes touched.

const LOW_ENERGY := .10
const X_NEAR := -2.18
const X_FULL := -1.96
const X_LAST := 1.96
const X_FAR := 2.18
const Z_FAR := -14.27
const Z_FAR_FULL := -13.71
const Z_NEAR_FULL := -10.83
const Z_NEAR := -10.14
const Y_MIN := 1.90
const Y_FULL_MIN := 2.10
const Y_FULL_MAX := 2.94
const Y_MAX := 3.10

var scene_root:Node3D
var outer_env:Environment
var inner_env:Environment
var eye:Camera3D
var before:Environment
var active := true
var last_weight := -1.

static func mount(host:Node3D, camera:Camera3D) -> Node:
    if camera==null or camera.environment!=null:
        return null
    var source:=host.get_world_3d().environment
    if source==null or source.ambient_light_source!=Environment.AMBIENT_SOURCE_COLOR:
        return null
    if not is_equal_approx(source.ambient_light_energy,.285):
        return null
    var profile:=new()
    profile.name="TL01WorkshopFill"
    profile.scene_root=host
    profile.eye=camera
    profile.before=camera.environment
    profile.outer_env=source
    profile.inner_env=source.duplicate() as Environment
    host.add_child(profile)
    # Hold the same camera Environment RID throughout play; only the scalar changes.
    camera.environment=profile.inner_env
    profile.apply_camera()
    return profile

func factor_for(world_position:Vector3) -> float:
    var p:=scene_root.to_local(world_position)
    var side:=smoothstep(X_NEAR,X_FULL,p.x)*(1.-smoothstep(X_LAST,X_FAR,p.x))
    var depth:=smoothstep(Z_FAR,Z_FAR_FULL,p.z)*(1.-smoothstep(Z_NEAR_FULL,Z_NEAR,p.z))
    var height_weight:=smoothstep(Y_MIN,Y_FULL_MIN,p.y)*(1.-smoothstep(Y_FULL_MAX,Y_MAX,p.y))
    return side*depth*height_weight

func set_profile_enabled(on:bool) -> void:
    active=on
    last_weight=-1.
    apply_camera()

func _process(_delta:float) -> void:
    apply_camera()

func restore_camera() -> void:
    if is_instance_valid(eye) and eye.environment==inner_env:
        eye.environment=before

func apply_camera() -> void:
    if not is_instance_valid(eye) or eye.environment!=inner_env:
        return
    var w:=factor_for(eye.global_position) if active else 0.
    if is_equal_approx(last_weight,w):
        return
    inner_env.ambient_light_energy=lerpf(outer_env.ambient_light_energy,LOW_ENERGY,w)
    last_weight=w

func _exit_tree() -> void:
    restore_camera()
