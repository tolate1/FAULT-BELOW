extends Node3D
signal impact(enemy_hit: bool)
const Enemy=preload("res://src/enemy.gd")
var direction: Vector3=Vector3.FORWARD
var speed: float=28.0
var life: float=2.8
var damage: int=85
var owner_body: CharacterBody3D
var spent: bool=false
var hit_handler: Callable
func _ready() -> void:
 var mesh:=MeshInstance3D.new()
 var shape:=SphereMesh.new()
 shape.radius=0.07
 shape.height=0.14
 mesh.mesh=shape
 var mat:=StandardMaterial3D.new()
 mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 mat.albedo_color=Color(0.30,0.83,1.0)
 mesh.material_override=mat
 add_child(mesh)
func finish(hit: bool) -> void:
 if spent:
  return
 spent=true
 impact.emit(hit)
 queue_free()
func _physics_process(delta: float) -> void:
 if spent:
  return
 life-=delta
 if life<=0 or not is_instance_valid(owner_body):
  finish(false)
  return
 var next:=global_position+direction.normalized()*speed*delta
 var query:=PhysicsRayQueryParameters3D.create(global_position,next)
 query.exclude=[owner_body.get_rid()]
 var hit:=get_world_3d().direct_space_state.intersect_ray(query)
 if not hit.is_empty():
  var success: bool=false
  if hit.collider is Enemy:
   success=bool(hit_handler.call(hit.collider,damage)) if hit_handler.is_valid() else hit.collider.hurt(damage)
  finish(success)
  return
 global_position=next
