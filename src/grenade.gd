extends CharacterBody3D
const Enemy=preload("res://src/enemy.gd")
const Catalog=preload("res://src/grenade_catalog.gd")
const Cloud=preload("res://src/smoke_cloud.gd")
var owner_body: CharacterBody3D
var technology: float=1.0
var kind: String="frag"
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
 mat.albedo_color=Catalog.spec(kind)[3]
 mesh.material_override=mat
 add_child(mesh)
 collision_layer=0
 if is_instance_valid(owner_body):
  add_collision_exception_with(owner_body)
func explode() -> void:
 if spent:
  return
 spent=true
 if kind=="smoke":
  var cloud:=Cloud.new()
  cloud.life=7.0*technology
  get_parent().add_child(cloud)
  cloud.global_position=global_position
  queue_free()
  return
 var radius: float=Catalog.spec(kind)[2]
 for node in get_parent().get_children():
  if not node is Enemy or node.dead:
   continue
  var point: Vector3=node.global_position+Vector3.UP*0.85
  var distance:=global_position.distance_to(point)
  if distance>radius:
   continue
  if kind=="scan":
   node.apply_status("reveal",8.0*technology)
   continue
  var query:=PhysicsRayQueryParameters3D.create(global_position,point)
  query.exclude=[get_rid()]
  if is_instance_valid(owner_body):
   query.exclude.append(owner_body.get_rid())
  var hit:=get_world_3d().direct_space_state.intersect_ray(query)
  if hit.is_empty() or hit.collider!=node:
   continue
  match kind:
   "frag": node.hurt(roundi(90.0*technology*(1.0-0.7*distance/radius)),{"source":"grenade","kind":kind})
   "flash": node.apply_status("stun",2.5*technology)
   "fire": node.apply_status("burn",4.0*technology,roundi(7.0*technology))
   "cryo":
    node.apply_status("slow",5.0*technology)
    node.hurt(roundi(15.0*technology),{"source":"grenade","kind":kind})
   "emp":
    node.apply_status("stun",(4.0 if node.archetype=="drone" else 1.5)*technology)
    if node.archetype=="drone":
     node.hurt(roundi(35.0*technology),{"source":"grenade","kind":kind})
   "gravity":
    var pull: Vector3=global_position-node.global_position
    pull.y=0
    var travel:=pull.normalized()*minf(2.5*technology,maxf(0.0,pull.length()-0.7))
    var dest: Vector3=node.global_position+travel-node.room_center
    if not node.confined or (absf(dest.x)<5.9 and absf(dest.z)<5.9):
     node.move_and_collide(travel)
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
