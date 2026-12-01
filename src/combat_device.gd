extends Node3D
const Enemy=preload("res://src/enemy.gd")
var life: float=15.0
var interval: float=0.0
var technology: float=1.0
var owner_body: CharacterBody3D
var room_id: int=-1
func _ready() -> void:
 var mesh:=MeshInstance3D.new()
 var shape:=BoxMesh.new()
 shape.size=Vector3(0.5,0.7,0.5)
 mesh.mesh=shape
 var mat:=StandardMaterial3D.new()
 mat.albedo_color=Color(0.25,0.64,0.72)
 mesh.material_override=mat
 add_child(mesh)
 mesh.position.y=0.35
func _physics_process(delta: float) -> void:
 life-=delta
 if life<=0 or not is_instance_valid(owner_body):
  queue_free()
  return
 interval-=delta
 if interval>0:
  return
 interval=0.45
 var origin:=global_position+Vector3.UP*0.55
 var nearest: Enemy=null
 var best:=9.0
 for node in get_parent().get_children():
  if not node is Enemy or node.dead:
   continue
  var dest: Vector3=node.global_position+Vector3.UP*0.85
  var distance:=origin.distance_to(dest)
  if distance>=best:
   continue
  var query:=PhysicsRayQueryParameters3D.create(origin,dest)
  query.exclude=[owner_body.get_rid()]
  var hit:=get_world_3d().direct_space_state.intersect_ray(query)
  if not hit.is_empty() and hit.collider==node:
   nearest=node
   best=distance
 if nearest!=null:
  nearest.hurt(roundi(9.0*technology))
