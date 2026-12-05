extends SceneTree
# Records a launch through the real hub briefing and initial corridor.

var scene: Node
var folder: String
var frame_index:=0

func _initialize() -> void:
 call_deferred("run_test")

func require(ok: bool, detail: String) -> bool:
 if not ok:
  push_error(detail)
  quit(1)
 return ok

func shot() -> void:
 if folder.is_empty(): return
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png(folder.path_join("%04d.png"%frame_index))
 frame_index+=1

func hold(count: int) -> void:
 if folder.is_empty(): return
 for i in range(count): await shot()

func aim_at_airlock() -> bool:
 var hit: Dictionary=scene.ray(2.5)
 return not hit.is_empty() and hit.collider.get_meta("stage",0)==-1

func walk(to_airlock: bool) -> bool:
 Input.action_press("forward")
 for i in range(260):
  await physics_frame
  if (to_airlock and aim_at_airlock()) or (not to_airlock and scene.current_room==1 and scene.player.position.z<-14.3):
   Input.action_release("forward")
   await physics_frame
   return true
  if i%4==0: await shot()
 Input.action_release("forward")
 return false

func run_test() -> void:
 folder=OS.get_environment("FAULT_BELOW_FRAMES")
 if not folder.is_empty():
  if not require(DisplayServer.get_name()!="headless" and DirAccess.make_dir_recursive_absolute(folder)==OK,"Capture directory or display unavailable"): return
  root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
  root.size=Vector2i(960,540)
 scene=preload("res://main.tscn").instantiate()
 scene.settings_path="user://research_entry_walk_settings.cfg"
 scene.store.path="user://research_entry_walk_profile.cfg"
 root.add_child(scene)
 await process_frame
 scene.apply_language("ru")
 scene.profile.checkpoint={}
 scene.build_world(false)
 await physics_frame
 await physics_frame
 await hold(7)
 if not require(await walk(true),"The hub airlock could not be reached"): return
 Input.action_press("interact")
 await physics_frame
 await process_frame
 Input.action_release("interact")
 await process_frame
 var start:=scene.ui.find_child("StartExpedition",true,false) as Button
 var seed_field:=scene.ui.find_child("SeedInput",true,false) as LineEdit
 if not require(start!=null and seed_field!=null and not start.disabled,"Airlock briefing could not start a run"): return
 seed_field.text="121"
 await hold(14)
 start.pressed.emit()
 await physics_frame
 await physics_frame
 if not require(scene.in_run and scene.run_seed==121 and not scene.profile.checkpoint.is_empty(),"Initial checkpoint was not saved"): return
 if not folder.is_empty(): scene.weapon_view.hide()
 await hold(12)
 if not require(await walk(false),"The first research hall could not be reached"): return
 if not require(scene.visited.has(1),"Hall arrival was not registered"): return
 await hold(12)
 print("PASS real briefing, initial checkpoint and hall arrival; captured frames: ",frame_index)
 quit()
