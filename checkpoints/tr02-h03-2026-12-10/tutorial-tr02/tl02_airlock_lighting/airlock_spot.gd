extends RefCounted
## TL02 direct practical helper. Caller must supply the measured trial profile; no default retune.

const SOURCE_POSITION := Vector3(.08,4.046,-21.12)
const SOURCE_COLOR := Color("#d8ddd0")
const PANEL_POSITION := Vector3(.77,3.61,-20.95)
const PROFILE_FIELDS := ["target","energy","cone","range","angular_fade"]
const REQUIRED_LEGACY_ENERGY := 2.40

static func identifies_source(light:SpotLight3D) -> bool:
    if light==null or not light.shadow_enabled:
        return false
    return light.position.distance_to(SOURCE_POSITION)<.001 and light.light_color.is_equal_approx(SOURCE_COLOR)

static func snapshot(light:SpotLight3D) -> Dictionary:
    if not identifies_source(light): return {}
    return {
        "pose":light.transform,"energy":light.light_energy,
        "range":light.spot_range,"cone":light.spot_angle,"angular_fade":light.spot_angle_attenuation,
        "bias":light.shadow_bias,"normal_bias":light.shadow_normal_bias,"blur":light.shadow_blur,
        "visible":light.visible,
    }

static func restore(light:SpotLight3D, old:Dictionary) -> bool:
    if not identifies_source(light) or old.is_empty(): return false
    light.transform=old["pose"]
    light.light_energy=old["energy"]
    light.spot_range=old["range"]
    light.spot_angle=old["cone"]
    light.spot_angle_attenuation=old["angular_fade"]
    light.shadow_bias=old["bias"]
    light.shadow_normal_bias=old["normal_bias"]
    light.shadow_blur=old["blur"]
    light.visible=old["visible"]
    return true

static func apply_profile(light:SpotLight3D, profile:Dictionary) -> bool:
    if not identifies_source(light):
        return false
    for field in PROFILE_FIELDS:
        if not profile.has(field): return false
    if not profile["target"] is Vector3:
        return false
    var target:Vector3=profile["target"]
    # Physical aim must remain on the pre-seal approach; never aim beyond the gate.
    if absf(target.x)>1.58 or target.y<1.20 or target.y>2.65 or target.z< -22.24 or target.z> -19.25:
        return false
    var energy:=float(profile["energy"])
    var cone:=float(profile["cone"])
    var distance:=float(profile["range"])
    var fade:=float(profile["angular_fade"])
    if energy<=0. or energy>REQUIRED_LEGACY_ENERGY or cone<20. or cone>62. or distance<=0. or distance>6. or fade<=0. or fade>4.:
        return false
    var host:=light.get_parent() as Node3D
    if host==null:
        return false
    light.look_at(host.to_global(target))
    light.light_energy=energy
    light.spot_angle=cone
    light.spot_range=distance
    light.spot_angle_attenuation=fade
    # Default to the original .16/1.45 bias values. Optional explicit opt-in after native acne test.
    if profile.has("bias"): light.shadow_bias=clampf(float(profile["bias"]),.09,.22)
    if profile.has("normal_bias"): light.shadow_normal_bias=clampf(float(profile["normal_bias"]),.50,1.65)
    if profile.has("blur"): light.shadow_blur=clampf(float(profile["blur"]),.55,1.20)
    return true
