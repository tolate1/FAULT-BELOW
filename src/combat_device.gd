extends Node3D
const Enemy=preload("res://src/enemy.gd")
const Devices=preload("res://src/device_catalog.gd")
const Navigation=preload("res://src/room_navigation.gd")
var navigation: Navigation
var barrier_body: StaticBody3D
var relay_flash: MeshInstance3D
var pulse_left: float=0.0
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
 if kind=="portable_barrier":
  build_barrier()
  return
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
func build_barrier() -> void:
 barrier_body=StaticBody3D.new()
 add_child(barrier_body)
 var shape:=BoxShape3D.new()
 shape.size=Devices.BARRIER_SIZE
 var collision:=CollisionShape3D.new()
 collision.shape=shape
 collision.position.y=Devices.BARRIER_SIZE.y*0.5
 barrier_body.add_child(collision)
 part(barrier_body,Devices.BARRIER_SIZE,Vector3(0,Devices.BARRIER_SIZE.y*0.5,0),Color(0.18,0.47,0.57))
 for side in [-1,1]:
  part(barrier_body,Vector3(0.12,1.8,0.29),Vector3(side*1.04,0.9,0),Color(0.12,0.21,0.25))
 part(barrier_body,Vector3(2.2,0.11,0.29),Vector3(0,1.74,0),Color(0.28,0.78,0.87))
 var sign:=Label3D.new()
 sign.text="TEMPORARY COVER"
 sign.position.y=2.0
 sign.billboard=BaseMaterial3D.BILLBOARD_ENABLED
 sign.font_size=24
 sign.pixel_size=0.004
 add_child(sign)
func _exit_tree() -> void:
 if navigation!=null:
  navigation.remove_temporary(get_instance_id())
func build_support_model() -> void:
 var tint:=Color(0.24,0.8,0.64) if kind=="portable_scanner" else Color(0.82,0.93,0.84)
 part(self,Vector3(0.64,0.12,0.64),Vector3(0,0.06,0),Color(0.16,0.23,0.25))
 part(self,Vector3(0.35,0.48,0.35),Vector3(0,0.30,0),tint)
 if kind=="portable_scanner":
  part(self,Vector3(0.62,0.10,0.16),Vector3(0,0.59,0),tint)
 elif kind=="portable_emp":
  part(self,Vector3(0.46,0.13,0.46),Vector3(0,0.56,0),Color(0.55,0.31,0.82))
  relay_flash=part(self,Vector3(0.18,0.18,0.18),Vector3(0,0.73,0),Color(0.75,0.45,1.0))
  relay_flash.visible=false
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
 if kind=="portable_barrier": return
 if is_instance_valid(relay_flash):
  pulse_left=maxf(0.0,pulse_left-delta)
  relay_flash.visible=pulse_left>0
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
 elif kind=="portable_emp":
  pulse_left=0.16
  relay_flash.visible=true
  var origin:=global_position+Vector3.UP*0.7
  for node in get_parent().get_children():
   if not node is Enemy or node.dead or not inside_room(node.global_position): continue
   var point: Vector3=node.global_position+Vector3.UP*0.85
   if origin.distance_to(point)>float(d[4]): continue
   var query:=PhysicsRayQueryParameters3D.create(origin,point)
   query.exclude=[owner_body.get_rid()]
   var hit:=get_world_3d().direct_space_state.intersect_ray(query)
   if hit.is_empty() or hit.collider!=node: continue
   if not node.boss and node.objective_name.is_empty(): node.apply_status("stun",minf(1.5,0.75*technology))
   node.hurt(maxi(1,roundi(float(d[5])*technology)),{"source":"emp_relay"})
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
