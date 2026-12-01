extends CharacterBody3D
signal defeated
signal strike(amount: int)
const TYPES={
 "infected":[70,2.6,12,0.45,0.9,Color(0.65,0.24,0.22)],
 "runner":[45,4.0,8,0.32,0.75,Color(0.76,0.43,0.20)],
 "guard":[100,2.3,14,0.75,1.4,Color(0.28,0.49,0.75)],
 "brute":[180,1.8,24,0.85,1.5,Color(0.48,0.22,0.45)]
}
var archetype: String="infected"
var hp: int=70
var boss: bool=false
var boss_name: String="WARDEN"
var boss_style: int=1
var max_hp: int=70
var room_center: Vector3=Vector3.ZERO
var confined: bool=false
var phase: int=1
var target: CharacterBody3D
var cooldown: float=0.0
var windup: float=0.0
var attack: String=""
var aim_direction: Vector3=Vector3.ZERO
var dead: bool=false
var mesh: MeshInstance3D
var label: Label3D
var material: StandardMaterial3D
var beam: MeshInstance3D
var attack_serial: int=0
func configure(kind: String,sector: int) -> void:
 archetype=kind if TYPES.has(kind) else "infected"
 hp=int(TYPES[archetype][0])+15*(sector-1)
func base_color() -> Color:
 return Color(0.65,0.24,0.22) if boss else TYPES[archetype][5]
func _ready() -> void:
 max_hp=hp
 var collider := CollisionShape3D.new()
 var shape := CapsuleShape3D.new()
 shape.radius=0.65 if boss or archetype=="brute" else 0.4
 shape.height=2.4 if boss else (2.1 if archetype=="brute" else 1.7)
 collider.shape=shape
 collider.position.y=shape.height/2.0
 add_child(collider)
 mesh=MeshInstance3D.new()
 var model := CapsuleMesh.new()
 model.radius=shape.radius
 model.height=shape.height
 mesh.mesh=model
 mesh.position.y=shape.height/2.0
 material=StandardMaterial3D.new()
 mesh.material_override=material
 add_child(mesh)
 paint(base_color())
 label=Label3D.new()
 label.position.y=shape.height+0.3
 label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
 label.font_size=36
 label.pixel_size=0.008
 add_child(label)
 beam=MeshInstance3D.new()
 add_child(beam)
 beam.visible=false
 update_label()
func update_label() -> void:
 if boss:
  phase=3 if hp<=max_hp*0.35 else (2 if hp<=max_hp*0.70 else 1)
  label.text="%s | Phase %d | %d HP" % [boss_name,phase,hp]
 else:
  label.text="%s | %d HP" % [archetype.to_upper(),hp]
func paint(color: Color) -> void:
 material.albedo_color=color
func hurt(amount: int) -> bool:
 if dead or amount<=0:
  return false
 hp=maxi(0,hp-amount)
 update_label()
 if hp==0:
  dead=true
  defeated.emit()
  queue_free()
 return true
func origin() -> Vector3:
 return global_position+Vector3.UP*0.85
func target_point() -> Vector3:
 return target.global_position+Vector3.UP*0.85
func target_inside() -> bool:
 return not confined or (absf(target.global_position.x-room_center.x)<6.2 and absf(target.global_position.z-room_center.z)<6.2)
func cast(direction: Vector3,range_value: float) -> Dictionary:
 var query := PhysicsRayQueryParameters3D.create(origin(),origin()+direction*range_value)
 query.exclude=[get_rid()]
 return get_world_3d().direct_space_state.intersect_ray(query)
func visible_target() -> bool:
 var offset := target_point()-origin()
 var hit := cast(offset.normalized(),offset.length()+0.1)
 return not hit.is_empty() and hit.collider==target
func begin_attack(kind: String,duration: float) -> void:
 attack=kind
 windup=duration
 aim_direction=(target_point()-origin()).normalized()
 paint(Color(0.55,0.25,1.0) if kind=="pulse" else Color(1.0,0.65,0.15))
 if kind=="shot":
  var hit := cast(aim_direction,13.0)
  var end: Vector3=hit.position if not hit.is_empty() else origin()+aim_direction*13.0
  var line:=ImmediateMesh.new()
  var line_mat:=StandardMaterial3D.new()
  line_mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
  line_mat.albedo_color=Color(1.0,0.32,0.12)
  line.surface_begin(Mesh.PRIMITIVE_LINES,line_mat)
  line.surface_add_vertex(to_local(origin()))
  line.surface_add_vertex(to_local(end))
  line.surface_end()
  beam.mesh=line
  beam.visible=true
func resolve_attack() -> void:
 attack_serial+=1
 if target_inside():
  if attack=="shot":
   var hit:=cast(aim_direction,13.0)
   if not hit.is_empty() and hit.collider==target:
    strike.emit(18 if boss else int(TYPES[archetype][2]))
  else:
   var reach:=4.8 if attack=="pulse" else (2.4 if boss or archetype=="brute" else 1.9)
   if global_position.distance_to(target.global_position)<reach and visible_target():
    strike.emit(20 if boss else int(TYPES[archetype][2]))
 attack=""
 beam.visible=false
 cooldown=(1.3-0.18*phase) if boss else float(TYPES[archetype][4])
 paint(base_color())
func steer(direction: Vector3,speed: float) -> void:
 direction.y=0
 direction=direction.normalized()
 if direction.is_zero_approx():
  return
 # Short local obstacle avoidance, not a global navigation mesh.
 if test_move(global_transform,direction*0.8):
  for side in [Vector3(-direction.z,0,direction.x),Vector3(direction.z,0,-direction.x)]:
   if not test_move(global_transform,side*0.9):
    direction=side
    break
 var next:=global_position+direction*0.5
 if confined and (absf(next.x-room_center.x)>5.9 or absf(next.z-room_center.z)>5.9):
  return
 velocity.x=direction.x*speed
 velocity.z=direction.z*speed
func _physics_process(delta: float) -> void:
 if dead or not is_instance_valid(target):
  return
 cooldown=maxf(0.0,cooldown-delta)
 var offset:=target.global_position-global_position
 var distance:=offset.length()
 var inside:=target_inside()
 var seen:=inside and distance<15.0 and visible_target()
 velocity=Vector3(0,velocity.y-9.8*delta,0)
 if windup>0:
  windup=maxf(0.0,windup-delta)
  if windup==0:
   resolve_attack()
 elif seen:
  var ranged:=archetype=="guard" or (boss and boss_style==2)
  var speed:=2.4+0.5*phase if boss else float(TYPES[archetype][1])
  if boss and boss_style!=2 and phase>=2 and cooldown==0 and distance<4.8:
   begin_attack("pulse",0.85 if phase==2 else 0.6)
  elif ranged and cooldown==0 and distance<12.5:
   begin_attack("shot",0.85 if boss else float(TYPES[archetype][3]))
  elif ranged and distance<3.2:
   steer(-offset,speed)
  elif distance>(7.0 if ranged else (1.9 if boss or archetype=="brute" else 1.5)):
   steer(offset,speed)
  elif not ranged and cooldown==0:
   begin_attack("melee",0.45 if boss else float(TYPES[archetype][3]))
 move_and_slide()
