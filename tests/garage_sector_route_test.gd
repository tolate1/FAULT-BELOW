extends "res://tests/garage_return_test.gd"

var saw_shield:=false
var saw_exposed_core:=false

func fire_at(target: Enemy) -> bool:
 if scene.has_manual_guardian_exit() and is_instance_valid(scene.boss_encounter):
  var fight: Node=scene.boss_encounter
  var rules: RefCounted=fight.boss.boss_rules
  if rules.objectives>0 and not saw_shield:
   saw_shield=check(fight.shield_ring.visible and not fight.exposed_core.visible and not scene.guardian_exit_open,"Warden shield readout follows live objectives")
  if rules.phase==3 and not saw_exposed_core:
   saw_exposed_core=check(not fight.shield_ring.visible and fight.exposed_core.visible and not scene.guardian_exit_open,"Exposed core follows the actual vulnerability phase")
 return await super.fire_at(target)

func shot(label: String) -> void:
 if OS.get_environment("FAULT_BELOW_CAPTURE")!="1":
  return
 if OS.get_environment("FAULT_CAPTURE_1080")!="1":
  await super.shot(label)
  return
 # Keep the gameplay window at its test size and resize only for capture.
 var old_size:=root.size
 RenderingServer.render_loop_enabled=true
 DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
 root.size=Vector2i(1920,1080)
 for i in range(4):
  await process_frame
  await RenderingServer.frame_post_draw
 var image:=root.get_texture().get_image()
 assert(image.get_size()==Vector2i(1920,1080))
 image.save_png("res://captures/garage-return-"+language+"-"+outcome+"-"+label+".png")
 root.size=old_size
 await process_frame
 await RenderingServer.frame_post_draw
 RenderingServer.render_loop_enabled=false

func capture_view(label: String, point: Vector3) -> void:
 aim(point)
 await frame()
 await shot(label)

func boot_garage() -> bool:
 var store:=fresh_store("garage_sector_"+language)
 scene=load("res://main.tscn").instantiate()
 scene.store.path=store.path
 scene.settings_path="user://garage_sector_"+language+"_settings.cfg"
 root.add_child(scene)
 root.size=Vector2i(1280,720)
 await frame()
 if language=="ru":
  if not await choose("MainMore") or not await choose("First-run preferences"):
   return false
  var choice:=scene.ui.find_child("LanguageChoice",true,false) as OptionButton
  choice.grab_focus()
  await key(KEY_ENTER)
  await key(KEY_DOWN)
  await key(KEY_ENTER)
  if not await choose("FirstSkip"):
   return false
 if not await choose("MainPrimary"):
  return false
 await frame()
 return check(not scene.in_run and not scene.tutorial_active and scene.profile.xp==0 and scene.profile.unlocked==["p9"],"Fresh Start enters the 3D garage")

func surface_signature() -> Array[String]:
 var result: Array[String]=[]
 for mesh: MeshInstance3D in scene.world.find_children("*","MeshInstance3D",true,false):
  if mesh.has_meta("room_surface"):
   var uv: PackedVector2Array=mesh.mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV]
   result.append("%s:%s:%d"%[mesh.get_meta("room_surface"),mesh.global_position,hash(uv)])
 result.sort()
 return result

func save_and_continue(guardian_open: bool=false) -> bool:
 var profile_path: String=scene.store.path
 var preferences: String=scene.settings_path
 var balance: int=scene.run_state.credits
 var xp: int=scene.profile.xp
 var stock:=Snapshot.stock(scene.shop)
 var pending_rewards: Array=scene.reward_snapshot()
 var surfaces:=surface_signature()
 var place: Vector3=scene.player.global_position
 var look: Vector3=-scene.player.camera.global_basis.z
 await shot("continue-before" if not guardian_open else "warden-continue-before")
 await key(KEY_ESCAPE)
 if not await choose("Save safe room and exit"):
  return false
 await frame()
 scene.queue_free()
 await frame()
 scene=load("res://main.tscn").instantiate()
 scene.store.path=profile_path
 scene.settings_path=preferences
 root.add_child(scene)
 await frame()
 if not await choose("MainPrimary"):
  return false
 await frame()
 if not check(scene.in_run and scene.sector==1 and scene.route_gate_open and scene.cleared.has(2) and scene.run_state.credits==balance and scene.profile.xp==xp and Snapshot.stock(scene.shop)==stock,"Continue restores v12 route, balances and shop stock"):
  return false
 if not check(scene.player.global_position.distance_to(place)<0.1 and (-scene.player.camera.global_basis.z).dot(look)>0.998,"Continue restores the same camera viewpoint"):
  return false
 if not check(not surfaces.is_empty() and surfaces==surface_signature(),"Texture sets, positions and projected UVs are identical after Continue"):
  return false
 if not check(scene.guardian_exit_open==guardian_open and scene.reward_snapshot()==pending_rewards,"Continue restores the shutter without duplicating rewards"):
  return false
 await shot("continue-after" if not guardian_open else "warden-continue-after")
 return true

func shop_purchase() -> bool:
 var displayed: Array[int]=[]
 for i in range(scene.pedestals.size()):
  if scene.pedestals[i].visible:
   displayed.append(i)
 if not check(displayed.size()==3,"Exactly three physical paid lots"):
  return false
 var store_center: Vector3=scene.layout.center(5)
 if await walk(store_center+Vector3(0,0,0.62)):
  await capture_view("shop-three",store_center+Vector3(0,1.45,-4.1))
 for index in displayed:
  var offer: Dictionary=scene.shop.offers[index]
  if offer.kind!="card":
   continue
  var stand: Node3D=scene.pedestals[index]
  if not await near(stand,0.70):
   continue
  await capture_view("shop",stand.global_position+Vector3.UP*1.06)
  aim(stand.global_position+Vector3.UP*0.72)
  await frame()
  var balance: int=scene.run_state.credits
  var price: int=scene.Effects.price(scene.run_state,int(offer.price))
  await tap("interact")
  if not check(offer.sold and scene.run_state.credits==balance-price,"E buys one lot at its live price"):
   return false
  await tap("interact")
  print("Paid shop: ",balance," → ",scene.run_state.credits," CR")
  return check(scene.run_state.credits==balance-price,"Repeat E cannot charge again")
 return check(false,"A paid card is reachable")

func play_route() -> bool:
 if not await boot_garage():
  return false
 await capture_view("garage",Vector3(-3.5,1.65,-4.0))
 if not await near(station(107),0.72):
  return false
 var archive: Node3D=station(107)
 await capture_view("archive",archive.global_position+Vector3.UP*0.47)
 if not check(await walk(Vector3(-14,0,0)),"Optional workshop is physically accessible from the left passage"):
  return false
 if not await walk(Vector3(-29.5,0,-4.1)):
  return false
 await capture_view("workshop-v9",Vector3(-29.5,2.0,-7.8))
 if not await near(station(-8),0.72):
  return false
 await tap("interact")
 if not check(scene.profile.selected_class=="operator" and await near(station(-1),0.72),"Agent selected and airlock reached"):
  return false
 await tap("interact")
 if not await launch(121):
  return false
 if not check(scene.geometry_version==12 and scene.profile.checkpoint.geometry_version==12 and not scene.route_outline.visible,"Physical launch uses saved route v12 and exits start dim"):
  return false
 if not check(scene.sorting_group.size()==3 and not scene.sorting_awake and not scene.visited.has(2) and scene.sorting_group.all(func(foe: Enemy): return foe.dormant and foe.collision_layer==0),"Three existing enemies wait dormant inside Sorting 07"):
  return false
 var yard: Vector3=scene.layout.center(1)
 var deck:=yard+Vector3(4.65,0,4.55)
 if not await walk(yard+Vector3(0,0,5.40)):
  return false
 await capture_view("yard",yard+Vector3(0,1.12,-1.0))
 if not check(await walk(deck) and await steer(yard+Vector3(4.65,0,1.35),105) and scene.player.global_position.y>0.6,"Use loading-platform steps with normal movement"):
  return false
 if not check(await steer(yard+Vector3(6.4,0,1.35),65) and await steer(yard+Vector3(6.4,0,-3.3),90),"Walk the side bypass"):
  return false
 var gate: Node3D=scene.route_gate
 if not await near(gate,1.43):
  return false
 await tap("interact")
 if not check(not scene.route_gate_open and not scene.route_outline.visible,"Uncleared yard rejects E"):
  return false
 var before_cr: int=scene.run_state.credits
 var before_xp: int=scene.profile.xp
 if not await fight(1):
  return false
 if not check(pending("cr")>0 and pending("xp")>0 and scene.run_state.credits+pending("cr")==before_cr+27 and scene.profile.xp+pending("xp")==before_xp+2,"Uncollected CR/XP still exist exclusively as physical pickups"):
  return false
 for kind in ["cr","xp"]:
  var pickups: Array=scene.reward_pickups.filter(func(pickup): return pickup.kind==kind)
  for pickup in pickups:
   if not check(pickup.get_children().any(func(child): return child.get_meta("physical_pickup_visual","")==kind),"Unpaid drop uses the supplied "+kind+" model"):
    return false
 if not scene.reward_pickups.is_empty():
  await capture_view("unpaid-drops",scene.reward_pickups[0].global_position)
 print("Yard before collection: ",scene.run_state.credits," CR, ",scene.profile.xp," XP; pending ",pending("cr")," CR / ",pending("xp")," XP")
 if not await collect_drops():
  return false
 if not check(scene.run_state.credits==before_cr+27 and scene.profile.xp==before_xp+2 and not scene.route_gate_open and scene.route_outline.visible and scene.world.find_children("MandatoryExitOutline","Node3D",true,false).size()==1,"Physical pickup settles once and only the mandatory exit lights up without opening"):
  return false
 if not await near(gate,1.43):
  return false
 await shot("exit-lit")
 await tap("interact")
 if not check(scene.route_gate_open and gate.position.y>4.0,"E opens the mandatory yard door"):
  return false
 await claim_reward(1)
 if not await shop_purchase() or not await fight(2) or not await collect_drops():
  return false
 var basement: Vector3=scene.layout.center(2)
 if not await walk(basement+Vector3(0,0,4.3)):
  return false
 await capture_view("basement",basement+Vector3(0,1.0,-2))
 if not check(scene.sorting_awake and scene.cleared.has(2),"Normal entry wakes Sorting 07 and normal combat clears it"):
  return false
 await capture_view("sorting-lane",basement+Vector3(4.35,0.9,2.25))
 if not await walk(basement+Vector3(-3.7,0,-1.9)):
  return false
 await capture_view("sorting-crt",basement+Vector3(-3.7,1.19,-3.9))
 if OS.get_environment("FAULT_CAPTURE_1080")=="1":
  var from: Vector3=scene.player.global_position
  for i in range(2):
   action_event("right",true)
   for tick in range(8):
    await frame()
   action_event("right",false)
   await capture_view("sorting-step-%d"%(i+1),basement+Vector3(-3.7,1.19,-3.9))
  if not check(scene.player.global_position.distance_to(from)>0.45,"Native movement samples use actual strafing"):
   return false

 await claim_reward(2)
 if not await near(scene.service_bodies.ammo,0.7):
  return false
 if not check(scene.service_bodies.ammo.get_child(scene.service_bodies.ammo.get_child_count()-1) is Label3D,"Service keeps its indexed label"):
  return false
 await tap("interact")
 if not await save_and_continue():
  return false
 if not await near(station(-6),0.7):
  return false
 await tap("interact")
 if not await collect_drops() or not await near(scene.exit_gate,1.5):
  return false
 await tap("interact")
 var outline: Node3D=scene.sector_approach_art.gates[true].outline
 if not check(not scene.guardian_exit_open and not outline.visible and scene.exit_gate.position.y<2.0,"E cannot open the guardian shutter during combat"):
  return false
 if not await fight(3) or not await collect_drops() or not await near(scene.exit_gate,1.5):
  return false
 if not check(saw_shield and saw_exposed_core and outline.visible and not scene.guardian_exit_open and scene.exit_gate.position.y<2.0,"The cleared guardian shutter lights up and waits for E"):
  return false
 await shot("guardian-exit-ready")
 await tap("interact")
 var raised: Vector3=scene.exit_gate.position
 await tap("interact")
 if not check(scene.guardian_exit_open and raised.y>4.0 and scene.exit_gate.position==raised,"E opens the guardian shutter exactly once"):
  return false
 if not await near_transfer() or not await save_and_continue(true):
  return false
 if not check(scene.exit_gate.position.is_equal_approx(raised) and scene.cleared.has(3) and not is_instance_valid(scene.boss_encounter),"Continue restores the raised shutter without respawning the guardian"):
  return false
 var lift: Node3D=station(-2)
 await capture_view("lift",lift.global_position+Vector3.UP*1.30)
 aim(lift.global_position+Vector3.UP*0.03)
 await frame()
 await tap("interact")
 for i in range(70):
  await frame()
 if not check(scene.sector==2 and scene.current_room==0 and scene.completed_sectors==1 and scene.route_choice_line.visible and scene.choice_pedestals.size()==3 and not scene.card_choice.resolved,"Lift delivers to a safe room with a free optional choice"):
  return false
 await capture_view("bonuses",Vector3(0,1.32,-0.65))
 if not check(await walk(scene.layout.center(1)+Vector3(0,0,4.55)) and scene.current_room==1 and not scene.card_choice.resolved,"Walk into the first combat room without choosing a bonus"):
  return false
 await capture_view("sector-two",scene.layout.center(1)+Vector3(-2.6,1.35,0))
 print("PASS garage → yard → paid shop → Sorting 07 → Continue → lift → sector II combat")
 return true

func run_test() -> void:
 RenderingServer.render_loop_enabled=false
 var args:=OS.get_cmdline_user_args()
 language=args[0] if not args.is_empty() else "ru"
 outcome="route"
 var ok:=await play_route()
 if is_instance_valid(scene):
  scene.queue_free()
  await frame()
 quit(0 if ok else 1)
