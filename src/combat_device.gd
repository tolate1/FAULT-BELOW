extends Node3D
const Enemy=preload("res://src/enemy.gd")
const Devices=preload("res://src/device_catalog.gd")
signal heal_requested(amount: int)
var kind: String="portable_turret"
var room_half:=Vector2(7,7)
var life: float=15.0
var interval: float=0.0
var technology: float=1.0
var owner_body: CharacterBody3D
var room_id: int=-1
var room_center: Vector3=Vector3.ZERO
var head: Node3D
var flash: MeshInstance3D
var flash_left: float=0.0
func part(parent: Node3D,size: Vector3,pos: Vector3,color: Color) -> MeshInstance3D:
 var mesh:=MeshInstance3D.new()
 var shape:=BoxMesh.new()
 shape.size=size
 mesh.mesh=shape
 var mat:=StandardMaterial3D.new()
 mat.albedo_color=color
 mesh.material_override=mat
 parent.add_child(mesh)
 mesh.position=pos
 return mesh
func _ready() -> void:
 if kind!="portable_turret":
  build_support_model()
  return
 var dark:=Color(0.14,0.23,0.25)
 part(self,Vector3(0.62,0.10,0.48),Vector3(0,0.05,0),dark)
 part(self,Vector3(0.22,0.39,0.22),Vector3(0,0.25,0),Color(0.25,0.44,0.47))
 head=Node3D.new()
 head.position.y=0.55
 add_child(head)
 part(head,Vector3(0.34,0.24,0.34),Vector3.ZERO,Color(0.25,0.64,0.72))
 part(head,Vector3(0.10,0.10,0.42),Vector3(0,0,-0.28),dark)
 flash=part(head,Vector3(0.13,0.13,0.13),Vector3(0,0,-0.53),Color(1.0,0.8,0.25))
 flash.visible=false
func build_support_model() -> void:
 var tint:=Color(0.24,0.8,0.64) if kind=="portable_scanner" else Color(0.82,0.93,0.84)
 part(self,Vector3(0.64,0.12,0.64),Vector3(0,0.06,0),Color(0.16,0.23,0.25))
 part(self,Vector3(0.35,0.48,0.35),Vector3(0,0.30,0),tint)
 if kind=="portable_scanner":
  part(self,Vector3(0.62,0.10,0.16),Vector3(0,0.59,0),tint)
 else:
  part(self,Vector3(0.33,0.08,0.10),Vector3(0,0.34,-0.19),Color(0.65,0.15,0.16))
  part(self,Vector3(0.10,0.28,0.10),Vector3(0,0.34,-0.19),Color(0.65,0.15,0.16))
 var sign:=Label3D.new()
 sign.text=str(Devices.spec(kind)[6])
 sign.position.y=0.82
 sign.billboard=BaseMaterial3D.BILLBOARD_ENABLED
 sign.font_size=28
 sign.pixel_size=0.0045
 add_child(sign)
func inside_room(point: Vector3) -> bool:
 var local:=point-room_center
 return absf(local.x)<room_half.x and absf(local.z)<room_half.y
func tick_support(delta: float) -> void:
 interval-=delta
 if interval>0: return
 var d: Array=Devices.spec(kind)
 interval=float(d[3])
 if kind=="portable_scanner":
  for node in get_parent().get_children():
   if node is Enemy and not node.dead and inside_room(node.global_position) and global_position.distance_to(node.global_position)<=float(d[4]):
    node.apply_status("reveal",float(d[5])*technology)
 elif kind=="portable_medic":
  if inside_room(owner_body.global_position) and global_position.distance_to(owner_body.global_position)<=float(d[4]):
   heal_requested.emit(maxi(1,roundi(float(d[5])*technology)))
func _physics_process(delta: float) -> void:
 life-=delta
 if life<=0 or not is_instance_valid(owner_body):
  queue_free()
  return
 if kind!="portable_turret":
  tick_support(delta)
  return
 flash_left=maxf(0.0,flash_left-delta)
 flash.visible=flash_left>0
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
  if room_id>=0:
   var local: Vector3=node.global_position-room_center
   if absf(local.x)>=7 or absf(local.z)>=7:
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
  var direction:=nearest.global_position-global_position
  head.rotation.y=atan2(-direction.x,-direction.z)
  flash_left=0.08
  flash.visible=true
  nearest.hurt(roundi(9.0*technology),{"source":"turret"})
