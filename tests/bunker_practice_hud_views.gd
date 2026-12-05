extends SceneTree
# Stable, representative HUD states. The simulation tests separately play
# the lesson and the whole course through real player input.

func _initialize() -> void:
 call_deferred("run_test")

func snap(folder: String, key: String) -> bool:
 for i in range(4): await process_frame
 await RenderingServer.frame_post_draw
 return root.get_texture().get_image().save_jpg(folder.path_join(key+".jpg"),0.94)==OK

func check_layout(scene: Node, needs_track: bool) -> bool:
 var hud: Node=scene.ui.get_node_or_null("PracticeHud")
 if hud==null: return true # v21 baseline for the same visual fixture.
 var summary:=hud.get_node("PracticeSummaryCard") as Control
 var track:=hud.get_node("PracticeCourseCard") as Control
 var viewport:=root.get_visible_rect()
 var box:=summary.get_global_rect()
 if not viewport.encloses(box) or box.end.y>viewport.size.y*0.36:
  push_error("Practice summary obscures the scene")
  return false
 if needs_track and (not track.visible or not viewport.encloses(track.get_global_rect()) or box.intersects(track.get_global_rect())):
  push_error("Course card missing or overlaps the summary")
  return false
 var next:=track.find_child("CourseNext",true,false) as Label
 if needs_track and (next==null or not next.text.contains(scene.tutorial_key("jump"))):
  push_error("Course card does not respect the current jump binding")
  return false
 return true

func run_test() -> void:
 var folder:=OS.get_environment("FAULT_BELOW_FRAMES")
 if folder.is_empty() or DisplayServer.get_name()=="headless" or DirAccess.make_dir_recursive_absolute(folder)!=OK:
  push_error("Use an OpenGL window and set a writable FAULT_BELOW_FRAMES")
  quit(1)
  return
 var scene: Node=preload("res://main.tscn").instantiate()
 scene.settings_path="user://bunker_practice_hud_views_settings.cfg"
 scene.store.path="user://bunker_practice_hud_views_profile.cfg"
 root.add_child(scene)
 await process_frame
 root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
 root.size=Vector2i(1280,720)
 scene.apply_language("ru")
 scene.graphics_shadows=true
 scene.open_practice()
 if not await snap(folder,"free") or not check_layout(scene,false): quit(2); return
 scene.player.position=Vector3(6.78,0.04,-2.62)
 await physics_frame
 scene.course_step=2
 scene.course_time=3.12
 if not await snap(folder,"course"): quit(2); return
 scene.open_tutorial()
 scene.player.position=Vector3(6.8,0.04,1.51)
 scene.tutorial_step=4
 scene.course_step=1
 scene.course_time=1.36
 if not await snap(folder,"guided"): quit(2); return
 root.size=Vector2i(800,480)
 if not await snap(folder,"compact") or not check_layout(scene,true): quit(2); return
 print("PASS rendered free, course, guided and 800×480 practice HUD")
 quit()
