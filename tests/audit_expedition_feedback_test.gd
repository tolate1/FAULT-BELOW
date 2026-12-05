extends SceneTree
# Regression: remapped keys in the expedition heading and repeated save errors.
func _initialize() -> void:
 call_deferred("run_test")
func check(ok: bool, detail: String) -> bool:
 if not ok:
  push_error(detail)
  quit(1)
 return ok
func run_test() -> void:
 var scene = preload("res://main.tscn").instantiate()
 var prefix: String="user://fault_audit_%d_%d"%[OS.get_process_id(),Time.get_ticks_usec()]
 if not check(DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(prefix))==OK,"Isolated save location"): return
 scene.settings_path=prefix+"/controls.cfg"
 scene.store.path=prefix+"/profile.cfg"
 root.add_child(scene)
 await process_frame
 scene.apply_language("ru")
 scene.control_keys["interact"]=KEY_Y
 scene.control_keys["map"]=KEY_U
 scene.install_bindings()
 scene.build_world(true,121)
 await physics_frame
 await physics_frame
 for attempt in range(90):
  if scene.safe_save_reason().is_empty(): break
  await physics_frame
 var heading: String=scene.build_run_heading()
 if not check(heading.contains("Y — взаимодействие") and heading.contains("U — карта"),"Expedition heading displays translated, rebound inputs: "+heading): return
 if not check(scene.confirmation_hint(true)=="Y ещё раз: подтвердить" and scene.confirmation_hint(false)=="Требуется подтверждение" and scene.localized_status("Press E again to confirm purchase")=="Нажмите Y ещё раз для подтверждения покупки","Confirmation labels reflect the user binding in Russian"): return
 var initial: Dictionary=scene.profile.checkpoint.duplicate(true)
 var path: String=scene.store.path
 var stored:=FileAccess.get_file_as_string(path)
 if not check(not initial.is_empty() and not stored.is_empty() and scene.safe_save_reason().is_empty(),"Safe starting room with persisted checkpoint: "+scene.safe_save_reason()): return
 scene.set_paused(true)
 scene.store.path=prefix+"/missing/profile.cfg"
 for attempt in range(3):
  scene.save_and_exit()
 var feedback:=scene.pause_overlay.find_child("SaveFeedback",true,false) as Label
 if not check(scene.paused and scene.in_run and not scene.ended and scene.profile.checkpoint==initial and FileAccess.get_file_as_string(path)==stored,"Failed safe exit never destroys the previous save or changes scenes"): return
 if not check(is_instance_valid(feedback) and feedback.text==scene.loc("Save failed; previous checkpoint retained") and scene.pause_overlay.find_children("SaveFeedback","Label",true,false).size()==1,"Repeated failure updates one localized label"): return
 scene.store.path=path
 scene.save_and_exit()
 await process_frame
 await process_frame
 if not check(not scene.in_run and scene.profile.checkpoint.version==2,"Successful retry saves safe checkpoint and exits"): return
 scene.resume_checkpoint()
 await physics_frame
 await process_frame
 if not check(scene.in_run and scene.run_seed==121,"Resume works from newly persisted safe checkpoint"): return
 print("PASS remapped RU HUD, repeated save errors, persisted safe exit and resume")
 quit()
