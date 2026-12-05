extends CharacterBody3D
signal defeated
signal damaged(event: Dictionary)
signal strike(amount: int)
signal boss_phase_changed(phase_index: int)
const BossRules=preload("res://src/boss_rules.gd")
var boss_rules: BossRules
var objective_name: String=""
const FigureLocale=preload("res://src/ui_locale.gd")
const Figure=preload("res://src/enemy_figure.gd")
const Navigation=preload("res://src/room_navigation.gd")
const TYPES={
 "infected":[70,2.6,12,0.45,0.9,Color(0.65,0.24,0.22)],
 "runner":[45,4.0,8,0.32,0.75,Color(0.76,0.43,0.20)],
 "guard":[100,2.3,14,0.75,1.4,Color(0.28,0.49,0.75)],
 "brute":[280,1.8,24,0.85,1.5,Color(0.48,0.22,0.45)],
 "shooter":[80,2.1,18,0.95,1.65,Color(0.31,0.57,0.69)],
 "drone":[60,3.0,9,0.50,0.9,Color(0.48,0.67,0.72)],
 "carrier":[120,2.0,26,0.9,2.0,Color(0.58,0.61,0.23)],
 "support":[90,2.0,7,0.75,1.4,Color(0.25,0.68,0.42)],
 "phantom":[130,3.6,16,0.38,1.05,Color(0.52,0.46,0.76)],
 "mimic":[160,2.8,22,0.60,1.3,Color(0.47,0.43,0.34)]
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
var figure: Figure
var mesh: MeshInstance3D
var label: Label3D
var material: StandardMaterial3D
var beam: MeshInstance3D
var attack_serial: int=0
var navigation: Navigation
var waypoints: Array[Vector3]=[]
var repath: float=0
var memory: float=0
var vision_range: float=15.0
var last_seen: Vector3=Vector3.ZERO
var ai_state: String="idle"
var elite: String=""
var elite_shield: int=0
var regen_clock: float=0
var stun_left: float=0
var slow_left: float=0
var burn_left: float=0
var burn_clock: float=0
var burn_damage: int=0
var reveal_left: float=0
var support_clock: float=0
func set_elite(kind: String) -> void:
 elite=kind
 if elite=="shielded":
  elite_shield=40
 if elite=="armored":
  hp+=30
func apply_status(kind: String,duration: float,power: int=0) -> void:
 match kind:
  "stun":
   stun_left=maxf(stun_left,duration)
   attack=""
   windup=0
   beam.visible=false
  "slow": slow_left=maxf(slow_left,duration)
  "burn":
   if burn_left<=0:
    burn_damage=0
    burn_clock=0
   burn_left=maxf(burn_left,duration)
   burn_damage=maxi(burn_damage,power)
  "reveal": reveal_left=maxf(reveal_left,duration)
 if is_instance_valid(label):
  update_label()
func is_ranged() -> bool:
 if boss and boss_rules!=null:
  return boss_style==3
 return archetype in ["guard","shooter","drone","support"] or (boss and boss_style==2)
func heal_ally() -> void:
 for node in get_parent().get_children():
  if node is CharacterBody3D and node.get_script()==get_script() and node!=self and not node.dead and node.confined==confined and node.room_center==room_center and global_position.distance_to(node.global_position)<4.0:
   var dest: Vector3=node.global_position+Vector3.UP*0.85
   var hit:=cast((dest-origin()).normalized(),origin().distance_to(dest)+0.1)
   if not hit.is_empty() and hit.collider==node:
    node.hp=mini(node.max_hp,node.hp+8)
    node.update_label()
func configure(kind: String,sector: int) -> void:
 archetype=kind if TYPES.has(kind) else "infected"
 hp=int(TYPES[archetype][0])+15*(sector-1)
func base_color() -> Color:
 if not objective_name.is_empty(): return Color(0.32,0.64,0.72)
 if boss and boss_rules!=null:
  return Color(0.25,0.57,0.78) if boss_rules.objectives>0 else [Color(0.65,0.24,0.22),Color(0.35,0.57,0.26),Color(0.54,0.34,0.76)][boss_style-1]
 return Color(0.65,0.24,0.22) if boss else TYPES[archetype][5]
func _ready() -> void:
 max_hp=hp
 var collider := CollisionShape3D.new()
 var shape := CapsuleShape3D.new()
 shape.radius=0.65 if boss or archetype=="brute" else 0.4
 shape.height=2.4 if boss else (2.1 if archetype=="brute" else (1.1 if archetype=="drone" else 1.7))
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
 # Same spawn roster and capsule; keep bosses and practice targets unchanged.
 if not boss and objective_name.is_empty() and archetype in ["infected","brute"]:
  figure=Figure.new()
  figure.mount(self,shape.height,archetype=="brute")
  mesh.hide()
 paint(base_color())
 label=Label3D.new()
 label.position.y=shape.height+0.3
 label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
 label.font_size=30
 label.pixel_size=0.005
 add_child(label)
 beam=MeshInstance3D.new()
 add_child(beam)
 beam.visible=false
 update_label()
func update_label() -> void:
 if boss:
  phase=boss_rules.phase if boss_rules!=null else (3 if hp<=max_hp*0.35 else (2 if hp<=max_hp*0.70 else 1))
  label.text="%s | Phase %d | %d HP" % [boss_name,phase,hp]
  if boss_rules!=null and boss_rules.objectives>0: label.text+="\nSHIELDED / "+boss_rules.instructions()
 elif not objective_name.is_empty():
  label.text="%s | %d HP"%[objective_name,hp]
 else:
  var display:=archetype.to_upper()
  if is_instance_valid(figure):
   display=FigureLocale.message(TranslationServer.get_locale(),"SUMPKEEPER" if figure.keeper else "ARCHIVIST")
  label.text="%s%s | %d HP%s" % [display,(" / "+elite.to_upper()) if not elite.is_empty() else "",hp,(" +%d shield"%elite_shield) if elite_shield>0 else ""]
 var flags: Array[String]=[]
 if stun_left>0: flags.append("STUN")
 if slow_left>0: flags.append("SLOW")
 if burn_left>0: flags.append("BURN")
 if reveal_left>0: flags.append("SCAN")
 if not flags.is_empty():
  label.text+="\n"+" / ".join(flags)
func paint(color: Color) -> void:
 material.albedo_color=color
 if is_instance_valid(figure):
  var factor:=0.0 if color==base_color() else (0.66 if windup>0.0 else 0.39)
  figure.set_signal(color,factor)
func hurt(amount: int,source: Dictionary={}) -> bool:
 if dead or amount<=0:
  return false
 if boss_rules!=null:
  amount=boss_rules.limit_damage(hp,amount)
  if amount<=0: return false
 if elite=="armored":
  amount=maxi(1,roundi(amount*0.8))
 var absorbed:=mini(elite_shield,amount)
 elite_shield-=absorbed
 var hp_before:=hp
 hp=maxi(0,hp-(amount-absorbed))
 var changed: bool=boss_rules!=null and boss_rules.advance(hp)
 update_label()
 if hp==0:
  dead=true
 var event:=source.duplicate(true)
 event["amount"]=hp_before-hp+absorbed
 event["lethal"]=dead
 event["enemy"]=archetype
 event["boss"]=boss
 event["boss_id"]=["warden","overseer","null_guard"][clampi(boss_style-1,0,2)] if boss else ""
 event["elite"]=elite
 event["objective"]=not objective_name.is_empty()
 damaged.emit(event)
 if changed:
  attack=""
  windup=0
  beam.visible=false
  cooldown=1.1
  boss_phase_changed.emit(phase)
 if dead:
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
func smoke_blocks(a: Vector3,b: Vector3) -> bool:
 for cloud in get_tree().get_nodes_in_group("smoke_cloud"):
  if cloud.get_parent()==get_parent() and cloud.blocks(a,b):
   return true
 return false
func visible_target() -> bool:
 if smoke_blocks(origin(),target_point()):
  return false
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
   if not hit.is_empty() and hit.collider==target and not smoke_blocks(origin(),target_point()):
    strike.emit(18 if boss else int(TYPES[archetype][2]))
  else:
   var reach:=4.8 if attack=="pulse" else (3.4 if attack=="burst" else (2.4 if boss or archetype=="brute" else 1.9))
   if global_position.distance_to(target.global_position)<reach and visible_target():
    strike.emit(20 if boss else int(TYPES[archetype][2]))
 attack=""
 beam.visible=false
 cooldown=((1.3-0.18*phase) if boss else float(TYPES[archetype][4]))*(0.7 if elite=="frenzied" else 1.0)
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
func pursue(destination: Vector3,speed: float,delta: float) -> void:
 if navigation==null:
  steer(destination-global_position,speed)
  return
 repath-=delta
 if repath<=0:
  waypoints=navigation.route(global_position,destination)
  repath=0.45
 while not waypoints.is_empty() and Vector2(waypoints[0].x-global_position.x,waypoints[0].z-global_position.z).length()<0.45:
  waypoints.pop_front()
 if not waypoints.is_empty():
  steer(waypoints[0]-global_position,speed)
 else:
  steer(destination-global_position,speed)
func _physics_process(delta: float) -> void:
 if dead or not is_instance_valid(target):
  return
 cooldown=maxf(0.0,cooldown-delta)
 var previous_flags: int=int(stun_left>0)+2*int(slow_left>0)+4*int(burn_left>0)+8*int(reveal_left>0)
 stun_left=maxf(0.0,stun_left-delta)
 slow_left=maxf(0.0,slow_left-delta)
 reveal_left=maxf(0.0,reveal_left-delta)
 label.no_depth_test=reveal_left>0
 label.modulate=Color(0.35,1.0,0.85) if reveal_left>0 else Color.WHITE
 if burn_left>0:
  burn_left=maxf(0.0,burn_left-delta)
  burn_clock+=delta
  if burn_clock>=0.5:
   burn_clock-=0.5
   hurt(burn_damage,{"source":"burn"})
   if dead:
    return
 else:
  burn_clock=0
  burn_damage=0
 var flags: int=int(stun_left>0)+2*int(slow_left>0)+4*int(burn_left>0)+8*int(reveal_left>0)
 if flags!=previous_flags:
  update_label()
 if elite=="regenerating":
  regen_clock+=delta
  if regen_clock>=2.0:
   regen_clock=0
   hp=mini(max_hp,hp+4)
   update_label()
 if not objective_name.is_empty():
  return
 if archetype=="support":
  support_clock-=delta
  if support_clock<=0:
   support_clock=2.5
   heal_ally()
 var offset:=target.global_position-global_position
 var distance:=offset.length()
 var inside:=target_inside()
 var seen:=inside and distance<vision_range and visible_target()
 if seen:
  memory=5.0
  last_seen=target.global_position
 else:
  memory=maxf(0.0,memory-delta)
 velocity=Vector3(0,velocity.y-9.8*delta,0)
 if stun_left>0:
  paint(Color(0.45,0.72,0.95))
  ai_state="stunned"
  move_and_slide()
  return
 if windup<=0:
  paint(Color(0.9,0.36,0.12) if burn_left>0 else (Color(0.35,0.65,0.87) if slow_left>0 else base_color()))
 var speed: float=(2.4+0.5*phase if boss else float(TYPES[archetype][1]))*(1.3 if elite=="swift" else 1.0)*(0.5 if slow_left>0 else 1.0)
 if not inside:
  memory=0
  ai_state="return"
  if confined and global_position.distance_to(room_center)>1.5:
   pursue(room_center,speed,delta)
  windup=0
  attack=""
  beam.visible=false
  paint(base_color())
 elif windup>0:
  ai_state="attack"
  windup=maxf(0.0,windup-delta)
  if windup==0:
   resolve_attack()
 elif seen:
  ai_state="engaged"
  var ranged:=is_ranged()
  if boss and boss_rules!=null and boss_rules.objectives>0:
   ai_state="shielded"
  elif boss and not ranged and phase>=2 and cooldown==0 and distance<4.8:
   begin_attack("pulse",0.85 if phase==2 else 0.6)
  elif archetype=="carrier" and cooldown==0 and distance<3.4:
   begin_attack("burst",0.9)
  elif ranged and cooldown==0 and distance<12.5:
   begin_attack("shot",(0.65 if phase==3 else 0.9) if boss else float(TYPES[archetype][3]))
  elif ranged and distance<3.2:
   steer(-offset,speed)
  elif distance>(7.0 if ranged else (1.9 if boss or archetype=="brute" else 1.5)):
   pursue(target.global_position,speed,delta)
  elif not ranged and cooldown==0:
   begin_attack("melee",0.45 if boss else float(TYPES[archetype][3]))
 elif memory>0:
  ai_state="search"
  pursue(last_seen,speed,delta)
 else:
  ai_state="idle"
 move_and_slide()
