extends SceneTree
# Traverse the actual obstacle course with game inputs. Optional MP4 source
# frames are recorded from the player's own camera, not an animation path.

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
 var path:=folder.path_join("%04d.png"%frame_index)
 root.get_texture().get_image().save_png(path)
 frame_index+=1

func hold(count: int) -> void:
 if folder.is_empty(): return
 for i in range(count):
  await shot()

func move(action: String, axis: Vector3, destination: float) -> bool:
 var direction: float=signf(destination-scene.player.position.dot(axis))
 Input.action_press(action)
 for i in range(260):
  await physics_frame
  if (scene.player.position.dot(axis)-destination)*direction>=0:
   Input.action_release(action)
   await physics_frame
   return true
  if i%4==0: await shot()
 Input.action_release(action)
 return false

func run_test() -> void:
 folder=OS.get_environment("FAULT_BELOW_FRAMES")
 if not folder.is_empty():
  if not require(DisplayServer.get_name()!="headless" and DirAccess.make_dir_recursive_absolute(folder)==OK,"Capture directory or display unavailable"): return
  root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
  root.size=Vector2i(960,540)
 scene=preload("res://main.tscn").instantiate()
 scene.settings_path="user://bunker_range_run_settings.cfg"
 scene.store.path="user://bunker_range_run_profile.cfg"
 root.add_child(scene)
 await process_frame
 scene.apply_language("ru")
 scene.open_practice()
 await physics_frame
 await physics_frame
 if not require(scene.practice_mode and not scene.in_run and scene.practice_targets.size()==3,"Did not enter independent practice"): return
 var art: Node=scene.world.get_node("PracticePresentation")
 if not require(art.find_children("*","CollisionObject3D",true,false).is_empty(),"Presentation added unexpected collision"): return
 if not folder.is_empty(): scene.weapon_view.hide()
 var progress_snapshot: Array=[scene.profile.xp,scene.profile.checkpoint.duplicate(true),scene.profile.history.duplicate(true)]
 await hold(14)
 if not require(await move("right",Vector3.RIGHT,6.78),"Cannot enter the obstacle lane from spawn"): return
 if not require(scene.course_step==1,"The original start marker no longer registers"): return
 await hold(8)
 if not require(await move("forward",Vector3.BACK,0.82),"Cannot reach the hurdle"): return
 Input.action_press("forward")
 Input.action_press("jump")
 await physics_frame
 await process_frame
 Input.action_release("jump")
 if not require(await move("forward",Vector3.BACK,-2.62) and scene.course_step==2,"Hurdle did not register through real movement"): return
 Input.action_press("crouch")
 if not require(await move("forward",Vector3.BACK,-6.98) and scene.course_step==3,"Crouch gate did not register"): return
 Input.action_release("crouch")
 if not require(await move("forward",Vector3.BACK,-21.55) and scene.course_step==5 and scene.course_best>0.0,"Ramp and finish no longer register"): return
 await hold(15)
 var unchanged: Array=[scene.profile.xp,scene.profile.checkpoint,scene.profile.history]
 if not require(unchanged==progress_snapshot,"Practice modified permanent progress"): return
 print("PASS real obstacle start, jump, crouch gate, ramp, finish and profile isolation; captured frames: ",frame_index)
 quit()
