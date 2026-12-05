extends SceneTree
## Input-driven QA of the real game scene. Only camera heading uses direct
## orientation; movement, damage, inventory, progression and saves use game input.
const Enemy=preload("res://src/enemy.gd")
const CP=preload("res://src/checkpoint.gd")
var scene: Node
var seed_value:=121
var failed:=false
var move_actions:=["forward","back","left","right"]
func _initialize() -> void:
 call_deferred("run_route")
func check(ok: bool,stage: String) -> bool:
 if not ok:
  failed=true
  push_error("ROUTE FAIL: "+stage)
  quit(1)
 return ok
func ticks(n: int=1) -> void:
 for i in range(n): await physics_frame
func tap(action: String) -> void:
 Input.action_press(action)
 await ticks(2)
 Input.action_release(action)
 await ticks(1)
func click(button: Button) -> bool:
 if not is_instance_valid(button) or button.disabled or not button.is_visible_in_tree():
  print("ROUTE UI button not usable: ",button," onboarding complete=",scene.first_launch_complete)
  return false
 for pressed in [true,false]:
  var ev:=InputEventMouseButton.new()
  ev.button_index=MOUSE_BUTTON_LEFT
  ev.position=button.get_global_rect().get_center()
  ev.global_position=ev.position
  ev.pressed=pressed
  root.push_input(ev,true)
  await process_frame
 for i in range(3): await process_frame
 await ticks(3)
 return true
func named(id: String) -> Button:
 return scene.ui.find_child(id,true,false) as Button
func label_button(id: String) -> Button:
 for button in scene.ui.find_children("*","Button",true,false):
  if button.text==scene.loc(id) and button.is_visible_in_tree(): return button
 return null
func pause_key() -> void:
 for pressed in [true,false]:
  var event:=InputEventKey.new()
  event.keycode=KEY_ESCAPE
  event.physical_keycode=KEY_ESCAPE
  event.pressed=pressed
  root.push_input(event,true)
  await process_frame
func flat(p: Vector3) -> Vector3:
 return Vector3(p.x,0,p.z)
func point_at(p: Vector3) -> void:
 var d: Vector3=p-scene.player.camera.global_position
 scene.player.rotation.y=atan2(-d.x,-d.z)
 scene.player.pitch=clampf(atan2(d.y,flat(d).length())-scene.player.recoil_offset,-1.48,1.48)
 scene.player.camera.rotation.x=scene.player.pitch+scene.player.recoil_offset
func stop() -> void:
 for action in move_actions: Input.action_release(action)
func move_vector(d: Vector3) -> void:
 var local: Vector3=scene.player.global_transform.basis.inverse()*flat(d).normalized()
 var values: Array[float]=[-local.z,local.z,-local.x,local.x]
 for i in range(move_actions.size()):
  if values[i]>0.28: Input.action_press(move_actions[i],values[i])
  else: Input.action_release(move_actions[i])
func clear_segment(from: Vector3,to: Vector3) -> bool:
 var start:=flat(from)+Vector3.UP*0.12
 return not scene.player.test_move(Transform3D(Basis.IDENTITY,start),flat(to-from),null,0.001)
func grid(p: Vector3) -> Vector2i:
 return Vector2i(roundi(p.x*2.0),roundi(p.z*2.0))
func world_at(g: Vector2i) -> Vector3:
 return Vector3(g.x*0.5,0,g.y*0.5)
func route(start: Vector3, goal: Vector3) -> Array[Vector3]:
 var a:=grid(start)
 var b:=grid(goal)
 var min_cell:=Vector2i(mini(a.x,b.x)-18,mini(a.y,b.y)-18)
 var max_cell:=Vector2i(maxi(a.x,b.x)+18,maxi(a.y,b.y)+18)
 var parents: Dictionary={}
 var queue: Array[Vector2i]=[]
 for delta in [Vector2i.ZERO,Vector2i.UP,Vector2i.DOWN,Vector2i.LEFT,Vector2i.RIGHT]:
  var first: Vector2i=a+delta
  if clear_segment(start,world_at(first)):
   queue.append(first)
   parents[first]=first
 var found:=false
 var last:=b
 var next_idx:=0
 while next_idx<queue.size() and next_idx<5500:
  var here:=queue[next_idx]
  next_idx+=1
  var pos:=world_at(here)
  if pos.distance_to(flat(goal))<=0.8 and clear_segment(pos,goal):
   last=here
   found=true
   break
  for direction in [Vector2i.UP,Vector2i.DOWN,Vector2i.LEFT,Vector2i.RIGHT]:
   var next: Vector2i=here+direction
   if next.x<min_cell.x or next.x>max_cell.x or next.y<min_cell.y or next.y>max_cell.y or parents.has(next): continue
   if not clear_segment(pos,world_at(next)): continue
   parents[next]=here
   queue.append(next)
 var result: Array[Vector3]=[]
 if not found: return result
 result.append(flat(goal))
 while true:
  result.push_front(world_at(last))
  if parents[last]==last: break
  last=parents[last]
 return result
func walk(goal: Vector3, radius: float=0.24) -> bool:
 var goal_flat:=flat(goal)
 var path: Array[Vector3]=[]
 for frame in range(780):
  if scene.ended: break
  var pos: Vector3=scene.player.global_position
  if flat(pos).distance_to(goal_flat)<radius:
   stop()
   await ticks(4)
   return true
  if frame%30==0:
   if clear_segment(pos,goal_flat): path=[goal_flat]
   else: path=route(pos,goal_flat)
   if path.is_empty(): break
  while path.size()>1 and (flat(pos).distance_to(path[0])<0.24 or clear_segment(pos,path[1])):
   path.pop_front()
  var target: Vector3=path.front()
  var d:=flat(target-pos)
  if d.length()>0.01:
   point_at(target+Vector3.UP*1.6)
   move_vector(d)
  await ticks()
 stop()
 print("WALK BLOCKED ",scene.player.global_position," -> ",goal)
 return false
func approach(station: Node3D, stand: Vector3) -> bool:
 if not is_instance_valid(station): return false
 var focus: Vector3=station.global_position+Vector3.UP*(0.85 if station.global_position.y<0.2 else 0.0)
 var now: Vector3=scene.player.global_position
 var choices: Array[Vector3]=[stand]
 for distance in [1.35,1.7,2.0]:
  for direction in range(16):
   var heading:=TAU*direction/16.0
   choices.append(flat(station.global_position)+Vector3(cos(heading),0,sin(heading))*distance)
 choices.sort_custom(func(l: Vector3,r: Vector3) -> bool: return distance_flat(now,l)<distance_flat(now,r))
 for option in choices:
  var q:=PhysicsRayQueryParameters3D.create(flat(option)+Vector3.UP*1.6,focus)
  q.exclude=[scene.player.get_rid()]
  var seen: Dictionary=scene.player.get_world_3d().direct_space_state.intersect_ray(q)
  if seen.get("collider")!=station: continue
  if not clear_segment(now,option) and route(now,option).is_empty(): continue
  if not await walk(option): continue
  point_at(focus)
  await ticks(3)
  if scene.ray(2.5).get("collider")==station: return true
 print("STATION unavailable stage=",station.get_meta("stage",0)," at ",scene.player.global_position)
 return false
func station(stage: int) -> Node3D:
 for item in scene.stations:
  if item.get_meta("stage",999)==stage: return item
 return null
func enemies(room: int) -> Array[Enemy]:
 var found: Array[Enemy]=[]
 for node in scene.world.get_children():
  if node is Enemy and not node.dead and node.room_center==scene.layout.center(room): found.append(node)
 return found
func invulnerable(e: Enemy) -> bool:
 return e.boss_rules!=null and e.boss_rules.objectives>0
func target_pos(e: Enemy) -> Vector3:
 return e.global_position+Vector3.UP*(1.16 if e.boss else (0.55 if e.archetype=="drone" else 0.92))
func line_hits(e: Enemy) -> bool:
 point_at(target_pos(e))
 return scene.ray(80.0).get("collider")==e
func combat_log(stage: String) -> void:
 print("ROUTE ",stage," room=",scene.current_room," hp=",scene.hp," armor=",scene.armor," ammo=",scene.weapon.magazine,"+",scene.weapon.reserve," shots=",scene.shots_fired," hits=",scene.shots_hit," CR=",scene.run_state.credits)
func find_vantage(e: Enemy,center: Vector3,player_at: Vector3,is_loop: bool) -> Array[Vector3]:
 var options: Array[Vector3]=[]
 var fork: bool=is_loop and scene.layout.footprint_style(2)=="fork"
 var columns: Array=[-4.75,-4.0,-2.7,-0.75,0.0,2.5,4.05,4.8,5.35] if fork else ([-4.25,0.0,4.2] if is_loop else [-4.8,-2.4,0.0,2.4,4.8])
 var rows: Array=[-5.7,-4.75,-3.9,-2.2,-0.8,0.0,0.8,1.8,3.2,4.55,5.45,6.1] if fork else [-5.65,-2.4,1.3,4.35,5.6]
 for x in columns:
  for z in rows:
   var candidate:=center+Vector3(x,0,z)
   var distance:=distance_flat(candidate,e.global_position)
   if distance<(1.45 if fork else 3.0) or distance>10.9 or candidate.distance_to(player_at)<0.6: continue
   if is_loop and scene.layout.room_at(candidate)!=2: continue
   var query:=PhysicsRayQueryParameters3D.create(candidate+Vector3.UP*1.6,target_pos(e))
   query.exclude=[scene.player.get_rid()]
   var hit: Dictionary=scene.player.get_world_3d().direct_space_state.intersect_ray(query)
   if hit.get("collider")==e: options.append(candidate)
 options.sort_custom(func(l: Vector3,r: Vector3) -> bool: return l.distance_squared_to(player_at)<r.distance_squared_to(player_at))
 for p in options:
  if clear_segment(player_at,p):
   var direct: Array[Vector3]=[p]
   return direct
  var path:=route(player_at,p)
  if not path.is_empty(): return path
 return []

func fight(room: int) -> bool:
 var center: Vector3=scene.layout.center(room)
 var probes: Array[Vector3]=[Vector3.RIGHT,Vector3.LEFT,Vector3.FORWARD,Vector3.BACK,Vector3(1,0,1).normalized(),Vector3(-1,0,1).normalized(),Vector3(1,0,-1).normalized(),Vector3(-1,0,-1).normalized()]
 var target: Enemy
 var movement:=Vector3.ZERO
 var phases: Array[int]=[]
 var path: Array[Vector3]=[]
 var obscured:=0
 var is_loop: bool=scene.layout.footprint_style(room) in ["loop","fork"]
 for frame in range(3900):
  if scene.ended: break
  if scene.cleared.has(room):
   stop()
   Input.action_release("aim")
   await ticks(5)
   combat_log("cleared "+str(room))
   if room==3:
    print("ROUTE guardian phases=",phases)
    if phases!=[1,2,3]: return false
   return true
  var position: Vector3=scene.player.global_position
  var foes:=enemies(room)
  if room==3:
   for e in foes:
    if e.boss and not phases.has(e.phase): phases.append(e.phase)
  foes.sort_custom(func(l: Enemy,r: Enemy) -> bool: return l.global_position.distance_squared_to(position)<r.global_position.distance_squared_to(position))
  target=null
  for e in foes:
   if not invulnerable(e) and line_hits(e):
    target=e
    break
  if target==null:
   obscured+=1
   for e in foes:
    if not invulnerable(e):
     target=e
     break
  else:
   obscured=0
   path.clear()
  if (is_loop or room==3) and is_instance_valid(target) and obscured>=20 and (path.is_empty() and obscured%20==0 or obscured%90==0):
   path=find_vantage(target,center,position,is_loop)
   if path.is_empty() and is_loop:
    for e in foes:
     if e==target or invulnerable(e): continue
     path=find_vantage(e,center,position,is_loop)
     if not path.is_empty(): break
  var danger: Enemy=foes.front() if not foes.is_empty() else null
  var hazard_points: Array[Vector3]=[]
  if room==3 and is_instance_valid(scene.boss_encounter):
   hazard_points.assign(scene.boss_encounter.zone_centers)
  if frame%8==0:
   var best: float=-INF
   for trial in probes+[Vector3.ZERO]:
    var next: Vector3=position+trial*0.95
    if not clear_segment(position,next): continue
    if absf(next.x-center.x)>6.6 or absf(next.z-center.z)>6.6: continue
    var s:=0.0
    if is_instance_valid(danger):
     var distance: float=distance_flat(next,danger.global_position)
     s-=maxf(0,4.5-distance)*6.0
    for hazard in hazard_points:
     s-=maxf(0,2.55-distance_flat(next,hazard))*12.0
    if is_instance_valid(target):
     var d: float=distance_flat(next,target.global_position)
     s-=maxf(0,d-9.0)
     var q:=PhysicsRayQueryParameters3D.create(flat(next)+Vector3.UP*1.6,target_pos(target))
     q.exclude=[scene.player.get_rid()]
     var hit: Dictionary=scene.player.get_world_3d().direct_space_state.intersect_ray(q)
     if hit.get("collider")==target: s+=3.0
     else: s-=0.30*d
    s+=0.22*Vector3(trial).dot(movement)
    if s>best:
     best=s
     movement=trial
  if is_instance_valid(target): point_at(target_pos(target))
  elif is_instance_valid(danger): point_at(target_pos(danger))
  while not path.is_empty() and distance_flat(position,path[0])<0.24:
   path.pop_front()
  if not path.is_empty():
   while path.size()>1 and clear_segment(position,path[1]): path.pop_front()
   move_vector(path.front()-position)
  else:
   move_vector(movement)
  if scene.weapon.magazine==0 and scene.weapon.reload_left<=0.0 and scene.weapon.reserve>0:
   Input.action_press("reload")
  else: Input.action_release("reload")
  if scene.hp<=65 and scene.ability.cooldown<=0:
   Input.action_press("ability")
  else: Input.action_release("ability")
  if is_instance_valid(target) and line_hits(target) and scene.weapon.can_fire() and not Input.is_action_pressed("fire"):
   Input.action_press("fire")
  else: Input.action_release("fire")
  await ticks()
 stop()
 for action in ["fire","aim","reload","ability"]: Input.action_release(action)
 combat_log("fight stopped "+str(room))
 for e in enemies(room): print("ALIVE ",e.archetype," ",e.hp," phase=",e.phase," at ",e.global_position)
 return false
func distance_flat(a: Vector3,b: Vector3) -> float:
 return flat(a-b).length()
func cross(from: int,to: int, inside: float=4.2) -> bool:
 var source: Vector3=scene.layout.center(from)
 var destination: Vector3=scene.layout.center(to)
 var d: Vector3=(destination-source).normalized()
 if not await walk(source+d*5.3): return false
 if not await walk((source+destination)*0.5): return false
 if scene.layout.footprint_style(to)=="fork":
  var to_half: Vector2=scene.layout.module(to).half
  inside=(to_half.x if absf(d.x)>0.5 else to_half.y)-1.0
 return await walk(destination-d*inside)
func check_loop_walk() -> bool:
 var c: Vector3=scene.layout.center(2)
 var waypoints: Array[Vector3]=[
  Vector3(0,0,5.55), Vector3(-4.15,0,4.05), Vector3(-4.2,0,-1.7), Vector3(-4.05,0,-5.65),
  Vector3(0,0,-5.5), Vector3(4.05,0,-5.6), Vector3(4.15,0,-0.75), Vector3(4.02,0,3.8),
  Vector3(3.92,0,5.08), Vector3(5.55,0,5.1), Vector3(3.75,0,5.08), Vector3(0,0,5.55)]
 for i in range(waypoints.size()):
  var waypoint: Vector3=c+waypoints[i]
  var position: Vector3=scene.player.global_position
  if i>0 and not clear_segment(position,waypoint):
   print("ROUTE branch blocked step=",i," from ",position-c," to ",waypoints[i])
   return false
  if not await walk(waypoint): return false
  if scene.layout.room_at(scene.player.global_position)!=2: return false
 print("ROUTE loop entered both corridors and side pocket, then returned to first split")
 return true

func check_fork_walk() -> bool:
 var c: Vector3=scene.layout.center(2)
 var waypoints: Array[Vector3]=[
  Vector3(0,0,5.25),Vector3(-4.15,0,5.2),Vector3(-4.15,0,0),
  Vector3(-1.85,0,0),Vector3(-4.15,0,0),Vector3(-4.15,0,-4.7),
  Vector3(0,0,-4.7),Vector3(4.5,0,-4.7),Vector3(4.5,0,1.4),
  Vector3(4.8,0,4.7),Vector3(5.2,0,5.3),Vector3(4.8,0,4.7),
  Vector3(4.5,0,1.4),Vector3(4.5,0,-4.7),Vector3(0,0,-4.7)]
 for i in range(waypoints.size()):
  var waypoint: Vector3=c+waypoints[i]
  var position: Vector3=scene.player.global_position
  if i>0 and not clear_segment(position,waypoint):
   print("ROUTE fork blocked step=",i," from ",position-c," to ",waypoints[i])
   return false
  if not await walk(waypoint): return false
  if scene.layout.room_at(scene.player.global_position)!=2: return false
 var cache: Node3D=scene.caches.get(2)
 if not is_instance_valid(cache) or not await approach(cache,c+Vector3(-2.2,0,0)): return false
 print("ROUTE fork walked both U wings, relay alcove and dogleg; reached reward cache")
 return true

func buy_card() -> bool:
 var stock_summary: Array[String]=[]
 var usable: int=0
 var choices: Array[int]=[]
 for i in range(scene.shop.offers.size()):
  var offer: Dictionary=scene.shop.offers[i]
  stock_summary.append(str(offer.kind)+":"+str(offer.id))
  if offer.kind=="weapon": usable+=1
  if offer.kind=="card" and scene.run_state.credits>=scene.shop.offers[i].price: choices.append(i)
 print("ROUTE first store seed=",seed_value," alternative_weapons=",usable," affordable_cards=",choices.size()," stock=",stock_summary)
 if usable==0 and scene.shop.offers[0].kind=="empty":
  var locked: Node3D=scene.pedestals[0]
  if not await approach(locked,locked.global_position+Vector3(0,0,1.6)): return false
  var old_credits: int=scene.run_state.credits
  var old_build: Dictionary=scene.run_state.cards.duplicate()
  var misleading: bool=scene.prompt.text.contains(scene.tutorial_key("interact")+":")
  print("ROUTE locked display prompt=",scene.prompt.text.replace("\n"," | ")," misleading_interact=",misleading)
  await tap("interact")
  if old_credits!=scene.run_state.credits or old_build!=scene.run_state.cards or scene.shop.offers[0].sold: return false
  if misleading or not scene.prompt.text.contains(scene.loc("Research a weapon blueprint in the hub")): return false
 if choices.is_empty(): return false
 var index: int=choices[0]
 var card: String=scene.shop.offers[index].id
 var pedestal: Node3D=scene.pedestals[index]
 if not await approach(pedestal,pedestal.global_position+Vector3(0,0,1.7)): return false
 var before: int=scene.run_state.credits
 await tap("interact")
 if not scene.shop.offers[index].sold or not scene.run_state.cards.has(card) or scene.run_state.credits>=before: return false
 if not scene.prompt.text.contains(scene.loc("SOLD")) or scene.prompt.text.contains(scene.tutorial_key("interact")+":"): return false
 var paid: int=scene.run_state.credits
 await tap("interact")
 if scene.run_state.credits!=paid: return false
 print("ROUTE card bought ",card," CR ",before," -> ",scene.run_state.credits," reload=",scene.weapon.reload_multiplier," damage=",scene.stats.damage)
 return true
func save_continue() -> bool:
 var before: Vector3=scene.player.global_position
 var inventory: Dictionary=scene.run_state.cards.duplicate()
 var balance: int=scene.run_state.credits
 var hp: int=scene.hp
 var magazine: int=scene.weapon.magazine
 var reserve: int=scene.weapon.reserve
 var before_cleared: Dictionary=scene.cleared.duplicate()
 await ticks(7)
 var reason: String=scene.safe_save_reason()
 if not reason.is_empty():
  print("SAFE SAVE unavailable: ",reason)
  return false
 await pause_key()
 if not await click(label_button("Save safe room and exit")): return false
 if scene.in_run or scene.profile.checkpoint.get("version")!=CP.SAFE_VERSION: return false
 # A new main scene reads the actual persisted file, then uses Continue.
 var settings_path: String=scene.settings_path
 var profile_path: String=scene.store.path
 root.remove_child(scene)
 scene.queue_free()
 scene=preload("res://main.tscn").instantiate()
 scene.settings_path=settings_path
 scene.store.path=profile_path
 root.add_child(scene)
 await ticks(4)
 if not await click(named("ResumeExpedition")): return false
 var ok: bool=scene.in_run and scene.run_seed==seed_value and scene.cleared==before_cleared and scene.run_state.cards==inventory and scene.run_state.credits==balance and scene.hp==hp and scene.weapon.magazine==magazine and scene.weapon.reserve==reserve and before.distance_to(scene.player.global_position)<0.15
 if ok: combat_log("fresh-scene Continue: position, room, credits, HP, ammo, build and clears restored")
 return ok
func run_route() -> void:
 root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
 root.size=Vector2i(1280,720)
 create_timer(165.0).timeout.connect(func(): check(false,"internal route time limit"))
 if not OS.get_environment("FAULT_BELOW_ROUTE_SEED").is_empty(): seed_value=int(OS.get_environment("FAULT_BELOW_ROUTE_SEED"))
 var path: String="user://input_route_%d_%d"%[OS.get_process_id(),Time.get_ticks_usec()]
 if not check(DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path))==OK,"safe profile directory"): return
 scene=preload("res://main.tscn").instantiate()
 scene.settings_path=path+"/controls.cfg"
 scene.store.path=path+"/profile.cfg"
 root.add_child(scene)
 await ticks(4)
 var wants_ru: bool=OS.get_environment("FAULT_BELOW_ROUTE_LANGUAGE")=="ru"
 if wants_ru:
  var selector:=scene.ui.find_child("LanguageChoice",true,false) as OptionButton
  if not check(is_instance_valid(selector),"first launch language selector"): return
  selector.select(1)
  selector.item_selected.emit(1)
 if not check(await click(named("FirstSkip")),"first launch Skip training button"): return
 if not check(scene.ui_language==("ru" if wants_ru else "en"),"selected language persisted through setup"): return
 if not check(await click(named("EnterHub")),"real menu Enter hub button"): return
 if not check(await approach(station(-1),Vector3(0,0,-4.45)),"hub forward path and airlock ray"): return
 await tap("interact")
 var field:=scene.ui.find_child("SeedInput",true,false) as LineEdit
 if not check(is_instance_valid(field),"airlock opens real briefing"): return
 field.text=str(seed_value)
 # Select a normally available medic to cover a complete clean-profile run.
 var classes: Node=scene.ui.find_child("ClassChoice",true,false)
 if classes is OptionButton:
  for i in range(classes.item_count):
   if classes.get_item_text(i).contains(scene.loc("Medic")):
    classes.select(i)
    classes.item_selected.emit(i)
    break
 if not check(await click(named("StartExpedition")),"real Start expedition button"): return
 if not check(scene.in_run and scene.run_seed==seed_value and scene.profile.checkpoint.get("seed")==seed_value,"initial expedition and actual save"): return
 combat_log("airlock started class="+scene.ability.class_id+" geometry="+str(scene.geometry_version))
 if not check(await cross(0,1),"walk from start into first hall"): return
 if not check(await fight(1),"clear first encounter by input"): return
 if not check(await cross(1,5),"walk from first hall to exchange"): return
 if not check(await buy_card(),"affordable card acquired at physical stand"): return
 if not check(await save_continue(),"safe exit and fresh-scene continue"): return
 if OS.get_environment("FAULT_BELOW_ROUTE_SHORT")=="1":
  print("PASS first route segment to paid choice and persisted Continue on seed ",seed_value)
  quit()
  return
 var supply_from_first: bool=scene.layout.connected(1,8)
 if supply_from_first:
  if not check(await cross(5,1) and await cross(1,8),"walk to supply"): return
  var table:=station(-6)
  if not check(await approach(table,table.global_position+Vector3(0,0,1.75)),"supply interaction target"): return
  await tap("interact")
  if not check(scene.supply_used,"claim supply by input"): return
  if not check(await cross(8,1),"return through supply corridor"): return
 else:
  if not check(await cross(5,1),"return through exchange corridor"): return
 if not check(await cross(1,2),"walk into second hall"): return
 if not check(await fight(2),"clear second encounter by input"): return
 if scene.layout.footprint_style(2)=="loop":
  if not check(await check_loop_walk(),"walk both branches and observation pocket"): return
 if scene.layout.footprint_style(2)=="fork":
  if not check(await check_fork_walk(),"walk the U wings and two junctions"): return
 if not check(await cross(2,3),"walk past unlocked boss gate"): return
 if not check(await fight(3),"defeat guardian and phase objectives by input"): return
 if not check(await cross(3,4),"walk through opened exit gate"): return
 var exit_station:=station(-2)
 if not check(await approach(exit_station,exit_station.global_position+Vector3(0,0,1.65)),"reach sector exit station"): return
 var build: Dictionary=scene.run_state.cards.duplicate()
 await tap("interact")
 await ticks(15)
 if not check(scene.in_run and scene.sector==2 and scene.completed_sectors==1 and scene.run_state.cards==build and scene.profile.checkpoint.get("sector")==2,"second sector reached with build and checkpoint"): return
 combat_log("sector 2, checkpoint and build retained")
 print("PASS first sector via input on seed ",seed_value)
 quit()
