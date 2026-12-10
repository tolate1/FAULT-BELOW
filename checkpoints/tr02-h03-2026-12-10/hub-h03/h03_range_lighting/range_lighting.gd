extends Node
## One actual ceiling fixture. The rest of the hub retains its original environment.
const INNER_ENERGY := .08
const ROOM_X_MIN := 790.
const ROOM_X_MAX := 1000.
const ROOM_Z_NEAR := 699.
const ROOM_Z_FAR := 831.
const ENTRY_FEATHER := 27.
var camera:Camera3D
var shell:Node3D
var shared_env:Environment
var range_env:Environment
var previous:Environment
var warm_spot:SpotLight3D
var warm_legacy:OmniLight3D
var old_energy := 1.03
const INNER_SPOT_ENERGY := 1.42
var last_weight := -1.

# L02: independent service profile, same controller and same camera environment copy.
const SERVICE_X_MIN := 750.
const SERVICE_X_FULL_MIN := 778.
const SERVICE_X_FULL_MAX := 907.
const SERVICE_X_MAX := 931.
const SERVICE_Z_MIN := 515.
const SERVICE_Z_FULL_MIN := 545.
const SERVICE_Z_FULL_MAX := 661.
const SERVICE_Z_MAX := 690.
const SERVICE_INNER_AMBIENT := .08
const SERVICE_SPOT_ENERGY := 1.52
const SERVICE_SPOT_ANGLE := 43.
const SERVICE_META := Vector2(842,595)
const SERVICE_AIM := Vector2(873,616)
const SERVICE_AIM_H := .12
var service_spot:SpotLight3D
var service_legacy:OmniLight3D
var service_legacy_energy := .99
var last_service_weight := -1.

# L03 — original neutral preparation fixture inside the actual eastern room.
const PREP_X_MIN := 936.
const PREP_X_FULL_MIN := 962.
const PREP_X_FULL_MAX := 1048.
const PREP_X_MAX := 1072.
const PREP_Z_MIN := 513.
const PREP_Z_FULL_MIN := 534.
const PREP_Z_FULL_MAX := 579.
const PREP_Z_MAX := 600.
const PREP_INNER_AMBIENT := .095
const PREP_SPOT_ENERGY := 1.40
const PREP_SPOT_ANGLE := 34.
const PREP_META := Vector2(1008,557)
const PREP_AIM := Vector2(1020,552)
const PREP_AIM_H := .12
var prep_legacy:OmniLight3D
var prep_legacy_shadow_on:=false
var prep_legacy_bias:=.1
var prep_legacy_normal_bias:=1.0
var prep_legacy_energy:=1.20
var prep_legacy_range:=6.70
var prep_legacy_attenuation:=1.70
var prep_legacy_fade := Vector4()
var last_prep_weight := -1.
var prep_enabled := true

static func mount(host:Node3D, architecture:Node3D, eye:Camera3D) -> Node:
 var light_rig:=new()
 light_rig.name="RangeLighting"
 light_rig.camera=eye
 light_rig.shell=architecture
 light_rig.previous=eye.environment
 light_rig.shared_env=light_rig.previous if light_rig.previous else (host.get_node("Environment") as WorldEnvironment).environment
 if not light_rig.shared_env: return null
 light_rig.range_env=light_rig.shared_env.duplicate() as Environment
 var candidates:Array[OmniLight3D]=[]
 for node in architecture.get_children():
  if node is OmniLight3D and node.position.distance_to(architecture.at(Vector2(881,763),4.05))<.001:
   candidates.append(node)
 if candidates.size()!=1:
  light_rig.free()
  push_error("H03 range light: expected one original (881,763) fixture")
  return null
 var old:=candidates[0]
 var spot:=SpotLight3D.new()
 spot.name="RangeDirectedLamp"
 spot.position=old.position
 spot.light_color=old.light_color
 spot.light_energy=INNER_SPOT_ENERGY

 spot.light_cull_mask=old.light_cull_mask
 spot.spot_range=5.20
 spot.spot_angle=36.
 spot.spot_angle_attenuation=1.8
 spot.spot_attenuation=.9
 spot.shadow_enabled=true
 spot.shadow_bias=.006
 spot.shadow_normal_bias=.55
 spot.shadow_blur=.55
 light_rig.warm_legacy=old
 light_rig.old_energy=old.light_energy

 light_rig.warm_spot=spot
 light_rig.prepare_service()
 light_rig.prepare_prep()
 light_rig.prepare_archive_occlusion()
 host.add_child(light_rig)
 eye.environment=light_rig.range_env
 light_rig.apply_camera()
 return light_rig

func _process(_delta:float) -> void:
 apply_camera()

func factor_for(world_pos:Vector3) -> float:
 var p:=shell.to_local(world_pos)
 var plan:=Vector2(p.x*33.9+608.,(p.z-3.)*33.9+632.)
 var entry:=smoothstep(ROOM_Z_NEAR-5.,ROOM_Z_NEAR+ENTRY_FEATHER-5.,plan.y)
 var lateral:=smoothstep(ROOM_X_MIN-2.,ROOM_X_MIN+2.,plan.x)*(1.-smoothstep(ROOM_X_MAX-2.,ROOM_X_MAX+2.,plan.x))
 return entry*lateral*(1.-smoothstep(ROOM_Z_FAR-1.,ROOM_Z_FAR+3.,plan.y))

func prepare_service() -> void:
 var found:Array[OmniLight3D]=[]
 for node in shell.get_children():
  if node is OmniLight3D and node.position.distance_to(shell.at(SERVICE_META,4.05))<.001:
   found.append(node)
 if found.size()!=1:
  push_warning("H03 service light: expected one original (842,595) fixture; leave service unmodified")
  return
 service_legacy=found[0]
 service_legacy_energy=service_legacy.light_energy
 service_spot=SpotLight3D.new()
 service_spot.name="ServiceDirectedLamp"
 service_spot.position=service_legacy.position
 service_spot.light_color=service_legacy.light_color
 service_spot.light_energy=0.
 service_spot.light_cull_mask=service_legacy.light_cull_mask
 service_spot.spot_range=5.20
 service_spot.spot_angle=SERVICE_SPOT_ANGLE
 service_spot.spot_angle_attenuation=1.44
 service_spot.spot_attenuation=.92
 service_spot.shadow_enabled=true
 service_spot.shadow_bias=.006
 service_spot.shadow_normal_bias=.55
 service_spot.shadow_blur=.55

func service_factor_for(world_pos:Vector3) -> float:
 if not is_instance_valid(service_legacy): return 0.
 var p:=shell.to_local(world_pos)
 var plan:=Vector2(p.x*33.9+608.,(p.z-3.)*33.9+632.)
 var x:=smoothstep(SERVICE_X_MIN,SERVICE_X_FULL_MIN,plan.x)*(1.-smoothstep(SERVICE_X_FULL_MAX,SERVICE_X_MAX,plan.x))
 var z:=smoothstep(SERVICE_Z_MIN,SERVICE_Z_FULL_MIN,plan.y)*(1.-smoothstep(SERVICE_Z_FULL_MAX,SERVICE_Z_MAX,plan.y))
 return x*z

func apply_service_weight(w:float) -> void:
 if not is_instance_valid(service_legacy) or not is_instance_valid(service_spot): return
 service_legacy.light_energy=service_legacy_energy*(1.-w)
 service_spot.light_energy=SERVICE_SPOT_ENERGY*w
 if w<=.00001:
  if service_spot.get_parent()!=null:
   shell.remove_child(service_spot)
 else:
  if service_spot.get_parent()==null:
   shell.add_child(service_spot)
   service_spot.look_at(shell.to_global(shell.at(SERVICE_AIM,SERVICE_AIM_H)))

func prepare_prep() -> void:
 var found:Array[OmniLight3D]=[]
 for node in shell.get_children():
  if node is OmniLight3D and node.position.distance_to(shell.at(PREP_META,4.05))<.001:
   found.append(node)
 if found.size()!=1:
  push_warning("H03 prep light: expected one original (1008,557) fixture; leave prep unmodified")
  return
 prep_legacy=found[0]
 prep_legacy_shadow_on=prep_legacy.shadow_enabled
 prep_legacy_bias=prep_legacy.shadow_bias
 prep_legacy_normal_bias=prep_legacy.shadow_normal_bias
 prep_legacy_energy=prep_legacy.light_energy
 prep_legacy_range=prep_legacy.omni_range
 prep_legacy_attenuation=prep_legacy.omni_attenuation
 prep_legacy_fade=Vector4(1. if prep_legacy.distance_fade_enabled else 0.,prep_legacy.distance_fade_begin,prep_legacy.distance_fade_length,prep_legacy.distance_fade_shadow)
 # Reuse the same source/RID; bound its physical footprint without a camera-dependent switch.
 prep_legacy.shadow_enabled=true
 prep_legacy.shadow_bias=.10
 prep_legacy.shadow_normal_bias=.80
 prep_legacy.light_energy=1.05
 prep_legacy.omni_range=5.55
 prep_legacy.omni_attenuation=1.90
 # LOD of the existing light; its shadow is never cut while its light is still visible.
 prep_legacy.distance_fade_enabled=true
 prep_legacy.distance_fade_begin=4.35
 prep_legacy.distance_fade_length=.80
 prep_legacy.distance_fade_shadow=5.15

# Keep the existing archive lamps. The opaque wall, not the player position,
# controls which surfaces receive their light. At distance the light and its
# shadow are retired together, never leaving a visible unshadowed source.
func prepare_archive_occlusion() -> void:
 for plan in [Vector2(1003,438),Vector2(870,439)]:
  var matches:Array[OmniLight3D]=[]
  for node in shell.get_children():
   if node is OmniLight3D and node.position.distance_to(shell.at(plan,4.05))<.001:
    matches.append(node)
  if matches.size()!=1:
   push_warning("H03 archive occlusion: expected one original fixture at "+str(plan))
   continue
  var fixture:=matches[0]
  fixture.shadow_enabled=true
  fixture.shadow_bias=.1
  fixture.shadow_normal_bias=.8
  fixture.distance_fade_enabled=true
  fixture.distance_fade_begin=5.20
  fixture.distance_fade_length=.65
  fixture.distance_fade_shadow=5.85

func prep_factor_for(world_pos:Vector3) -> float:
 if not is_instance_valid(prep_legacy): return 0.
 var p:=shell.to_local(world_pos)
 var plan:=Vector2(p.x*33.9+608.,(p.z-3.)*33.9+632.)
 var x:=smoothstep(PREP_X_MIN,PREP_X_FULL_MIN,plan.x)*(1.-smoothstep(PREP_X_FULL_MAX,PREP_X_MAX,plan.x))
 var z:=smoothstep(PREP_Z_MIN,PREP_Z_FULL_MIN,plan.y)*(1.-smoothstep(PREP_Z_FULL_MAX,PREP_Z_MAX,plan.y))
 return x*z

func set_prep_enabled(enabled:bool) -> void:
 prep_enabled=enabled
 last_prep_weight=-1.
 apply_camera()

func apply_camera() -> void:
 if not is_instance_valid(camera): return
 var w:=factor_for(camera.global_position)
 var sw:=service_factor_for(camera.global_position)
 var pw:=prep_factor_for(camera.global_position) if prep_enabled else 0.
 var change_range:=not is_equal_approx(w,last_weight)
 var change_service:=not is_equal_approx(sw,last_service_weight)
 var change_prep:=not is_equal_approx(pw,last_prep_weight)
 if not change_range and not change_service and not change_prep: return
 if change_range:
  last_weight=w
  warm_legacy.light_energy=old_energy*(1.-w)
  warm_spot.light_energy=INNER_SPOT_ENERGY*w
  if w<=.00001:
   if warm_spot.get_parent()!=null:
    shell.remove_child(warm_spot)
  else:
   if warm_spot.get_parent()==null:
    shell.add_child(warm_spot)
    warm_spot.look_at(shell.to_global(shell.at(Vector2(895,783),.1)))
 if change_service:
  last_service_weight=sw
  apply_service_weight(sw)
 var range_ambient:=lerpf(shared_env.ambient_light_energy,INNER_ENERGY,w)
 if change_prep:
  last_prep_weight=pw
 var service_ambient:=lerpf(range_ambient,SERVICE_INNER_AMBIENT,sw)
 range_env.ambient_light_energy=lerpf(service_ambient,PREP_INNER_AMBIENT,pw)

func _exit_tree() -> void:
 if is_instance_valid(camera) and camera.environment==range_env:
  camera.environment=previous
 if is_instance_valid(warm_spot) and warm_spot.get_parent()==null:
  warm_spot.free()
 if is_instance_valid(service_legacy):
  service_legacy.light_energy=service_legacy_energy
 if is_instance_valid(service_spot):
  if service_spot.get_parent()==null:
   service_spot.free()
  elif not service_spot.get_parent().is_queued_for_deletion():
   service_spot.queue_free()
 if is_instance_valid(prep_legacy):
  prep_legacy.shadow_enabled=prep_legacy_shadow_on
  prep_legacy.shadow_bias=prep_legacy_bias
  prep_legacy.shadow_normal_bias=prep_legacy_normal_bias
  prep_legacy.light_energy=prep_legacy_energy
  prep_legacy.omni_range=prep_legacy_range
  prep_legacy.omni_attenuation=prep_legacy_attenuation
  prep_legacy.distance_fade_enabled=prep_legacy_fade.x>0.
  prep_legacy.distance_fade_begin=prep_legacy_fade.y
  prep_legacy.distance_fade_length=prep_legacy_fade.z
  prep_legacy.distance_fade_shadow=prep_legacy_fade.w
