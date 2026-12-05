extends SceneTree

func _initialize() -> void:
 call_deferred("run")

func check(ok: bool, detail: String) -> bool:
 if not ok:
  push_error(detail)
  quit(1)
 return ok

func control(scene: Node, id: String) -> Control:
 return scene.ui.find_child(id,true,false) as Control

func settle() -> void:
 for i in range(3):
  await process_frame

func click(target: Control) -> void:
 for down in [true,false]:
  var event:=InputEventMouseButton.new()
  event.button_index=MOUSE_BUTTON_LEFT
  event.position=target.get_global_rect().get_center()
  event.global_position=event.position
  event.pressed=down
  root.push_input(event,true)
  await process_frame

func press_enter() -> void:
 for down in [true,false]:
  var event:=InputEventKey.new()
  event.keycode=KEY_ENTER
  event.pressed=down
  root.push_input(event,true)
  await process_frame

func capture(file: String) -> void:
 if OS.get_environment("FAULT_BELOW_CAPTURE")!="1" or DisplayServer.get_name()=="headless":
  return
 await RenderingServer.frame_post_draw
 DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://captures"))
 root.get_texture().get_image().save_png("res://captures/"+file+".png")

func title_ready(scene: Node) -> bool:
 return is_instance_valid(scene.world) and scene.world.name=="TitleBunker" and scene.player==null and root.get_camera_3d().name=="TitleCamera" and Input.mouse_mode==Input.MOUSE_MODE_VISIBLE

func run() -> void:
 var scene: Node=preload("res://main.tscn").instantiate()
 scene.settings_path="user://title_regression_controls.cfg"
 scene.store.path="user://title_regression_profile.cfg"
 root.add_child(scene)
 await settle()
 scene.profile.checkpoint={}
 root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
 for locale in ["ru","en"]:
  scene.apply_language(locale)
  scene.show_menu()
  await settle()
  if not check(title_ready(scene),"Title only renders the bunker, not gameplay"): return
  if not check(root.gui_get_focus_owner()==control(scene,"EnterHub"),"Fresh title focuses Enter hub"): return
  for resolution in [Vector2i(1280,720),Vector2i(800,480),Vector2i(2560,1080)]:
   root.size=resolution
   await settle()
   var bounds:=root.get_visible_rect()
   if not check(bounds.size==Vector2(resolution),"Actual viewport "+str(resolution)): return
   if not check(bounds.encloses(control(scene,"MainMenuTerminal").get_global_rect()),"Menu panel fits "+str(resolution)): return
   if not check(bounds.encloses(control(scene,"QuitGame").get_global_rect()),"All normal actions fit "+str(resolution)): return
   if locale=="ru" or resolution==Vector2i(1280,720):
    await capture("title-%s-%dx%d"%[locale,resolution.x,resolution.y])
    if locale=="ru" and resolution==Vector2i(1280,720) and OS.get_environment("FAULT_BELOW_CAPTURE")=="1":
     scene.ui.hide()
     await process_frame
     await capture("title-bunker-clean-ru")
     scene.ui.show()
     scene.graphics_shadows=true
     scene.apply_graphics_settings()
     await process_frame
     var accents: Array[Node]=scene.world.find_children("*","SpotLight3D",true,false)
     if not check(accents.size()>=6 and (accents[0] as SpotLight3D).shadow_enabled,"Balanced graphics enables the bunker light shadows"): return
     scene.ui.hide()
     await process_frame
     await capture("title-bunker-balanced-ru")
     scene.ui.show()
     scene.graphics_shadows=false
     scene.apply_graphics_settings()
 root.size=Vector2i(1280,720)
 await settle()
 # Route the real menu signals, including a mouse click at the actual button.
 await click(control(scene,"OpenSettings"))
 if not check(control(scene,"ControlFOV")!=null and not is_instance_valid(scene.world),"Settings opened by mouse; preview unloaded"): return
 scene.settings_back()
 await settle()
 if not check(title_ready(scene),"Back from settings restores backdrop"): return
 for route in ["NewExpedition","OpenTraining","OpenGuided","OpenChallenges","OpenRecords","OpenArchive"]:
  control(scene,route).pressed.emit()
  await settle()
  if not check(control(scene,"MainMenuTerminal")==null and (scene.world==null or scene.world.name!="TitleBunker"),route+" leaves the title"): return
  scene.show_menu()
  await settle()
 await press_enter()
 if not check(is_instance_valid(scene.player) and not scene.in_run and scene.stations.size()==17,"Enter activates the focused action and loads a playable bunker"): return
 scene.build_world(true,121)
 await settle()
 var saved: Dictionary=scene.profile.checkpoint.duplicate(true)
 if not check(not saved.is_empty() and saved.seed==121,"Real expedition produced a checkpoint"): return
 scene.apply_language("ru")
 scene.show_menu()
 await settle()
 if not check(root.gui_get_focus_owner()==control(scene,"ResumeExpedition") and control(scene,"CheckpointSummary").text.contains("121"),"Saved expedition retains resume and details"): return
 await capture("title-checkpoint-ru")
 control(scene,"EnterHub").pressed.emit()
 await settle()
 if not check(is_instance_valid(scene.player) and not scene.in_run and saved==scene.profile.checkpoint,"Saved run does not block entry to hub or get replaced"): return
 scene.show_briefing(true)
 await settle()
 if not check(control(scene,"ResumeFromAirlock")!=null and control(scene,"StartExpedition").disabled and saved==scene.profile.checkpoint,"Airlock offers safe continuation"): return
 control(scene,"ResumeFromAirlock").pressed.emit()
 await settle()
 if not check(scene.in_run and scene.run_seed==121,"Resume through real hub airlock panel"): return
 scene.show_menu()
 await settle()

 control(scene,"ReplaceExpedition").pressed.emit()
 await settle()
 if not check(control(scene,"ClassChoice")!=null and saved==scene.profile.checkpoint,"Replacement opens briefing without deleting the checkpoint"): return
 scene.show_menu()
 await settle()
 control(scene,"DiscardCheckpoint").pressed.emit()
 await settle()
 if not check(root.gui_get_focus_owner()==control(scene,"CancelDiscard") and saved==scene.profile.checkpoint,"Discard prompts without writing; safe action focused"): return
 control(scene,"CancelDiscard").pressed.emit()
 if not check(not control(scene,"ConfirmDiscard").is_visible_in_tree() and saved==scene.profile.checkpoint,"Cancel keeps checkpoint"): return
 control(scene,"ResumeExpedition").pressed.emit()
 await settle()
 if not check(scene.in_run and scene.run_seed==121 and is_instance_valid(scene.player),"Resume restores the saved expedition"): return
 scene.show_menu()
 await settle()
 control(scene,"DiscardCheckpoint").pressed.emit()
 control(scene,"ConfirmDiscard").pressed.emit()
 await settle()
 if not check(scene.profile.checkpoint.is_empty() and control(scene,"EnterHub")!=null and control(scene,"ResumeExpedition")==null,"Confirmed discard returns to fresh menu"): return
 print("Title menu passed: EN/RU, 3 viewport sizes, mouse and keyboard navigation, all routes, safe checkpoint replacement, cancellation, resume and discard")
 root.remove_child(scene)
 scene.queue_free()
 await process_frame
 quit()
