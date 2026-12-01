extends CharacterBody3D
signal defeated
signal strike(amount: int)
var hp: int = 70
var boss: bool=false
var boss_name: String="WARDEN"
var max_hp: int=70
var room_center: Vector3=Vector3.ZERO
var confined: bool=false
var phase: int=1
var pulse: bool=false
var target: CharacterBody3D
var cooldown: float = 0.0
var windup: float = 0.0
var dead: bool = false
var mesh: MeshInstance3D
var label: Label3D
func _ready() -> void:
 max_hp=hp
 var collider := CollisionShape3D.new()
 var shape := CapsuleShape3D.new()
 shape.radius = 0.65 if boss else 0.4
 shape.height = 2.4 if boss else 1.7
 collider.shape = shape
 collider.position.y = shape.height/2.0
 add_child(collider)
 mesh = MeshInstance3D.new()
 var model := CapsuleMesh.new()
 model.radius = shape.radius
 model.height = shape.height
 mesh.mesh = model
 mesh.position.y = shape.height/2.0
 add_child(mesh)
 paint(Color(0.65,0.24,0.22))
 label = Label3D.new()
 label.position.y = shape.height+0.3
 label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
 label.font_size = 36
 label.pixel_size = 0.008
 add_child(label)
 update_label()
func update_label() -> void:
 if boss:
  phase=3 if hp<=max_hp*0.35 else (2 if hp<=max_hp*0.70 else 1)
  label.text="%s | Phase %d | %d HP" % [boss_name,phase,hp]
 else:
  label.text=str(hp)
func paint(color: Color) -> void:
 var mat := StandardMaterial3D.new()
 mat.albedo_color = color
 mesh.material_override = mat
func hurt(amount: int) -> bool:
 if dead or amount <= 0:
  return false
 hp = maxi(0,hp-amount)
 update_label()
 if hp == 0:
  dead = true
  defeated.emit()
  queue_free()
 return true
func visible_target() -> bool:
 var start := global_position + Vector3.UP * 0.85
 var end := target.global_position + Vector3.UP * 0.85
 var query := PhysicsRayQueryParameters3D.create(start,end)
 query.exclude = [get_rid()]
 var hit := get_world_3d().direct_space_state.intersect_ray(query)
 return not hit.is_empty() and hit.collider == target
func _physics_process(delta: float) -> void:
 if dead or not is_instance_valid(target):
  return
 cooldown = maxf(0.0,cooldown-delta)
 var offset := target.global_position-global_position
 var distance := offset.length()
 var inside := not confined or (absf(target.global_position.x-room_center.x)<6.2 and absf(target.global_position.z-room_center.z)<6.2)
 var seen := inside and distance < 15.0 and visible_target()
 velocity = Vector3(0,velocity.y-9.8*delta,0)
 if windup > 0.0:
  windup = maxf(0.0,windup-delta)
  if windup == 0.0:
   if seen and distance < (4.8 if pulse else (2.4 if boss else 1.9)):
    strike.emit(20 if boss else 12)
   pulse=false
   cooldown = (1.3-0.18*phase) if boss else 0.9
   paint(Color(0.65,0.24,0.22))
 elif seen:
  if boss and phase>=2 and cooldown==0.0 and distance<4.8:
   pulse=true
   windup=0.85 if phase==2 else 0.6
   paint(Color(0.55,0.25,1.0))
  elif distance > (1.9 if boss else 1.5):
   offset.y = 0.0
   var direction := offset.normalized()
   velocity.x = direction.x * (2.4+0.5*phase if boss else 2.6)
   velocity.z = direction.z * (2.4+0.5*phase if boss else 2.6)
  elif cooldown == 0.0:
   windup = 0.45
   paint(Color(1.0,0.65,0.15))
 move_and_slide()
