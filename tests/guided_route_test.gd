extends SceneTree

var scene: Node
var language: String
var failed := false
var russian_word:=RegEx.create_from_string("[А-Яа-яЁё]{4}")

func _initialize() -> void:
 call_deferred("run_test")

func check(ok: bool, message: String) -> bool:
 if not ok:
  failed=true
  push_error("%s | lesson %d | %s"%[message,scene.tutorial_step,str(scene.player.position) if is_instance_valid(scene.player) else "menu"])
 return ok

func frames(count: int=2) -> void:
 for i in range(count):
  await physics_frame
  await process_frame

func tap(action: String) -> void:
 action_input(action,true)
 await frames(1)
 action_input(action,false)
 await frames()

func action_input(action: String, down: bool) -> void:
 var event: InputEvent=InputMap.action_get_events(action)[0].duplicate()
 event.pressed=down
 Input.parse_input_event(event)
 Input.flush_buffered_events()

func key(code: int) -> void:
 for down in [true,false]:
  var event:=InputEventKey.new()
  event.physical_keycode=code
  event.keycode=code
  event.pressed=down
  Input.parse_input_event(event)
  Input.flush_buffered_events()
  await frames()

func aim(point: Vector3) -> void:
 var player=scene.player
 var offset: Vector3=point-player.camera.global_position
 var yaw:=atan2(-offset.x,-offset.z)
 var pitch:=atan2(offset.y,Vector2(offset.x,offset.z).length())
 var motion:=InputEventMouseMotion.new()
 motion.relative=Vector2(wrapf(player.rotation.y-yaw,-PI,PI),player.pitch+player.recoil_offset-pitch)/(0.002*player.mouse_sensitivity)
 Input.parse_input_event(motion)
 Input.flush_buffered_events()

func move_to(z: float, limit: int=300) -> bool:
 var action:="forward" if z<scene.player.position.z else "back"
 aim(Vector3(scene.COURSE_X if scene.tutorial_active else 0.0,scene.player.camera.global_position.y,scene.player.position.z-10))
 action_input(action,true)
 for i in range(limit):
  await frames(1)
  if (action=="forward" and scene.player.position.z<=z) or (action=="back" and scene.player.position.z>=z):
   action_input(action,false)
   await frames()
   return true
 action_input(action,false)
 return check(false,"Could not walk to z=%s"%z)

func button(caption: String) -> bool:
 for item: Button in scene.ui.find_children("*","Button",true,false):
  if (item.name==caption or item.text==scene.loc(caption)) and not item.disabled:
   item.grab_focus()
   await key(KEY_ENTER)
   return true
 return check(false,"Missing button "+caption)

func interact(point: Vector3) -> void:
 aim(point)
 await frames()
 await tap("interact")

func capture(name: String) -> void:
 if OS.get_environment("FAULT_BELOW_CAPTURE")!="1":
  return
 RenderingServer.render_loop_enabled=true
 await RenderingServer.frame_post_draw
 check(root.get_texture().get_image().save_png("res://captures/tutorial-"+name+".png")==OK,"Save evidence frame")
 RenderingServer.render_loop_enabled=false

func readable() -> bool:
 var label: Label=scene.heading
 var heading: String=scene.loc("Guided training %d/%d")%[mini(scene.tutorial_step+1,scene.TUTORIAL_TOTAL),scene.TUTORIAL_TOTAL]
 var hint:=label.text.get_slice("\n",1)
 var localized:=russian_word.search(hint)!=null
 return check(root.size==Vector2i(1280,720) and label.get_line_count()==2 and label.get_rect().end.y<140 and label.text==heading+"\n"+scene.tutorial_hint() and localized==(language=="ru"),"Readable two-line localized goal at 1280×720: "+label.text)

func fresh(path: String) -> void:
 for ext in ["",".tmp",".bak"]:
  var candidate:=ProjectSettings.globalize_path(path+ext)
  if FileAccess.file_exists(candidate):
   DirAccess.remove_absolute(candidate)

func open_game() -> void:
 var profile_path:="user://guided-route-"+language+".cfg"
 var controls_path:="user://guided-route-"+language+"-controls.cfg"
 fresh(profile_path)
 fresh(controls_path)
 scene=load("res://main.tscn").instantiate()
 scene.store.path=profile_path
 scene.settings_path=controls_path
 root.add_child(scene)

func course() -> bool:
 if not await move_to(0.35) or not check(scene.tutorial_step==1 and scene.course_step==1,"Crossing the green line activates the hurdle") or not readable():
  return false
 action_input("forward",true)
 action_input("jump",true)
 await frames(1)
 action_input("jump",false)
 for i in range(70):
  if scene.player.position.z< -3.0: break
  await frames(1)
 action_input("forward",false)
 if not check(scene.course_step==2,"Hurdle requires real jump") or not readable():
  return false
 action_input("crouch",true)
 var crossed:=await move_to(-7.3)
 action_input("crouch",false)
 if not crossed or not check(scene.course_step==3,"Low beam requires crouching") or not readable():
  return false
 if not await move_to(-21.0) or not check(scene.course_step==5 and scene.tutorial_step==2,"Ramp and finish unlock shooting room") or not readable():
  return false
 await capture(language+"-transition")
 return true

func shooting(exhaust_ammo: bool=true) -> bool:
 if not await move_to(-27.0):
  return false
 # Miss and spend both magazine and reserve through the ordinary weapon input.
 if exhaust_ammo:
  aim(Vector3(scene.COURSE_X-3,1.6,-27))
  while scene.weapon.magazine>0 or scene.weapon.reserve>0:
   if scene.weapon.magazine==0:
    await tap("reload")
    await frames(85)
   await tap("fire")
   await frames(13)
  if not check(scene.tutorial_step==2 and readable(),"Misses leave shooting lesson active"):
   return false
  await tap("reload")
  await frames(85)
  if not check(scene.weapon.magazine>0,"Reload recovers after running out"):
   return false
 var point: Vector3=scene.practice_targets[0].position+Vector3.UP*1.3
 aim(point)
 await frames()
 await tap("fire")
 if not check(scene.tutorial_step==3,"Real shot hits the target") or not readable():
  return false
 await tap("reload")
 await frames(85)
 if not check(scene.tutorial_step==4 and not scene.player.flashlight_enabled,"Wait for real reload completion") or not readable():
  return false
 if not await move_to(-34.2):
  return false
 var gate: StaticBody3D=scene.tutorial_gates[1]
 if not check(not scene.ray(2.5).is_empty() and scene.ray(2.5).get("collider")==gate and gate.get_node("Leaf").global_position.is_equal_approx(gate.global_position),"The A-04 entry leaf stays closed until the flashlight lesson"):
  return false
 await key(KEY_F)
 return check(scene.tutorial_step==5 and scene.player.flashlight_enabled and readable(),"Flashlight unlocks supply room")

func route() -> bool:
 if not check(scene.profile.xp==0 and scene.profile.unlocked==["p9"],"Fresh gameplay profile"):
  return false
 if language=="ru":
  if not await button("MainMore") or not await button("First-run preferences"):
   return false
  var language_choice:=scene.ui.find_child("LanguageChoice",true,false) as OptionButton
  language_choice.grab_focus()
  await key(KEY_ENTER)
  await key(KEY_DOWN)
  await key(KEY_ENTER)
  if not await button("FirstSkip"):
   return false
 var primary:=scene.ui.find_child("MainPrimary",true,false) as Button
 if not check(primary.text==scene.loc("Start game").to_upper() and scene.ui.find_child("MainTraining",true,false)!=null,"Clean menu offers garage entry and optional guided practice"):
  return false
 await capture(language+"-main-menu")
 if not await button("MainTraining") or not await button("Guided training"):
  return false
 await frames()
 if not check(scene.tutorial_step==0 and scene.practice_targets.size()==1 and readable(),"Main action starts guided training at the lane"):
  return false
 await capture(language+"-start")
 if not await course() or not await shooting():
  return false
 if not await supply():
  return false
 return await verify_expedition()

func supply() -> bool:
 if not await move_to(-33.0) or not await move_to(-29.0) or not await move_to(-35.6):
  return false
 aim(Vector3(scene.COURSE_X+0.7,1.35,-43.0))
 await frames()
 await capture(language+"-supply-entry")
 if not await move_to(-37.45):
  return false
 aim(Vector3(scene.COURSE_X+1.7,0.91,-39))
 await frames()
 await capture(language+"-supply-terminal")
 if not await move_to(-38.5):
  return false
 var terminal: StaticBody3D
 for node in scene.stations:
  if node.get_meta("stage",0)==111: terminal=node
 aim(terminal.global_position+Vector3.UP*0.1)
 await frames()
 var refill_prompt: String=scene.tutorial_key("interact")+": "+scene.loc("Refill ammunition")
 if not check(scene.ray(2.5).get("collider")==terminal and scene.prompt.text==refill_prompt and scene.prompt.get_line_count()==1,"The visible terminal face shows a localized interaction prompt"):
  return false
 aim(terminal.global_position+Vector3(-0.11,0.57,0.21))
 await frames()
 if not check(scene.ray(2.5).get("collider")==terminal and scene.prompt.text==refill_prompt,"The new cabinet face is within the original interaction target"):
  return false
 # The earlier shooting and reload lesson has spent reserve ammo through normal input.
 if not check(scene.weapon.reserve<72,"Training input spends reserve ammo before the refill"):
  return false
 var credits_before: int=scene.tutorial_run.credits
 await tap("interact")
 if not check(scene.weapon.magazine==12 and scene.weapon.reserve==72 and scene.tutorial_run.credits==credits_before,"E restores the original P9 loadout without spending CR"):
  return false
 var buy_goal: String=scene.loc("%s — buy Calibration at the gold pedestal (45 CR)")%scene.tutorial_key("interact")
 if not check(scene.tutorial_step==6 and scene.prompt.text.is_empty() and scene.heading.text.ends_with(buy_goal) and not scene.tutorial_supply_exit.visible,"Refill reveals the card as the next objective and keeps the exit closed"):
  return false
 if not await move_to(-33.5) or not await move_to(-38.5) or not check(scene.tutorial_step==6 and scene.tutorial_run.credits==150,"Returning through the A-04 entrance preserves the active card lesson"):
  return false
 if not await move_to(-43.3):
  return false
 var crate: StaticBody3D=scene.world.get_node("SupplyRoomArt/StorageCase")
 aim(crate.global_position+Vector3.UP*0.23)
 await frames()
 if not check(scene.ray(4).get("collider")==crate,"The storage case matches its visible collision"):
  return false
 aim(Vector3(scene.COURSE_X,scene.player.camera.global_position.y,-45.0))
 var supply_gate: StaticBody3D=scene.tutorial_gates[2]
 var leaf: Node3D=supply_gate.get_node("Leaf")
 action_input("forward",true)
 await frames(30)
 action_input("forward",false)
 if not check(scene.player.position.z> -45 and scene.ray(2.5).get("collider")==supply_gate and leaf.global_position.is_equal_approx(supply_gate.global_position),"The closed leaf and its collision block walking before purchase"):
  return false
 if not await move_to(-41.5): return false
 var card_point:=Vector3(scene.COURSE_X-1.6,0.85,-42)
 aim(card_point)
 await frames()
 var buy_prompt: String=scene.tutorial_key("interact")+": "+scene.loc("Buy Calibration")
 if not check(scene.prompt.text==buy_prompt and scene.prompt.get_line_count()==1,"The active card pedestal shows a localized interaction prompt"):
  return false
 await tap("interact")
 if not check(scene.tutorial_step==7 and scene.tutorial_run.credits==105 and scene.tutorial_run.cards.get("damage",0)==1 and scene.tutorial_supply_exit.visible and scene.tutorial_supply_exit.text==scene.loc("Research"),"Buying Calibration advances the objective and marks the open exit"):
  return false
 await tap("interact")
 if not check(scene.tutorial_run.credits==105 and scene.tutorial_run.cards.get("damage",0)==1,"Repeating the purchase cannot debit CR twice") or not readable():
  return false
 aim(Vector3(scene.COURSE_X+0.25,1.7,-50.5))
 await frames()
 await capture(language+"-supply-exit")
 if not await move_to(-46.0) or not check(leaf.global_position.y>4.0 and leaf.global_position.is_equal_approx(supply_gate.global_position),"The visible leaf lifts with its collision and allows walking into research"):
  return false
 if not await move_to(-43.0) or not await move_to(-46.0) or not check(scene.tutorial_step==7 and scene.tutorial_run.credits==105,"Backtracking through the open exit preserves the completed purchase"):
  return false
 return true

func verify_expedition() -> bool:
 if not await move_to(-48.5): return false
 aim(Vector3(scene.COURSE_X+1.7,0.8,-49))
 await frames()
 if not check(scene.prompt.text==scene.tutorial_key("interact")+": "+scene.loc("Research blueprint") and scene.prompt.get_line_count()==1,"The visible research console targets the original station"):
  return false
 await tap("interact")
 if not check(scene.tutorial_step==8 and scene.tutorial_research_done,"Research at training console"):
  return false
 if not await move_to(-51.5): return false
 await interact(Vector3(scene.COURSE_X-1.6,0.85,-52))
 if not check(scene.tutorial_step==9 and scene.weapon.id=="compact_smg" and scene.tutorial_run.credits==25,"Equip the researched blueprint"):
  return false
 await key(KEY_F)
 if not await move_to(-55.85) or not readable(): return false
 await capture(language+"-airlock")
 await interact(Vector3(scene.COURSE_X,1.4,-58))
 if not check(scene.tutorial_airlock_open and scene.tutorial_step==9,"E opens final airlock before crossing"):
  return false
 if not await move_to(-62.5) or not check(scene.tutorial_step==10,"Walk through airlock"):
  return false
 await interact(Vector3(scene.COURSE_X,0.8,-64))
 if not check(not scene.in_run and not scene.tutorial_active and scene.profile.xp==0 and scene.profile.unlocked==["p9"] and scene.profile.checkpoint.is_empty() and scene.profile.history.is_empty(),"Practice returns to the garage with unchanged profile"):
  return false
 if not await move_to(-6.5):
  return false
 await interact(Vector3(0,0.7,-8.2))
 if not check(scene.ui.find_child("StartExpedition",true,false)!=null,"Garage airlock opens normal briefing"):
  return false
 var start: Button=scene.ui.find_child("StartExpedition",true,false)
 var settings:=ConfigFile.new()
 if not check(start.text==scene.loc("Begin descent") and settings.load(scene.settings_path)==OK and settings.get_value("onboarding","tutorial_complete",false),"Training records completion before the garage airlock"):
  return false
 start.grab_focus()
 await key(KEY_ENTER)
 if not check(scene.in_run and scene.sector==1 and scene.run_state.weapon=="p9" and scene.run_state.cards.is_empty() and scene.run_state.credits==100,"First expedition starts with original profile equipment and resources"):
  return false
 var checkpoint: Dictionary=scene.profile.checkpoint.duplicate(true)
 var saved_profile:=FileAccess.get_sha256(scene.store.path)
 if not check(not checkpoint.is_empty() and not saved_profile.is_empty(),"The expedition has a checkpoint on disk before replay"):
  return false
 await key(KEY_ESCAPE)
 if not await button("Exit to previous checkpoint...") or not await button("Confirm exit to menu") or not await button("MainTraining") or not await button("Guided training"):
  return false
 if not await course() or not await shooting(false) or not await supply():
  return false
 await key(KEY_ESCAPE)
 if not await button("Main menu"):
  return false
 if not check(scene.profile.checkpoint==checkpoint and FileAccess.get_sha256(scene.store.path)==saved_profile,"Replaying through A-04 preserves the expedition profile on disk"):
  return false
 var profile_path: String=scene.store.path
 var preferences: String=scene.settings_path
 scene.queue_free()
 await frames()
 scene=load("res://main.tscn").instantiate()
 scene.store.path=profile_path
 scene.settings_path=preferences
 root.add_child(scene)
 await frames()
 var resume:=scene.ui.find_child("MainPrimary",true,false) as Button
 if not check(resume.text==scene.loc("Continue").to_upper(),"Saved expedition takes priority as the main action") or not await button("MainPrimary"):
  return false
 return check(scene.in_run and scene.sector==1 and scene.run_state.weapon=="p9" and scene.run_state.cards.is_empty() and scene.run_state.credits==100,"Continue restores the expedition after the A-04 replay")

func run_test() -> void:
 RenderingServer.render_loop_enabled=false
 var args:=OS.get_cmdline_user_args()
 language=args[0] if not args.is_empty() else "en"
 open_game()
 root.size=Vector2i(1280,720)
 await frames(4)
 var ok:=await route()
 if ok and not failed:
  print("Guided route passed in ",language)
 quit(0 if ok and not failed else 1)
