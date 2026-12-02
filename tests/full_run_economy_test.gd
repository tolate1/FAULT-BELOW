extends SceneTree

const Enemy=preload("res://src/enemy.gd")
const Profile=preload("res://src/progression.gd")
const Store=preload("res://src/profile_store.gd")
const Snapshot=preload("res://src/sector_snapshot.gd")
const ROOM_CR={121:[60,79,79],42:[86,111,111]}
const GUARDIAN_CR={121:[116,126,106],42:[119,131,107]}
const DIRS=[Vector2i(1,0),Vector2i(-1,0),Vector2i(0,1),Vector2i(0,-1)]

var scene: Node

func _initialize() -> void:
 call_deferred("run_test")

func check(ok: bool, message: String) -> bool:
 if not ok:
  push_error(message+" | "+str(scene.status)+" | "+str(scene.player.global_position if is_instance_valid(scene.player) else "menu"))
  quit(1)
 return ok

func frame() -> void:
 await physics_frame
 await process_frame

func tap(action: String) -> void:
 Input.action_press(action)
 await frame()
 Input.action_release(action)
 await frame()

func aim(point: Vector3) -> void:
 var player=scene.player
 var offset: Vector3=point-player.camera.global_position
 var yaw:=atan2(-offset.x,-offset.z)
 var pitch:=atan2(offset.y,Vector2(offset.x,offset.z).length())
 var motion:=InputEventMouseMotion.new()
 var sensitivity: float=(0.0014 if player.aiming else 0.002)*player.mouse_sensitivity
 motion.relative=Vector2(wrapf(player.rotation.y-yaw,-PI,PI),player.pitch+player.recoil_offset-pitch)/sensitivity
 Input.parse_input_event(motion)
 Input.flush_buffered_events()

func floor_point(cell: Vector2i) -> Vector3:
 return Vector3(cell.x,0.035,cell.y)

func passable(cell: Vector2i) -> bool:
 var point:=floor_point(cell)
 var space=scene.player.get_world_3d().direct_space_state
 var floor_query:=PhysicsRayQueryParameters3D.create(point,point-Vector3.UP*0.17)
 floor_query.exclude=[scene.player.get_rid()]
 if space.intersect_ray(floor_query).is_empty():
  return false
 var query:=PhysicsShapeQueryParameters3D.new()
 query.shape=scene.player.capsule
 query.transform=Transform3D(Basis.IDENTITY,point+Vector3.UP*0.9)
 query.exclude=[scene.player.get_rid()]
 for hit in space.intersect_shape(query,16):
  if hit.collider is StaticBody3D:
   return false
 return true

func flat(point: Vector3) -> Vector2:
 return Vector2(point.x,point.z)

func route(goal: Vector3) -> Array[Vector3]:
 var start:=Vector2i(flat(scene.player.global_position).round())
 var target:=Vector2i(flat(goal).round())
 var queue: Array[Vector2i]=[start]
 var parents: Dictionary={start:start}
 var blocked: Dictionary={}
 var cursor:=0
 while cursor<queue.size() and not parents.has(target) and cursor<10000:
  var cell:=queue[cursor]
  cursor+=1
  for direction in DIRS:
   var next: Vector2i=cell+direction
   if parents.has(next) or blocked.has(next):
    continue
   if passable(next):
    parents[next]=cell
    queue.append(next)
   else:
    blocked[next]=true
 var path: Array[Vector3]=[]
 if not parents.has(target):
  return path
 var step:=target
 while step!=start:
  path.push_front(floor_point(step))
  step=parents[step]
 path.append(goal)
 return path

func steer(point: Vector3,frames: int) -> bool:
 for i in range(frames):
  if scene.ended:
   break
  if flat(point).distance_to(flat(scene.player.global_position))<0.19:
   Input.action_release("forward")
   return true
  aim(Vector3(point.x,scene.player.camera.global_position.y,point.z))
  Input.action_press("forward")
  await frame()
 Input.action_release("forward")
 return false

func walk(goal: Vector3) -> bool:
 if flat(goal).distance_to(flat(scene.player.global_position))<0.19:
  return true
 var path:=route(goal)
 for point in path:
  if not await steer(point,45):
   return false
 return not path.is_empty()

func near(body: Node3D,y: float) -> bool:
 var center: Vector3=body.global_position
 var target:=Vector3(center.x,y,center.z)
 var offsets: Array[Vector3]=[Vector3.BACK,Vector3.FORWARD,Vector3.RIGHT,Vector3.LEFT]
 for offset in offsets:
  var approach:=center+offset*2.0
  if not await walk(approach):
   continue
  aim(target)
  await frame()
  if scene.ray(2.5).get("collider")==body:
   return true
 return false

func station(stage: int) -> Node3D:
 for item in scene.stations:
  if item.get_meta("stage",0)==stage:
   return item
 return null

func menu(text: String) -> bool:
 for button: Button in scene.ui.find_children("*","Button",true,false):
  if button.text==text and not button.disabled:
   button.pressed.emit()
   return true
 return false

func victory_claim() -> Button:
 for row: HBoxContainer in scene.ui.find_children("*","HBoxContainer",true,false):
  var label:=row.get_child(0) as Label
  if label!=null and label.text.begins_with("Expeditions won "):
   return row.get_child(1) as Button
 return null

func fire_at(target: Enemy) -> bool:
 var height: float=target.get_child(0).shape.height
 aim(target.global_position+Vector3.UP*height*0.82)
 if scene.ray(80).get("collider")!=target:
  return false
 if scene.weapon.can_fire():
  await tap("fire")
 return true

func fight(room: int) -> bool:
 var center: Vector3=scene.layout.center(room)
 var positions: Array[Vector3]=[]
 for edge: Vector2i in scene.layout.links:
  if room not in [edge.x,edge.y]:
   continue
  var other:=edge.x if room==edge.y else edge.y
  var dir: Vector3=(scene.layout.center(other)-center).normalized()
  positions.append(center+dir*6.6)
 positions.sort_custom(func(a: Vector3,b: Vector3): return a.distance_to(scene.player.global_position)<b.distance_to(scene.player.global_position))
 var tried:=0
 for attempt in range(12):
  var place:=positions[attempt%positions.size()] if attempt<positions.size()*2 else center+Vector3((attempt%3-1)*3,0,(attempt/3%3-1)*3)
  if not await walk(place):
   continue
  tried+=1
  for tick in range(1300):
   if scene.cleared.has(room):
    return true
   if scene.ended or (scene.weapon.magazine==0 and scene.weapon.reserve==0):
    return false
   if (scene.weapon.magazine==0 or scene.weapon.jammed) and scene.weapon.reload_left<=0 and scene.weapon.clear_left<=0:
    await tap("reload")
   var seen:=false
   for foe in scene.world.get_children():
    if not foe is Enemy or foe.dead or foe.room_center!=center:
     continue
    if foe.boss and foe.boss_rules!=null and foe.boss_rules.objectives>0:
     continue
    if await fire_at(foe):
     seen=true
     break
   if not seen:
    break
   await frame()
 print("Fight could not resolve ",room," positions=",tried," remaining=",scene.remaining," ammo=",scene.weapon.magazine,"/",scene.weapon.reserve)
 return false

func claim_reward(room: int) -> int:
 var cache: Node3D=scene.caches[room]
 if not check(await near(cache,0.45),"Aim at reward cache "+str(room)):
  return 0
 var before: int=scene.run_state.credits
 await tap("interact")
 await tap("interact")
 if not check(cache.claimed,"Reward cache is consumed"):
  return 0
 var after: int=scene.run_state.credits
 var ammo: int=scene.weapon.reserve
 await tap("interact")
 check(scene.run_state.credits==after and scene.weapon.reserve==ammo,"Cache cannot pay twice")
 return after-before

func trial() -> int:
 for id in scene.world_events:
  var event=scene.world_events[id]
  if event.kind not in ["reactor","power","treasure","time_trial","anomaly_path"]:
   continue
  var terminal: Node3D=scene.event_bodies[id]
  if not check(await near(terminal,0.7),"Aim at trial "+event.kind):
   return 0
  var before: int=scene.run_state.credits
  if event.kind=="power":
   for i in range(event.target):
    await tap("cycle")
  await tap("interact")
  if event.kind=="time_trial":
   if not check(await walk(scene.event_markers[id][0].global_position) and await near(terminal,0.7),"Walk timed route"):
    return 0
  elif event.kind=="anomaly_path":
   for pad in event.route():
    if not check(await walk(scene.event_markers[id][pad].global_position),"Walk anomaly pad"):
     return 0
   if not check(await near(terminal,0.7),"Return to route terminal"):
    return 0
  elif event.kind=="reactor":
   for i in range(310):
    await frame()
  var after: int=scene.run_state.credits
  if not check(event.state=="success" and after>before,"Trial pays after game input: "+event.kind):
   return 0
  await tap("interact")
  check(scene.run_state.credits==after,"Trial pays once")
  return after-before
 return 0

func pause_key() -> void:
 var escape:=InputEventKey.new()
 escape.physical_keycode=KEY_ESCAPE
 escape.pressed=true
 Input.parse_input_event(escape)
 Input.flush_buffered_events()
 await frame()

func reload_continue() -> bool:
 var credits: int=scene.run_state.credits
 var reserve: int=scene.weapon.reserve
 var stock:=Snapshot.stock(scene.shop)
 var path: String=scene.store.path
 await pause_key()
 if not check(menu("Save safe room and exit"),"Save an entered safe room: "+scene.safe_save_reason()):
  return false
 await frame()
 if not check(not scene.in_run,"Save exited to menu"):
  return false
 scene.queue_free()
 await frame()
 open_scene(path)
 return check(menu("Continue expedition") and scene.run_state.credits==credits and scene.weapon.reserve==reserve and Snapshot.stock(scene.shop)==stock,"Continue restores economy state from disk")

func open_scene(path: String) -> void:
 scene=load("res://main.tscn").instantiate()
 scene.store.path=path
 scene.settings_path="user://full_run_economy_controls.cfg"
 root.add_child(scene)
 scene.show_menu()

func play(seed_value: int, risk: int, investor: bool) -> bool:
 var store:=Store.new()
 store.path="user://full_run_economy_%d.cfg"%seed_value
 for suffix in ["",".bak",".tmp"]:
  var file:=ProjectSettings.globalize_path(store.path+suffix)
  if FileAccess.file_exists(file):
   DirAccess.remove_absolute(file)
 # A pre-researched profile only. All run money, loot and combat come from the scene.
 var profile:=Profile.new()
 profile.unlocked.assign(["p9","compact_smg","basic_shotgun","light_carbine"])
 profile.card_level=15
 profile.location_level=3
 if store.save_profile(profile)==false:
  push_error("Could not create isolated test profile")
  quit(1)
  return false
 open_scene(store.path)
 if not check(menu("Enter hub"),"Enter hub"):
  return false
 await frame()
 if not check(await near(station(-1),0.7),"Walk to starting terminal"):
  return false
 await tap("interact")
 scene.ui.find_child("SeedInput",true,false).text=str(seed_value)
 scene.ui.find_child("DifficultyChoice",true,false).select(risk)
 scene.ui.find_child("ClassChoice",true,false).select(2 if investor else 0)
 scene.ui.find_child("StartExpedition",true,false).pressed.emit()
 await frame()
 var trial_total:=0
 for sector in range(1,4):
  var before: int=scene.run_state.credits
  var before_first:=before
  if not check(await fight(1),"Win first combat room in sector "+str(sector)):
   return false
  var rooms: int=scene.run_state.credits-before_first
  var caches:=await claim_reward(1)
  var spends:=0
  var trial_income:=0
  if sector==1:
   if investor:
    trial_income=await trial()
   var purchase_ids: Array=["light_carbine","investor"] if investor else ["light_carbine"]
   for id in purchase_ids:
    var index: int=-1
    for i in range(4):
     if scene.shop.offers[i].id==id: index=i
    if not check(index>=0 and await near(scene.pedestals[index],0.42),"Reach shop offer "+id):
     return false
    var cash: int=scene.run_state.credits
    await tap("interact")
    if id=="light_carbine":
     await tap("interact")
    var paid: int=cash-scene.run_state.credits
    if not check(paid>0 and scene.shop.offers[index].sold,"Buy "+id+" from pedestal"):
     return false
    spends+=paid
  if not check(await near(scene.service_bodies.ammo,0.7),"Reach paid refill"):
   return false
  var ammo_before: int=scene.weapon.reserve
  var cash_before: int=scene.run_state.credits
  await tap("interact")
  var refill: int=cash_before-scene.run_state.credits
  if not check(refill==scene.services.cost("ammo") and scene.weapon.reserve==ammo_before+24,"Paid refill adds ammo once"):
   return false
  spends+=refill
  await tap("interact")
  if not check(scene.run_state.credits==cash_before-refill and scene.weapon.reserve==ammo_before+24,"Repeat refill cannot mint ammo"):
   return false
  var before_second: int=scene.run_state.credits
  if not check(await fight(2),"Win second combat room in sector "+str(sector)):
   return false
  rooms+=scene.run_state.credits-before_second
  caches+=await claim_reward(2)
  if sector>1 or not investor:
   trial_income=await trial()
  trial_total+=trial_income
  if sector==2:
   if not check(await near(station(-6),0.7),"Reach free supply cache"):
    return false
   var free_ammo: int=scene.weapon.reserve
   var free_cash: int=scene.run_state.credits
   await tap("interact")
   await tap("interact")
   if not check(scene.supply_used and scene.weapon.reserve==free_ammo+36 and scene.run_state.credits==free_cash,"Free supply cache grants exactly one refill"):
    return false
   var bundle: Node3D=scene.pedestals[4]
   if not check(await near(bundle,0.42),"Reach supply bundle"):
    return false
   var bundle_cash: int=scene.run_state.credits
   var bundle_ammo: int=scene.weapon.reserve
   await tap("interact")
   await tap("interact")
   if not check(scene.shop.offers[4].sold and scene.run_state.credits==bundle_cash-45 and scene.weapon.reserve==bundle_ammo+24,"Supply bundle charges and refills once"):
    return false
   spends+=45
   if not check(await near(scene.service_bodies.ammo,0.7),"Return to safe shop") or not await reload_continue():
    return false
   if not check(await near(scene.service_bodies.ammo,0.7),"Aim at refill after Continue"):
    return false
   var cash: int=scene.run_state.credits
   var ammo: int=scene.weapon.reserve
   await tap("interact")
   if not check(scene.run_state.credits==cash and scene.weapon.reserve==ammo,"Continue cannot reset a consumed refill"):
    return false
   if not check(await near(station(-6),0.7),"Return to free supply cache after Continue"):
    return false
   await tap("interact")
   if not check(scene.supply_used and scene.run_state.credits==cash and scene.weapon.reserve==ammo,"Continue cannot reopen free supplies"):
    return false
   for id in scene.world_events:
    if scene.world_events[id].state!="success":
     continue
    if not check(await near(scene.event_bodies[id],0.7),"Re-enter settled trial"):
     return false
    await tap("interact")
    if not check(scene.run_state.credits==cash and scene.weapon.reserve==ammo,"Continue cannot replay a trial reward"):
     return false
   for room in [1,2]:
    var restored_cache: Node3D=scene.caches[room]
    if not check(await near(restored_cache,0.45),"Re-enter cleared room and reach settled cache"):
     return false
    await tap("interact")
    if not check(scene.cleared.has(room) and restored_cache.claimed and scene.run_state.credits==cash and scene.weapon.reserve==ammo,"Restore and re-entry cannot replay room or cache rewards"):
     return false
  var before_boss: int=scene.run_state.credits
  if not check(await fight(3),"Defeat guardian and objectives in sector "+str(sector)):
   return false
  var boss: int=scene.run_state.credits-before_boss
  if not check(rooms==ROOM_CR[seed_value][sector-1] and boss==GUARDIAN_CR[seed_value][sector-1],"Combat payouts match literal kill, auxiliary and clear totals"):
   return false
  caches+=await claim_reward(3)
  var after: int=scene.run_state.credits
  if not check(after==before+rooms+boss+caches+trial_income-spends and after>=refill,"Sector cashflow and next ammo budget"):
   return false
  if not check((int(scene.run_state.cards.get("investor",0))>0)==investor,"Investor policy"):
   return false
  print("FULL RUN seed=%d sector=%d open=%d rooms=%d boss=%d caches=%d trials=%d spent=%d close=%d after_next_refill=%d ammo=%d hp=%d"%[seed_value,sector,before,rooms,boss,caches,trial_income,spends,after,after-refill,scene.weapon.reserve+scene.weapon.magazine,scene.hp])
  if not check(await near(station(-2),0.7),"Walk to exit"):
   return false
  await tap("interact")
  await tap("interact")
  if sector<3 and not check(scene.sector==sector+1 and scene.run_state.credits==after and scene.profile.xp==0,"Transition carries CR without payouts or premature XP"):
   return false
 if not check(trial_total>0 and scene.results_shown and scene.completed_sectors==3,"Complete three sectors and at least one paid trial"):
  return false
 var xp:=281 if risk==1 else 225
 if not check(scene.profile.xp==xp and scene.profile.history.size()==1 and scene.profile.checkpoint.is_empty(),"Victory XP awarded once"):
  return false
 if not check(menu("Return to hub"),"Return to hub from results"):
  return false
 var saved:=Profile.new()
 if not check(store.decode(store.path,saved) and saved.xp==xp and saved.history.size()==1 and saved.checkpoint.is_empty(),"XP remains on disk; completed run cannot resume"):
  return false
 await frame()
 await pause_key()
 if not check(menu("Main menu") and menu("Challenges"),"Open field challenges after returning to hub"):
  return false
 var claim:=victory_claim()
 if not check(is_instance_valid(claim) and not claim.disabled,"Victory unlocks permanent XP claim"):
  return false
 claim.pressed.emit()
 await frame()
 var claimed:=victory_claim()
 if not check(is_instance_valid(claimed) and claimed.disabled and store.decode(store.path,saved) and saved.xp==xp+100 and saved.challenge_claims.count("victory")==1,"Victory challenge XP persists and claim stays disabled"):
  return false
 print("FULL RUN XP seed=%d hub=%d challenge=%d final=%d"%[seed_value,xp,100,saved.xp])
 scene.queue_free()
 await frame()
 return true

func run_test() -> void:
 var args:=OS.get_cmdline_user_args()
 if not args.is_empty() and args[0] not in ["baseline","investor"]:
  push_error("Expected baseline or investor")
  quit(1)
  return
 if (args.is_empty() or args[0]=="baseline") and not await play(121,0,false):
  return
 if (args.is_empty() or args[0]=="investor") and not await play(42,1,true):
  return
 quit()
