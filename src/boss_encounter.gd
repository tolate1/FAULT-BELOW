extends Node3D
const Enemy=preload("res://src/enemy.gd")
signal auxiliary_spawned(foe: Enemy)
signal auxiliary_defeated(foe: Enemy)
signal damage(amount: int)
signal interlock_changed()
var shield_ring: MeshInstance3D
var exposed_core: MeshInstance3D
var boss: Enemy
var player: CharacterBody3D
var style: int=1
var center: Vector3
var minions: Array[Enemy]=[]
var pending_objectives: Array[int]=[]
var occupied_spawns: Array[Vector3]=[]
var zones: Array[MeshInstance3D]=[]
var zone_centers: Array[Vector3]=[]
var zone_radius: float=1.7
var timer: float=2.8
var pattern_scale: float=1.0
var warning: float=0
var active: float=0
var pulse_clock: float=0
var teleport_to: Vector3
var has_destination: bool=false
var destination_mark: MeshInstance3D
var cycle: int=0
var stopped: bool=false
func setup(foe: Enemy,target: CharacterBody3D,origin: Vector3,kind: int) -> void:
 boss=foe
 player=target
 center=origin
 style=kind
 boss.boss_phase_changed.connect(phase_changed)
 boss.defeated.connect(stop)
func add_guardian_cues() -> void:
 var ring:=TorusMesh.new()
 ring.inner_radius=0.65
 ring.outer_radius=0.73
 shield_ring=guardian_marker(ring,Vector3(0,0.95,0),Color(0.23,0.68,0.94))
 var core:=SphereMesh.new()
 core.radius=0.16
 core.height=0.32
 exposed_core=guardian_marker(core,Vector3(0,1.16,0.36),Color(0.96,0.68,0.25))
 refresh_guardian_cues()

func guardian_marker(mesh: PrimitiveMesh,at: Vector3,color: Color) -> MeshInstance3D:
 var marker:=MeshInstance3D.new()
 marker.mesh=mesh
 var material:=StandardMaterial3D.new()
 material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 material.albedo_color=color
 marker.material_override=material
 boss.add_child(marker)
 marker.position=at
 return marker

func refresh_guardian_cues() -> void:
 if not is_instance_valid(shield_ring):
  return
 shield_ring.visible=not stopped and boss.boss_rules.objectives>0
 exposed_core.visible=not stopped and boss.boss_rules.phase==3

func valid_spawn(pos: Vector3,radius: float=0.65) -> bool:
 if pos.distance_to(player.global_position)<1.9 or pos.distance_to(boss.global_position)<1.6:
  return false
 var query:=PhysicsShapeQueryParameters3D.new()
 var shape:=CapsuleShape3D.new()
 shape.radius=radius
 shape.height=2.4
 query.shape=shape
 query.transform=Transform3D(Basis.IDENTITY,pos+Vector3.UP*1.3)
 return get_world_3d().direct_space_state.intersect_shape(query,1).is_empty()
func slots() -> Array[Vector3]:
 return [Vector3(-4.3,0.1,-4.3),Vector3(4.3,0.1,4.3),Vector3(-4.3,0.1,4.3),Vector3(4.3,0.1,-4.3),Vector3(-4.8,0.1,2),Vector3(4.8,0.1,-2),Vector3(-2,0.1,-2),Vector3(2,0.1,2),Vector3(2,0.1,-2),Vector3(-2,0.1,2),Vector3(-4.9,0.1,0),Vector3(4.9,0.1,0)]
func spawn_objectives() -> void:
 pending_objectives.clear()
 occupied_spawns.clear()
 for i in range(boss.boss_rules.OBJECTIVES[style-1]):
  pending_objectives.append(i)
 try_pending_spawns()
func try_pending_spawns() -> void:
 if pending_objectives.is_empty() or stopped: return
 var positions:=slots()
 for i in pending_objectives.duplicate():
  var chosen:=Vector3.ZERO
  var found:=false
  for attempt in range(positions.size()):
   var candidate:=center+positions[(i+attempt)%positions.size()]
   if not valid_spawn(candidate): continue
   var clear:=true
   for reserved in occupied_spawns:
    if reserved.distance_to(candidate)<1.5:
     clear=false
     break
   if clear:
    chosen=candidate
    found=true
    break
  if not found: continue
  var foe:=Enemy.new()
  foe.target=player
  foe.confined=true
  foe.room_center=center
  foe.navigation=boss.navigation
  var objective: bool=style==3 or (style==1 and i<2)
  foe.configure("drone" if style==1 or objective else "runner",style)
  if objective:
   foe.objective_name="POWER GENERATOR" if style==1 else "SPATIAL ANCHOR"
   foe.hp=55 if style==1 else 70
  get_parent().add_child(foe)
  foe.global_position=chosen
  foe.set_meta("boss_spawn_slot",i)
  occupied_spawns.append(chosen)
  pending_objectives.erase(i)
  minions.append(foe)
  foe.defeated.connect(objective_defeated.bind(i,foe))
  auxiliary_spawned.emit(foe)
func objective_defeated(index: int,foe: Enemy) -> void:
 if stopped or not is_instance_valid(boss) or not boss.boss_rules.complete_objective(index): return
 boss.update_label()
 refresh_guardian_cues()
 interlock_changed.emit()
 auxiliary_defeated.emit(foe)
func phase_changed(index: int) -> void:
 if stopped: return
 clear_pattern()
 timer=1.5
 if index==2: spawn_objectives()
 refresh_guardian_cues()
 interlock_changed.emit()
func mark(pos: Vector3,radius: float,color: Color) -> MeshInstance3D:
 var mesh:=MeshInstance3D.new()
 var cylinder:=CylinderMesh.new()
 cylinder.top_radius=radius
 cylinder.bottom_radius=radius
 cylinder.height=0.025
 cylinder.radial_segments=32
 mesh.mesh=cylinder
 var mat:=StandardMaterial3D.new()
 mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 mat.albedo_color=color
 mesh.material_override=mat
 add_child(mesh)
 mesh.global_position=Vector3(pos.x,center.y+0.035,pos.z)
 return mesh
func clear_pattern() -> void:
 for zone in zones:
  if is_instance_valid(zone): zone.queue_free()
 zones.clear()
 zone_centers.clear()
 if is_instance_valid(destination_mark): destination_mark.queue_free()
 destination_mark=null
 warning=0
 active=0
 has_destination=false
func inside() -> bool:
 return is_instance_valid(player) and absf(player.global_position.x-center.x)<6.2 and absf(player.global_position.z-center.z)<6.2
func start_pattern() -> void:
 clear_pattern()
 if stopped or not inside(): return
 cycle+=1
 var relative:=player.global_position-center
 relative.x=clampf(relative.x,-4.4,4.4)
 relative.z=clampf(relative.z,-4.4,4.4)
 var focus:=center+Vector3(relative.x,0,relative.z)
 zone_radius=1.9 if style==2 else 1.55
 zone_centers.append(focus)
 if boss.phase>=3:
  var offset:=Vector3(2.6,0,0) if cycle%2==0 else Vector3(0,0,2.6)
  var second:=focus+offset
  second.x=clampf(second.x,center.x-4.4,center.x+4.4)
  second.z=clampf(second.z,center.z-4.4,center.z+4.4)
  if second.distance_to(focus)>0.9: zone_centers.append(second)
 for p in zone_centers:
  zones.append(mark(p,zone_radius,Color(1.0,0.65,0.12,0.44)))
 if style==3:
  var choices:=slots()
  for i in range(choices.size()):
   var candidate:=center+choices[(cycle+i)%choices.size()]
   if valid_spawn(candidate):
    teleport_to=candidate
    has_destination=true
    destination_mark=mark(candidate,0.75,Color(0.35,0.82,1.0,0.65))
    break
 warning=1.35 if boss.phase<3 else 1.05
func in_zone(pos: Vector3) -> bool:
 for p in zone_centers:
  if Vector2(p.x-pos.x,p.z-pos.z).length()<=zone_radius: return true
 return false
func resolve_pattern() -> void:
 warning=0
 if stopped or not inside():
  clear_pattern()
  return
 if has_destination and valid_spawn(teleport_to):
  boss.global_position=teleport_to
  boss.velocity=Vector3.ZERO
  boss.waypoints.clear()
  boss.repath=0
  boss.windup=0
  boss.attack=""
  boss.beam.visible=false
  boss.cooldown=0.75
 if is_instance_valid(destination_mark): destination_mark.queue_free()
 destination_mark=null
 has_destination=false
 for zone in zones:
  zone.material_override.albedo_color=Color(0.79,0.21,0.16,0.52) if style==2 else Color(0.72,0.28,0.96,0.58)
 active=3.0 if style==2 else 0.45
 pulse_clock=0
 if in_zone(player.global_position):
  damage.emit(12 if style==2 else 22)
func tick(delta: float) -> void:
 if stopped or not is_instance_valid(boss) or boss.dead: return
 if not inside():
  clear_pattern()
  timer=1.5
  return
 try_pending_spawns()
 if style==1 or (style==2 and boss.phase<2): return
 if warning>0:
  warning=maxf(0,warning-delta)
  if warning<=0: resolve_pattern()
  return
 if active>0:
  active=maxf(0,active-delta)
  if style==2:
   pulse_clock+=delta
   if pulse_clock>=1.0 and active>0:
    pulse_clock-=1.0
    if in_zone(player.global_position): damage.emit(12)
  if active<=0:
   clear_pattern()
   timer=(2.0 if boss.phase<3 else 1.3)*pattern_scale
  return
 timer=maxf(0,timer-delta)
 if timer<=0: start_pattern()
func description() -> String:
 if stopped or not is_instance_valid(boss): return ""
 var hint:=boss.boss_rules.instructions()
 if warning>0: hint+=" | MOVE OUT OF MARKED ZONES %.1fs"%warning
 elif active>0 and style==2: hint+=" | Growth active %.1fs"%active
 return "%s / PHASE %d / %s"%[boss.boss_name,boss.phase,hint]
func stop() -> void:
 stopped=true
 refresh_guardian_cues()
 pending_objectives.clear()
 clear_pattern()
 for foe in minions:
  if is_instance_valid(foe) and not foe.dead:
   foe.dead=true
   foe.queue_free()
