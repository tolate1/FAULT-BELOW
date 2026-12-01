extends CharacterBody3D
signal defeated
signal strike(amount: int)
var hp: int = 70
var target: CharacterBody3D
var cooldown: float = 0.0
var windup: float = 0.0
var dead: bool = false
var mesh: MeshInstance3D
var label: Label3D
func _ready() -> void:
 var collider := CollisionShape3D.new()
 var shape := CapsuleShape3D.new()
 shape.radius = 0.4
 shape.height = 1.7
 collider.shape = shape
 collider.position.y = 0.85
 add_child(collider)
 mesh = MeshInstance3D.new()
 var model := CapsuleMesh.new()
 model.radius = 0.4
 model.height = 1.7
 mesh.mesh = model
 mesh.position.y = 0.85
 add_child(mesh)
 paint(Color(0.65,0.24,0.22))
 label = Label3D.new()
 label.position.y = 2.0
 label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
 label.font_size = 36
 label.pixel_size = 0.008
 add_child(label)
 label.text = str(hp)
func paint(color: Color) -> void:
 var mat := StandardMaterial3D.new()
 mat.albedo_color = color
 mesh.material_override = mat
func hurt(amount: int) -> bool:
 if dead or amount <= 0:
  return false
 hp = maxi(0,hp-amount)
 label.text = str(hp)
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
 var seen := distance < 15.0 and visible_target()
 velocity = Vector3(0,velocity.y-9.8*delta,0)
 if windup > 0.0:
  windup = maxf(0.0,windup-delta)
  if windup == 0.0:
   if seen and distance < 1.9:
    strike.emit(12)
   cooldown = 0.9
   paint(Color(0.65,0.24,0.22))
 elif seen:
  if distance > 1.5:
   offset.y = 0.0
   var direction := offset.normalized()
   velocity.x = direction.x * 2.6
   velocity.z = direction.z * 2.6
  elif cooldown == 0.0:
   windup = 0.45
   paint(Color(1.0,0.65,0.15))
 move_and_slide()
