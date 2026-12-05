extends SceneTree

var scene: Node
var folder: String

func _initialize() -> void:
 call_deferred("run_test")

func require(ok: bool, detail: String) -> bool:
 if not ok:
  push_error(detail)
  quit(1)
 return ok

func aim(yaw: float, pitch: float) -> void:
 scene.player.rotation.y=yaw
 scene.player.pitch=pitch
 scene.player.camera.rotation.x=pitch

func sees(id: int) -> bool:
 var hit: Dictionary=scene.ray(2.5)
 return not hit.is_empty() and hit.collider.get_meta("stage",-999)==id

func tap_interact() -> void:
 Input.action_press("interact")
 await physics_frame
 await process_frame
 Input.action_release("interact")
 await process_frame
 await physics_frame

func same_pose(expected: Dictionary) -> bool:
 return not scene.practice_mode and is_instance_valid(scene.player) and scene.player.position.distance_to(expected.position)<0.035 and \
  is_equal_approx(scene.player.rotation.y,expected.yaw) and is_equal_approx(scene.player.pitch,expected.pitch) and \
  scene.player.flashlight_enabled==expected.flashlight and scene.class_index==expected.class_index

func snap(key: String) -> void:
 if folder.is_empty(): return
 await process_frame
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_jpg(folder.path_join(key+".jpg"),0.94)

func run_test() -> void:
 folder=OS.get_environment("FAULT_BELOW_FRAMES")
 if not folder.is_empty():
  if not require(DisplayServer.get_name()!="headless" and DirAccess.make_dir_recursive_absolute(folder)==OK,"Capture needs a writable folder and OpenGL"): return
  root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
  root.size=Vector2i(1280,720)
 scene=preload("res://main.tscn").instantiate()
 scene.settings_path="user://practice_roundtrip_settings.cfg"
 scene.store.path="user://practice_roundtrip_profile.cfg"
 root.add_child(scene)
 await process_frame
 scene.apply_language("ru")
 scene.build_world(true,42421)
 if not require(not scene.profile.checkpoint.is_empty(),"Fixture did not create an existing checkpoint"): return
 var checkpoint: Dictionary=scene.profile.checkpoint.duplicate(true)
 scene.build_world(false)
 var xp: int=scene.profile.xp
 scene.player.position=Vector3(5.88,0.04,5.50)
 scene.player.toggle_flashlight()
 scene.class_index=1
 aim(-PI*0.5,-0.16)
 for i in range(8): await physics_frame
 if not require(sees(108),"Range terminal is missing"): return
 var pose: Dictionary={"position":scene.player.position,"yaw":scene.player.rotation.y,"pitch":scene.player.pitch,
   "flashlight":scene.player.flashlight_enabled,"class_index":scene.class_index}
 await snap("terminal-before")
 await tap_interact()
 if not require(scene.practice_mode and not scene.practice_return.is_empty(),"Range did not record the originating terminal"): return
 if not require(is_instance_valid(scene.practice_hud) and not scene.heading.visible,"New practice overlay is missing"): return
 scene.set_paused(true)
 var leave:=scene.pause_overlay.find_child("LeavePractice",true,false) as Button
 if not require(leave!=null and leave.text==scene.loc("Return to service wing"),"Pause shows the wrong return action"): return
 await snap("pause-return")
 leave.pressed.emit()
 for i in range(3): await physics_frame
 if not require(same_pose(pose),"Pause return changed pose: "+str([scene.player.position,scene.player.rotation.y,scene.player.pitch,scene.player.flashlight_enabled,scene.class_index,pose])): return
 if not require(sees(108),"Returned to the right pose but the terminal is not targetable: "+str(scene.ray(2.5))): return
 await snap("terminal-after")
 await tap_interact()
 if not require(scene.practice_mode,"Could not reopen training"): return
 scene.player.position=Vector3(0,0.04,5.03)
 aim(PI,-0.24)
 for i in range(8): await physics_frame
 if not require(sees(109) and scene.prompt.text.contains(scene.loc("Return to service wing")),"Physical exit has the wrong destination"): return
 await snap("exit-prompt")
 await tap_interact()
 if not require(same_pose(pose),"Physical exit did not restore the service wing"): return
 if not require(scene.profile.xp==xp and scene.profile.checkpoint==checkpoint,"Training return modified permanent progress"): return
 scene.show_menu()
 scene.open_practice()
 if not require(scene.practice_mode and scene.practice_return.is_empty(),"Menu entry inherited a stale service return"): return
 scene.set_paused(true)
 leave=scene.pause_overlay.find_child("LeavePractice",true,false) as Button
 if not require(leave!=null and leave.text==scene.loc("Main menu"),"Menu practice has the wrong return destination"): return
 leave.pressed.emit()
 await process_frame
 if not require(not scene.practice_mode and not is_instance_valid(scene.player),"Menu practice did not return to the title"): return
 print("PASS pause and physical exit restore service pose, flashlight and class; direct practice still exits to title")
 quit()
