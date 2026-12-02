extends CharacterBody3D
const Ladder=preload("res://src/climb_ladder.gd")
const CLIMB_SPEED:=2.8
var ladder: Ladder
var camera: Camera3D
var flashlight: SpotLight3D
var flashlight_enabled: bool=false
var pitch: float=0.0
var base_fov: float=75.0
var mouse_sensitivity: float=1.0
var invert_mouse_y: bool=false
var toggle_crouch: bool=false
var toggle_aim: bool=false
var toggle_sprint: bool=false
var crouch_latched: bool=false
var aim_latched: bool=false
var sprint_latched: bool=false
var active: bool=true
var speed_multiplier: float=1.0
var walk_speed: float=5.2
var sprint_multiplier: float=1.0
var jump_multiplier: float=1.0
var collider: CollisionShape3D
var capsule: CapsuleShape3D
var crouched: bool=false
var aiming: bool=false
var recoil_offset: float=0.0
const STEP_HEIGHT:=0.26
const STAND_HEIGHT:=1.8
const CROUCH_HEIGHT:=1.1
func _ready() -> void:
 collider=CollisionShape3D.new()
 capsule=CapsuleShape3D.new()
 capsule.radius=0.35
 capsule.height=STAND_HEIGHT
 collider.shape=capsule
 collider.position.y=STAND_HEIGHT*0.5
 add_child(collider)
 camera=Camera3D.new()
 camera.position.y=1.6
 camera.fov=base_fov
 add_child(camera)
 camera.current=true
 flashlight=SpotLight3D.new()
 flashlight.light_color=Color(0.94,0.96,1.0)
 flashlight.light_energy=2.2
 flashlight.spot_range=22.0
 flashlight.spot_angle=32.0
 flashlight.spot_angle_attenuation=1.6
 flashlight.shadow_enabled=true
 flashlight.visible=false
 camera.add_child(flashlight)
 flashlight.position=Vector3(0.18,-0.12,0)
func toggle_flashlight() -> void:
 if not active or not is_instance_valid(flashlight):
  return
 flashlight_enabled=not flashlight_enabled
 flashlight.visible=flashlight_enabled
func _unhandled_input(event: InputEvent) -> void:
 if active and event is InputEventMouseMotion and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
  var sensitivity: float=(0.0014 if aiming else 0.002)*mouse_sensitivity
  rotate_y(-event.relative.x*sensitivity)
  pitch=clampf(pitch-event.relative.y*sensitivity*(-1.0 if invert_mouse_y else 1.0),-1.5,1.5)
  camera.rotation.x=clampf(pitch+recoil_offset,-1.55,1.55)
func can_stand() -> bool:
 var shape:=CapsuleShape3D.new()
 shape.radius=0.35
 shape.height=STAND_HEIGHT
 var query:=PhysicsShapeQueryParameters3D.new()
 query.shape=shape
 query.transform=Transform3D(global_transform.basis,global_position+Vector3.UP*(STAND_HEIGHT*0.5+0.035))
 query.exclude=[get_rid()]
 query.collision_mask=collision_mask
 return get_world_3d().direct_space_state.intersect_shape(query,1).is_empty()
func set_crouch(wanted: bool) -> bool:
 if wanted==crouched:
  return true
 if not wanted and not can_stand():
  return false
 crouched=wanted
 capsule.height=CROUCH_HEIGHT if crouched else STAND_HEIGHT
 collider.position.y=capsule.height*0.5
 return true
func add_recoil(strength: float) -> void:
 recoil_offset=clampf(recoil_offset+strength,0.0,0.18)
 camera.rotation.x=clampf(pitch+recoil_offset,-1.55,1.55)
func nearby_ladder() -> Ladder:
 for node in get_tree().get_nodes_in_group("climb_ladder"):
  if node is Ladder and node.get_parent()==get_parent() and node.can_attach(global_position):
   return node
 return null

func attach_ladder(candidate: Ladder) -> bool:
 if not is_instance_valid(candidate) or not candidate.can_attach(global_position) or not set_crouch(false):
  return false
 var motion:=candidate.attachment(global_position)-global_position
 if test_move(global_transform,motion,null,0.001):
  return false
 move_and_collide(motion)
 ladder=candidate
 velocity=Vector3.ZERO
 return true

func leave_ladder() -> void:
 ladder=null
 velocity=Vector3.ZERO

func tick_ladder(delta: float) -> bool:
 if Input.is_action_just_pressed("interact"):
  if is_instance_valid(ladder):
   leave_ladder()
   return true
  var candidate:=nearby_ladder()
  if candidate!=null and attach_ladder(candidate):
   return true
 if not is_instance_valid(ladder):
  return false
 if Input.is_action_just_pressed("jump"):
  var away:=ladder.global_transform.basis.z
  leave_ladder()
  velocity=away*2.0+Vector3.UP*2.0
  move_and_slide()
  return true
 var axis:=Input.get_axis("back","forward")
 var local:=ladder.to_local(global_position)
 var target_y:=clampf(local.y+axis*CLIMB_SPEED*delta,0.06,ladder.height+Ladder.TOP_CLEARANCE)
 var motion:=ladder.to_global(Vector3(0,target_y,Ladder.OFFSET))-global_position
 move_and_collide(motion)
 if axis>0 and ladder.to_local(global_position).y>=ladder.height+Ladder.TOP_CLEARANCE-0.01:
  var exit_motion:=ladder.upper_exit()-global_position
  if not test_move(global_transform,exit_motion,null,0.001):
   move_and_collide(exit_motion)
   leave_ladder()
 elif axis<0 and ladder.to_local(global_position).y<=0.07:
  leave_ladder()
 return true

# Step up only onto a real marked stair tread. A wall, jump obstacle,
# airborne player or blocked overhead capsule must never trigger climbing.
func try_step_up(horizontal: Vector3) -> bool:
 if not is_on_floor() or velocity.y>0.0 or horizontal.length_squared()<0.000001:
  return false
 var impact:=KinematicCollision3D.new()
 if not test_move(global_transform,horizontal,impact,0.001) or impact.get_normal().y>=0.707:
  return false
 var front:=global_position+horizontal+horizontal.normalized()*(capsule.radius+0.035)
 var query:=PhysicsRayQueryParameters3D.create(front+Vector3.UP*(STEP_HEIGHT+0.06),front-Vector3.UP*0.05)
 query.exclude=[get_rid()]
 query.collision_mask=collision_mask
 var hit:=get_world_3d().direct_space_state.intersect_ray(query)
 if hit.is_empty() or not hit.collider is StaticBody3D or not hit.collider.has_meta("walk_step") or hit.normal.y<0.9:
  return false
 var rise: float=hit.position.y-global_position.y
 if rise<=0.015 or rise>STEP_HEIGHT:
  return false
 var lift:=Vector3.UP*(rise+0.015)
 if test_move(global_transform,lift,null,0.001):
  return false
 var elevated:=global_transform
 elevated.origin+=lift
 if test_move(elevated,horizontal,null,0.001):
  return false
 move_and_collide(lift)
 return true
func _physics_process(delta: float) -> void:
 if not active:
  return
 if InputMap.has_action("flashlight") and Input.is_action_just_pressed("flashlight"):
  toggle_flashlight()
 if is_instance_valid(ladder):
  crouch_latched=false
  sprint_latched=false
 elif toggle_crouch and Input.is_action_just_pressed("crouch"):
  crouch_latched=not crouch_latched
 if toggle_aim and Input.is_action_just_pressed("aim"):
  aim_latched=not aim_latched
 if toggle_sprint and Input.is_action_just_pressed("sprint"):
  sprint_latched=not sprint_latched
 set_crouch(not is_instance_valid(ladder) and (crouch_latched if toggle_crouch else Input.is_action_pressed("crouch")))
 aiming=aim_latched if toggle_aim else Input.is_action_pressed("aim")
 camera.fov=move_toward(camera.fov,base_fov-20.0 if aiming else base_fov,100.0*delta)
 camera.position.y=move_toward(camera.position.y,0.95 if crouched else 1.6,4.0*delta)
 if recoil_offset>0:
  recoil_offset=move_toward(recoil_offset,0.0,0.28*delta)
  camera.rotation.x=clampf(pitch+recoil_offset,-1.55,1.55)
 if tick_ladder(delta):
  return
 var axis:=Input.get_vector("left","right","forward","back")
 if axis.is_zero_approx() or aiming or crouched:
  sprint_latched=false
 var direction:=transform.basis*Vector3(axis.x,0,axis.y)
 var speed:=walk_speed
 if crouched:
  speed*=0.52
 elif aiming:
  speed*=0.7
 elif (sprint_latched if toggle_sprint else Input.is_action_pressed("sprint")):
  speed*=7.5/5.2*sprint_multiplier
 velocity.x=direction.x*speed*speed_multiplier
 velocity.z=direction.z*speed*speed_multiplier
 if not is_on_floor():
  velocity.y-=9.8*delta
 elif Input.is_action_just_pressed("jump") and not crouched:
  velocity.y=4.1*jump_multiplier
 else:
  try_step_up(Vector3(velocity.x,0,velocity.z)*delta)
 floor_snap_length=STEP_HEIGHT+0.06
 move_and_slide()
