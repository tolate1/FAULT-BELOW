extends SceneTree

const CHECKPOINT=preload("res://src/checkpoint.gd")
const CACHE=preload("res://src/reward_cache.gd")
const TEST_PROFILE="user://prematch_regression.cfg"

func _initialize() -> void:
 call_deferred("run_test")

func require(ok: bool, detail: String) -> bool:
 if not ok:
  push_error(detail)
  quit(1)
 return ok

func find_button(node: Node, title: String) -> Button:
 if node is Button and node.text==title:
  return node
 for child in node.get_children():
  var match_button:=find_button(child,title)
  if match_button!=null:
   return match_button
 return null

func capture(path: String) -> void:
 if OS.get_environment("FAULT_BELOW_CAPTURE")!="1" or DisplayServer.get_name()=="headless":
  return
 await RenderingServer.frame_post_draw
 DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://captures"))
 root.get_texture().get_image().save_png("res://captures/"+path+".png")

func walk(scene: Node, action: String, axis: Vector3, goal: float) -> bool:
 var advance: float=signf(goal-scene.player.position.dot(axis))
 Input.action_press(action)
 for step in range(160):
  await physics_frame
  if (scene.player.position.dot(axis)-goal)*advance>=0:
   Input.action_release(action)
   await physics_frame
   return true
 Input.action_release(action)
 return false

func aim(scene: Node, yaw: float, pitch: float=0.0) -> void:
 scene.player.rotation.y=yaw
 scene.player.pitch=pitch
 scene.player.camera.rotation.x=pitch

func sees_stage(scene: Node, stage: int) -> bool:
 var hit: Dictionary=scene.ray(2.5)
 return not hit.is_empty() and hit.collider.get_meta("stage",-999)==stage

func tap(action: String) -> void:
 Input.action_press(action)
 await physics_frame
 await process_frame
 Input.action_release(action)
 await process_frame

func escape() -> void:
 var event:=InputEventKey.new()
 event.keycode=KEY_ESCAPE
 event.pressed=true
 root.push_input(event,true)
 await process_frame
 var release:=event.duplicate() as InputEventKey
 release.pressed=false
 root.push_input(release,true)

func station_pose(scene: Node) -> Dictionary:
 return {"world":scene.world,"player":scene.player,"at":scene.player.position,
  "yaw":scene.player.rotation.y,"pitch":scene.player.pitch,"light":scene.player.flashlight.visible,
  "class_index":scene.class_index,"checkpoint":scene.profile.checkpoint.duplicate(true)}

func same_station_pose(scene: Node, pose: Dictionary) -> bool:
 return scene.world==pose.world and scene.player==pose.player and scene.player.position.distance_to(pose.at)<0.035 and \
  is_equal_approx(scene.player.rotation.y,pose.yaw) and is_equal_approx(scene.player.pitch,pose.pitch) and \
  scene.player.flashlight.visible==pose.light and scene.class_index==pose.class_index and scene.profile.checkpoint==pose.checkpoint

func exercise_service_wing(scene: Node) -> bool:
 # Walk the labeled side corridor from the central aisle to the service stations.
 aim(scene,0)
 if not await walk(scene,"back",Vector3.BACK,1.58):
  return false
 if not await walk(scene,"right",Vector3.RIGHT,5.87):
  return false
 aim(scene,-1.13,-0.22)
 if not sees_stage(scene,107):
  return false
 var before:=station_pose(scene)
 await tap("interact")
 if not is_instance_valid(scene.hub_station_overlay) or scene.player.active or not same_station_pose(scene,before):
  return false
 var tabs:=find_button(scene.hub_station_overlay,scene.loc("Classes"))
 if tabs==null:
  return false
 tabs.pressed.emit()
 await process_frame
 if not same_station_pose(scene,before):
  return false
 await capture("prematch-archive-ru")
 await escape()
 if not scene.player.active or is_instance_valid(scene.hub_station_overlay) or not same_station_pose(scene,before):
  return false
 aim(scene,0)
 if not await walk(scene,"left",Vector3.RIGHT,0.0):
  return false
 return true


func exercise_arrival_end(scene: Node) -> bool:
 if not scene.world.has_node("BunkerPresentation/ArrivalBay"): return false
 aim(scene,PI)
 if not await walk(scene,"forward",Vector3.BACK,5.55): return false
 var hit: Dictionary=scene.ray(2.5)
 # The visible arrival leaves front the existing rear wall; unlike the
 # expedition airlock they do not introduce a new station or action.
 if hit.is_empty() or hit.collider.has_meta("stage"): return false
 aim(scene,0)
 return await walk(scene,"forward",Vector3.BACK,3.0)

func exercise_zones(scene: Node) -> bool:
 # From spawn, enter the workshop and face the two original cabinets.
 if not await walk(scene,"forward",Vector3.BACK,-0.37): return false
 if not await walk(scene,"left",Vector3.RIGHT,-4.13): return false
 if not await walk(scene,"forward",Vector3.BACK,-1.15): return false
 aim(scene,0,-0.13)
 if not sees_stage(scene,0): return false
 await capture("prematch-workshop-ru")
 if not await walk(scene,"left",Vector3.RIGHT,-5.66): return false
 aim(scene,0,-0.13)
 if not sees_stage(scene,100) or scene.card_gates[1].position.y>=2.0: return false
 if not await walk(scene,"back",Vector3.BACK,-0.37): return false
 if not await walk(scene,"right",Vector3.RIGHT,0.0): return false
 if not await walk(scene,"forward",Vector3.BACK,-3.36): return false
 if not await walk(scene,"right",Vector3.RIGHT,3.75): return false
 aim(scene,0.34,-0.35)
 if not sees_stage(scene,-8): return false
 var agent:=scene.ray(2.5).collider as Node3D
 var readout:=agent.find_child("AgentReadout",true,false) as Label3D
 if readout==null or readout.text.is_empty(): return false
 await capture("prematch-agent-ru")
 var old_readout:=readout.text
 var armor:=agent.find_child("ArmorValue",true,false) as Label3D
 if armor==null or armor.text!="ARM 25": return false
 Input.action_press("cycle")
 await process_frame
 await physics_frame
 Input.action_release("cycle")
 await physics_frame
 if readout.text==old_readout or armor.text!="ARM 40": return false
 aim(scene,0)
 if not await walk(scene,"left",Vector3.RIGHT,0.0): return false
 if not await walk(scene,"back",Vector3.BACK,0.10): return false
 if not await walk(scene,"right",Vector3.RIGHT,1.52): return false
 aim(scene,-PI*0.5,-0.10)
 if not sees_stage(scene,113): return false
 var hatch:=scene.ray(2.5).collider as Node3D
 if not hatch.has_node("RewardsHatch"): return false
 await capture("prematch-rewards-ru")
 var before:=station_pose(scene)
 scene.profile.challenge_progress["airborne"]=5
 var xp: int=scene.profile.xp
 await tap("interact")
 if not is_instance_valid(scene.hub_station_overlay) or scene.player.active or not same_station_pose(scene,before): return false
 var claim:=scene.hub_station_overlay.find_child("ClaimChallenge_airborne",true,false) as Button
 if claim==null or claim.disabled: return false
 claim.pressed.emit()
 await process_frame
 await process_frame
 var claimed:=scene.hub_station_overlay.find_child("ClaimChallenge_airborne",true,false) as Button
 if claimed==null or not claimed.disabled or scene.profile.xp!=xp+40 or not same_station_pose(scene,before): return false
 Input.action_press("forward")
 for i in range(8):
  await physics_frame
 Input.action_release("forward")
 if not same_station_pose(scene,before): return false
 await capture("prematch-rewards-panel-ru")
 var back:=find_button(scene.hub_station_overlay,scene.loc("Back"))
 if back==null: return false
 back.pressed.emit()
 await physics_frame
 if not scene.player.active or not same_station_pose(scene,before): return false
 aim(scene,0)
 if not await walk(scene,"left",Vector3.RIGHT,0.0): return false
 return scene.stations.size()==17 and scene.profile.checkpoint.is_empty()
func run_test() -> void:
 var scene = preload("res://main.tscn").instantiate()
 scene.settings_path="user://prematch_regression_controls.cfg"
 scene.store.path=TEST_PROFILE
 root.add_child(scene)
 await process_frame
 for suffix in ["",".tmp",".bak"]:
  var path:=ProjectSettings.globalize_path(TEST_PROFILE+suffix)
  if FileAccess.file_exists(path):
   DirAccess.remove_absolute(path)
 for language in ["ru","en"]:
  scene.profile.checkpoint={}
  scene.apply_language(language)
  scene.show_menu()
  await process_frame
  var enter:=find_button(scene.ui,scene.loc("Enter hub"))
  if not require(enter!=null,"Missing hub entry"): return
  enter.pressed.emit()
  await physics_frame
  await physics_frame
  if not require(scene.world.has_node("BunkerPresentation"),"Missing bunker art"): return
  if not require(scene.stations.size()==17 and scene.profile.checkpoint.is_empty(),"Hub station set changed unexpectedly"): return
  if language=="ru":
   await capture("prematch-hub-ru")
   if not require(await exercise_arrival_end(scene),"Arrival wall and return route failed"): return
   if not require(await exercise_zones(scene),"Workshop / agent / rewards route failed"): return
   if not require(await exercise_service_wing(scene),"Service passage or archive round trip failed"): return
  Input.action_press("forward")
  var hit: Dictionary={}
  for i in range(160):
   await physics_frame
   hit=scene.ray(2.5)
   if not hit.is_empty() and hit.collider.get_meta("stage",0)==-1:
    break
  Input.action_release("forward")
  if not require(not hit.is_empty() and hit.collider.get_meta("stage",0)==-1,"Walking from spawn never reached the airlock"): return
  await physics_frame
  await physics_frame
  if not require(scene.prompt.visible and scene.prompt.text.contains(scene.loc("Prepare expedition")),"Localized airlock prompt not visible"): return
  scene.player.toggle_flashlight()
  var briefing_pose:=station_pose(scene)
  await tap("interact")
  if not require(is_instance_valid(scene.hub_station_overlay) and not scene.player.active and same_station_pose(scene,briefing_pose),"Briefing replaced or moved the bunker"): return
  await escape()
  if not require(not is_instance_valid(scene.hub_station_overlay) and scene.player.active and same_station_pose(scene,briefing_pose),"Esc did not return to the same airlock and view"): return
  await tap("interact")
  var start:=scene.ui.find_child("StartExpedition",true,false) as Button
  if not require(start!=null and not start.disabled and scene.briefing_from_hub,"Interacting with airlock failed to open briefing"): return
  if language=="ru":
   await capture("prematch-briefing-ru")
  var field:=scene.ui.find_child("SeedInput",true,false) as LineEdit
  field.text="121"
  start.pressed.emit()
  await physics_frame
  await process_frame
  if not require(scene.in_run and scene.run_seed==121 and CHECKPOINT.valid(scene.profile.checkpoint) and not scene.profile.checkpoint.is_empty(),"Briefing did not start a saved expedition"): return
  # Trigger a normal reward and check the HUD delta against the actual wallet.
  var cache:=CACHE.new()
  cache.room_id=0
  cache.reward="credits"
  scene.world.add_child(cache)
  cache.position=scene.layout.center(0)+Vector3(3.0,0.0,0)
  scene.stations.append(cache)
  scene.cleared[0]=true
  var balance: int=scene.run_state.credits
  if not require(scene.claim_cache(cache),"Could not claim the test cache through the normal economy"): return
  await physics_frame
  await process_frame
  if not require(scene.ability_hud.credit_gain==scene.run_state.credits-balance and scene.ability_hud.credit_left>0.0,"Credit notification did not match the live credit gain"): return
  if language=="ru":
   await capture("prematch-reward-hud-ru")
  Input.action_press("map")
  await physics_frame
  await process_frame
  Input.action_release("map")
  var map_center: Vector2=scene.floor_map.position+scene.floor_map.size*scene.floor_map.scale*0.5
  if not require(scene.floor_map.expanded and not scene.crosshair.visible and map_center.is_equal_approx(root.get_visible_rect().size*0.5),"Expanded map is not centered or hides incorrectly"): return
  var before_map_ammo: int=scene.weapon.magazine
  Input.action_press("fire")
  await physics_frame
  await process_frame
  Input.action_release("fire")
  if not require(scene.weapon.magazine==before_map_ammo,"Fire consumed ammunition behind the map"): return
  if language=="ru":
   var initial_discovery: Dictionary=scene.visited.duplicate()
   for room in [1,2,5]:
    scene.visited[room]=true
   await physics_frame
   await capture("prematch-map-ru")
   scene.visited.clear()
   scene.visited.merge(initial_discovery)
  var esc:=InputEventKey.new()
  esc.keycode=KEY_ESCAPE
  esc.pressed=true
  root.push_input(esc,true)
  await process_frame
  var release:=InputEventKey.new()
  release.keycode=KEY_ESCAPE
  release.pressed=false
  root.push_input(release,true)
  if not require(not scene.floor_map.expanded and scene.crosshair.visible and not scene.paused,"Escape should close the sector map without pausing"): return
  scene.hp=18
  scene.weapon.magazine=1
  await physics_frame
  await process_frame
  if not require(scene.ability_hud.low_ammo and scene.ability_hud.status_text.contains(scene.loc("RELOAD")),"Low ammo cue is missing"): return
  if not require(scene.heading.text.contains("0/2"),"Two-room progress not shown in the HUD"): return
  if language=="ru":
   await capture("prematch-hud-ru")
  scene.set_paused(true)
  await process_frame
  var resume:=find_button(scene.pause_overlay,scene.loc("Resume"))
  if not require(resume!=null and scene.paused and not scene.player.active,"Pause did not stop input"): return
  if language=="ru":
   await capture("prematch-pause-ru")
  resume.pressed.emit()
  if not require(not scene.paused and scene.player.active,"Resume did not restore input"): return
  scene.finish_run(false,"abandoned")
  await process_frame
  var return_to_hub:=find_button(scene.ui,scene.loc("Return to hub"))
  var details:=find_button(scene.ui,scene.loc("View full expedition record"))
  if not require(return_to_hub!=null and details!=null and scene.ended and scene.profile.checkpoint.is_empty(),"Results menu missing saved run actions"): return
  if language=="ru":
   await capture("prematch-results-ru")
  return_to_hub.pressed.emit()
  await physics_frame
  if not require(not scene.in_run and scene.stations.size()==17,"Could not return to the bunker from results"): return
  if language=="ru":
   # Verify both result styles with a deterministic completed-run fixture.
   scene.build_world(true,121)
   await physics_frame
   scene.completed_sectors=3
   scene.sector=3
   scene.finish_run(true,"evacuated")
   await process_frame
   var victory:=find_button(scene.ui,scene.loc("Return to hub"))
   if not require(victory!=null and victory.theme_type_variation=="BunkerVictory","Victory should display the amber return action"): return
   await capture("prematch-victory-ru")
   victory.pressed.emit()
   await physics_frame
   scene.open_tutorial()
   await physics_frame
   await process_frame
   if not require(scene.tutorial_active and scene.ability_hud.training_display and scene.tutorial_banner.text.contains(scene.tutorial_key("forward")),"Guided training does not present its own movement prompt"): return
   await capture("prematch-training-ru")
 print("PASS bunker walk: workshop, agent, rewards, service wing, archive, airlock, same-position overlays, checkpoint and expedition HUD (RU + EN)")
 quit()
