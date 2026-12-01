extends CharacterBody3D
const Enemy=preload("res://src/enemy.gd")
var owner_body: CharacterBody3D
var technology: float=1.0
var fuse: float=1.4
var spent: bool=false
func _ready() -> void:
 var collider:=CollisionShape3D.new()
 var sphere:=SphereShape3D.new()
 sphere.radius=0.12
 collider.shape=sphere
 add_child(collider)
 var mesh:=MeshInstance3D.new()
 var model:=SphereMesh.new()
 model.radius=0.12
 model.height=0.24
 mesh.mesh=model
 var mat:=StandardMaterial3D.new()
 mat.albedo_color=Color(0.72,0.52,0.18)
 mesh.material_override=mat
 add_child(mesh)
 collision_layer=0
 if is_instance_valid(owner_body):
  add_collision_exception_with(owner_body)
func explode() -> void:
 if spent:
  return
 spent=true
 for node in get_parent().get_children():
  if not node is Enemy or node.dead:
   continue
  var point: Vector3=node.global_position+Vector3.UP*0.85
  var distance:=global_position.distance_to(point)
  if distance>4.0:
   continue
  var query:=PhysicsRayQueryParameters3D.create(global_position,point)
  query.exclude=[get_rid()]
  if is_instance_valid(owner_body):
   query.exclude.append(owner_body.get_rid())
  var hit:=get_world_3d().direct_space_state.intersect_ray(query)
  if not hit.is_empty() and hit.collider==node:
   node.hurt(roundi(90.0*technology*(1.0-0.7*distance/4.0)))
 queue_free()
func _physics_process(delta: float) -> void:
 if spent:
  return
 fuse-=delta
 velocity.y-=9.8*delta
 var hit:=move_and_collide(velocity*delta)
 if hit!=null:
  velocity=velocity.bounce(hit.get_normal())*0.45
 if fuse<=0:
  explode()
