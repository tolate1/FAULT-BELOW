extends "res://tests/full_run_economy_test.gd"

var language: String
var outcome: String

func action_event(action: String, pressed: bool) -> void:
 var event: InputEvent=InputMap.action_get_events(action)[0].duplicate()
 event.pressed=pressed
 Input.parse_input_event(event)
 Input.flush_buffered_events()

func key(code: int) -> void:
 for down in [true,false]:
  var event:=InputEventKey.new()
  event.physical_keycode=code
  event.keycode=code
  if code>=KEY_0 and code<=KEY_9: event.unicode=code
  event.pressed=down
  Input.parse_input_event(event)
  Input.flush_buffered_events()
  await frame()

func steer(point: Vector3,frames: int) -> bool:
 for i in range(frames):
  if scene.ended:
   break
  if flat(point).distance_to(flat(scene.player.global_position))<0.19:
   action_event("forward",false)
   return true
  aim(Vector3(point.x,scene.player.camera.global_position.y,point.z))
  action_event("forward",true)
  await frame()
 action_event("forward",false)
 return false

func choose(caption: String) -> bool:
 for button: Button in scene.ui.find_children("*","Button",true,false):
  if not button.disabled and (button.name==caption or button.text==scene.loc(caption)):
   button.grab_focus()
   await key(KEY_ENTER)
   return true
 return check(false,"Missing button "+caption)


func tap(action: String) -> void:
 action_event(action,true)
 await frame()
 action_event(action,false)
 await frame()

func shot(name: String) -> void:
 if OS.get_environment("FAULT_BELOW_CAPTURE")!="1": return
 RenderingServer.render_loop_enabled=true
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png("res://captures/"+"garage-return-"+language+"-"+outcome+"-"+name+".png")
 RenderingServer.render_loop_enabled=false

func launch(seed_value: int) -> bool:
 await frame()
 var field:=scene.ui.find_child("SeedInput",true,false) as LineEdit
 if not check(is_instance_valid(field),"Physical terminal opens briefing"):
  return false
 field.grab_focus()
 field.clear()
 for digit in str(seed_value):
  await key(KEY_0+int(digit))
 if not check(field.text==str(seed_value),"Seed entered by keyboard") or not await choose("StartExpedition"):
  return false
 await frame()
 return check(scene.in_run and scene.run_seed==seed_value,"Expedition started through UI")

func start_clean() -> bool:
 var store:=fresh_store("garage_return_"+language+"_"+outcome)
 scene=load("res://main.tscn").instantiate()
 scene.store.path=store.path
 scene.settings_path="user://"+"garage_return_"+language+"_"+outcome+"_settings.cfg"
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
 if not check(scene.profile.xp==0 and scene.profile.location_level==0 and scene.profile.unlocked==["p9"],"Clean profile and default progression"):
  return false
 if not await choose("MainPrimary") or not await near(station(-1),0.70):
  return false
 await tap("interact")
 return await launch(121)

func win() -> bool:
 for sector in range(1,4):
  for room in [1,2,3]:
   if room==2:
    if is_instance_valid(scene.route_gate) and not scene.route_gate_open:
     if not await near(scene.route_gate,1.43):
      return false
     await tap("interact")
    if not check(await near(scene.service_bodies.ammo,0.7),"Clean run reaches paid ammo supply"):
     return false
    var reserve: int=scene.weapon.reserve
    await tap("interact")
    if not check(scene.weapon.reserve==reserve+24,"Clean run buys ammo"):
     return false
   if room==3:
    if not check(await near(station(-6),0.7),"Clean run reaches free supplies"):
     return false
    await tap("interact")
    if not await collect_drops():
     return false
   if not check(await fight(room),"Clean P9 run wins sector %d room %d"%[sector,room]) or not await collect_drops():
    return false
   await claim_reward(room)
  if not check(await near(station(-2),0.7),"Clean run walks to sector exit"):
   return false
  await tap("interact")
  await tap("interact")

 return check(scene.results_shown and scene.completed_sectors==3 and scene.profile.xp+scene.profile.pending_xp==225,"Three sectors won on default P9, 225 XP total")

func early_exit() -> bool:
 await key(KEY_ESCAPE)
 if not await choose("Abandon expedition...") or not await choose("Confirm abandon"):
  return false
 await frame()
 return check(scene.results_shown and scene.profile.xp+scene.profile.pending_xp<50,"Early result is below the first research price")

func return_route() -> bool:
 if not await start_clean():
  return false
 if outcome=="win":
  if not await win(): return false
 else:
  if not await early_exit(): return false
 print("Results battle XP=",scene.profile.xp," pending XP=",scene.profile.pending_xp," CR=",scene.run_state.credits)
 var pending_label:=scene.ui.find_child("PendingHubXP",true,false) as Label
 var next_step:=scene.ui.find_child("ResultsNextStep",true,false) as Label
 if not check(is_instance_valid(pending_label) and pending_label.text==scene.loc("XP to pick up in the hub: %d")%scene.profile.pending_xp,"Results report the actual pending XP, localized"):
  return false
 if not check(is_instance_valid(next_step) and next_step.text==scene.garage_next_step(scene.profile.xp+scene.profile.pending_xp,scene.profile.pending_xp>0),"Results give a path even if XP is insufficient"):
  return false
 await shot("results")
 if not await choose("Return to hub"): return false
 await frame()
 var hub_spawn: Vector3=scene.player.global_position
 print("Hub spawn=",hub_spawn," camera yaw=",scene.player.rotation.y)
 if not check(scene.garage_return_art.pickup_light.visible==(scene.profile.pending_xp>0) and scene.garage_return_art.gate_plates[1].text.contains(scene.loc("LOCKED · GARAGE %02d %d/%d")%[1,0,3]),"Spawn cues reflect the physical XP and the locked second garage"):
  return false
 await shot("hub")
 if not await collect_drops(): return false
 if not check(await near(station(0),1.06),"Reach first physical terminal"):
  return false
 if not check(scene.prompt.text.contains(scene.loc("Compact SMG")) and scene.prompt.text.contains("50 XP") and scene.prompt.text.contains(scene.loc("Garage %02d opens at %d/%d.")%[2,3,3]),"Station names item, cost and next-gate condition"):
  return false
 await shot("before")
 var xp: int=scene.profile.xp
 if outcome=="win":
  await tap("interact")
  if not check(scene.profile.xp==xp-50 and scene.profile.unlocked.has("compact_smg"),"First blueprint paid once"):
   return false
  if not check(scene.garage_return_art.research_label.text.contains(scene.loc("Basic shotgun")) and scene.garage_return_art.gate_plates[1].text.contains("1/3"),"Purchase advances the terminal and updates the next gate without opening it early"):
   return false
  await shot("after")
 else:
  await tap("interact")
  if not check(scene.profile.xp==xp and scene.profile.unlocked==["p9"],"Unaffordable interaction has no effect"):
   return false
 print("Hub research balance=",scene.profile.xp," pool=",scene.profile.unlocked)
 var balance: int=scene.profile.xp
 await key(KEY_ESCAPE)
 if not await choose("Main menu") or not await choose("MainGarage"): return false
 await frame()
 if not check(scene.profile.xp==balance and pending("xp")==0,"Re-entering the hub never pays or charges again"):
  return false
 if not await near(station(-1),0.7): return false
 await tap("interact")
 if not await launch(8): return false
 return check(scene.run_state.allowed.has("compact_smg")== (outcome=="win"),"New expedition uses current blueprint pool")

func run_test() -> void:
 RenderingServer.render_loop_enabled=false
 var args:=OS.get_cmdline_user_args()
 if args.size()!=2 or args[0] not in ["ru","en"] or args[1] not in ["win","early"]:
  push_error("Expected language ru/en followed by win/early")
  quit(1)
  return
 language=args[0]
 outcome=args[1]
 var passed:=await return_route()
 if passed: print("RETURN PASS ",language," ",outcome)
 if is_instance_valid(scene):
  scene.queue_free()
  await frame()
 quit(0 if passed else 1)
