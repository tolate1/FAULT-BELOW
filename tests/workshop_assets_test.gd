extends SceneTree

func _initialize() -> void:
 call_deferred("run")

func require(ok: bool, detail: String) -> bool:
 if not ok:
  push_error(detail)
  quit(1)
 return ok

func station_for(scene: Node, stage: int) -> Node3D:
 for station: Node3D in scene.stations:
  if station.get_meta("stage",-1)==stage:
   return station
 return null

func capture(path: String) -> void:
 if OS.get_environment("FAULT_BELOW_CAPTURE")!="1" or DisplayServer.get_name()=="headless":
  return
 await RenderingServer.frame_post_draw
 DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://captures"))
 root.get_texture().get_image().save_png("res://captures/"+path+".png")

func interact_from_entry(scene: Node, stage: int) -> bool:
 var body:=station_for(scene,stage)
 if not require(body!=null and body.has_node("WorkshopV9"),"Original V9 model mounted to "+str(stage)):
  return false
 var art:=body.get_node("WorkshopV9") as Node3D
 if not require(art.scene_file_path.ends_with("/WorkshopBay.glb"),"Housing is the imported GLB, not a proxy"):
  return false
 var yaw:=float(body.get_meta("front_yaw"))
 scene.player.rotation.y=yaw
 scene.player.pitch=-0.16
 scene.player.camera.rotation.x=-0.16
 await physics_frame
 await physics_frame
 var hit: Dictionary=scene.ray(2.5)
 if not require(not hit.is_empty() and hit.collider==body,"Visible cabinet receives the real interaction ray"):
  return false
 if not require(scene.prompt.visible and scene.prompt.text.contains("XP"),"XP and research information remain in the interaction HUD"): return false
 Input.action_press("interact")
 await process_frame
 await physics_frame
 Input.action_release("interact")
 await physics_frame
 await process_frame
 return true

func walk_to(scene: Node, target: Vector3) -> bool:
 Input.action_press("forward")
 for i in range(150):
  var offset: Vector3=(target-scene.player.global_position)*Vector3(1,0,1)
  if offset.length()<0.17:
   Input.action_release("forward")
   await physics_frame
   return true
  scene.player.rotation.y=atan2(-offset.x,-offset.z)
  await physics_frame
 Input.action_release("forward")
 return false

func approach(scene: Node, body: Node3D) -> bool:
 var yaw: float=body.get_meta("front_yaw")
 return await walk_to(scene,body.position+Vector3(0,0,1.77).rotated(Vector3.UP,yaw))

func run() -> void:
 var scene: Node=preload("res://main.tscn").instantiate()
 scene.settings_path="user://workshop_test_settings.cfg"
 scene.store.path="user://workshop_test_profile.cfg"
 root.add_child(scene)
 await process_frame
 scene.profile.checkpoint={}
 scene.profile.xp=1000
 scene.apply_language("ru")
 scene.show_menu()
 await process_frame
 var cabinet_count:=0
 for station: Node3D in scene.stations:
  if station.has_node("WorkshopV9"):
   cabinet_count+=1
 if not require(cabinet_count==2,"Exactly two V9 cabinets in the title backdrop"):
  return
 scene.build_world(false)
 await physics_frame
 if not require(scene.stations.size()==17,"All hub stations retained"):
  return
 var card_art:=station_for(scene,100).get_node("WorkshopV9")
 var blueprint_art:=station_for(scene,0).get_node("WorkshopV9")
 var card_preview:=card_art.get_node("OfferWindow/Preview") as Node3D
 var blueprint_preview:=blueprint_art.get_node("OfferWindow/Preview") as Node3D
 if not require(card_preview.visible and blueprint_preview.visible,"Both in-world offers have a lit preview"):
  return
 if not require(not card_art.has_node("Cost") and not blueprint_art.has_node("Offer") and card_preview.find_child("Card",true,false)!=null and blueprint_preview.find_child("Blueprint",true,false)!=null,"Only a card and schematic occupy the two bays"): return
 if not require(await walk_to(scene,Vector3(-1.1,0,0.40)) and await walk_to(scene,Vector3(-3.2,0,-0.73)),"Playable route from spawn to the workshop"): return
 if not require(await approach(scene,station_for(scene,100)),"Card stand reachable from the workshop approach"): return
 if not await interact_from_entry(scene,100): return
 if not require(scene.profile.card_level==1 and scene.profile.xp==975,"Cards cabinet performs one research purchase"):
  return
 if not require(await approach(scene,station_for(scene,0)),"Move between the two cabinets without obstruction"): return
 if not await interact_from_entry(scene,0): return
 if not require(scene.profile.level(0)==1 and scene.profile.xp==925,"Blueprint cabinet performs one blueprint purchase"):
  return
 if not require(scene.card_gates[1].position.y<2.0 and scene.gates[1].position.y<2.0,"Later gates are not unlocked prematurely"):
  return
 var restored=load("res://src/progression.gd").new()
 if not require(scene.store.load_profile(restored) and restored.xp==925 and restored.card_level==1 and restored.level(0)==1,"Both purchases persisted"):
  return
 while scene.profile.card_stage_level(0)<load("res://src/card_catalog.gd").RESEARCH[0].size():
  if not require(scene.research_card(0),"Complete the first card workshop"):
   return
 if not require(not card_preview.visible and blueprint_preview.visible,"Only the completed cabinet hides its preview"):
  return
 print("PASS original V9 workshop GLBs, real station collisions, XP purchases, saved unlocks and live shelf previews")
 root.remove_child(scene)
 scene.queue_free()
 await process_frame
 quit()
