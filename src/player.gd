extends CharacterBody3D
var camera: Camera3D
var pitch: float=0.0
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
 camera.fov=75.0
 add_child(camera)
 camera.current=true
func _unhandled_input(event: InputEvent) -> void:
 if active and event is InputEventMouseMotion and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
  var sensitivity:=0.0014 if aiming else 0.002
  rotate_y(-event.relative.x*sensitivity)
  pitch=clampf(pitch-event.relative.y*sensitivity,-1.5,1.5)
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
func _physics_process(delta: float) -> void:
 if not active:
  return
 set_crouch(Input.is_action_pressed("crouch"))
 aiming=Input.is_action_pressed("aim")
 camera.fov=move_toward(camera.fov,55.0 if aiming else 75.0,100.0*delta)
 camera.position.y=move_toward(camera.position.y,0.95 if crouched else 1.6,4.0*delta)
 if recoil_offset>0:
  recoil_offset=move_toward(recoil_offset,0.0,0.28*delta)
  camera.rotation.x=clampf(pitch+recoil_offset,-1.55,1.55)
 var axis:=Input.get_vector("left","right","forward","back")
 var direction:=transform.basis*Vector3(axis.x,0,axis.y)
 var speed:=walk_speed
 if crouched:
  speed*=0.52
 elif aiming:
  speed*=0.7
 elif Input.is_action_pressed("sprint"):
  speed*=7.5/5.2*sprint_multiplier
 velocity.x=direction.x*speed*speed_multiplier
 velocity.z=direction.z*speed*speed_multiplier
 if not is_on_floor():
  velocity.y-=9.8*delta
 elif Input.is_action_just_pressed("jump") and not crouched:
  velocity.y=4.1*jump_multiplier
 move_and_slide()
