extends SceneTree
# Same seeded room positions for both versions; no renderer post-processing.
const Modules=preload("res://src/room_modules.gd")

func _initialize() -> void:
 call_deferred("run_test")

func run_test() -> void:
 var folder:=OS.get_environment("FAULT_BELOW_FRAMES")
 if folder.is_empty() or DisplayServer.get_name()=="headless" or DirAccess.make_dir_recursive_absolute(folder)!=OK:
  push_error("Use an OpenGL window and set a writable FAULT_BELOW_FRAMES")
  quit(1)
  return
 var scene: Node=preload("res://main.tscn").instantiate()
 scene.settings_path="user://research_entry_views_settings.cfg"
 scene.store.path="user://research_entry_views_profile.cfg"
 root.add_child(scene)
 await process_frame
 root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
 root.size=Vector2i(1280,720)
 scene.apply_language("ru")
 scene.graphics_shadows=true
 scene.build_world(true,121)
 await physics_frame
 await process_frame
 if not scene.in_run or scene.sector!=1:
  push_error("The first sector failed to open")
  quit(2)
  return
 scene.ui.hide()
 scene.player.active=false
 scene.player.camera.current=false
 if is_instance_valid(scene.weapon_view): scene.weapon_view.hide()
 var camera:=Camera3D.new()
 scene.world.add_child(camera)
 camera.current=true
 var cover: Dictionary=Modules.cover(scene.layout.rooms[1].variant,1,scene.geometry_version)[0]
 var focus: Vector3=scene.layout.center(1)+cover.position
 var towards_middle: Vector3=(scene.layout.center(1)-focus)*Vector3(1,0,1)
 towards_middle=towards_middle.normalized()
 var views: Array=[
  ["spawn",Vector3(0,1.67,3.10),Vector3(-0.15,1.80,-6.8),71.0],
  ["rear",Vector3(1.59,1.66,-0.41),Vector3(-0.90,1.78,6.52),71.0],
  ["passage",Vector3(-0.15,1.65,-8.58),Vector3(0.10,1.79,-17.35),69.0],
  ["reverse",Vector3(0.68,1.66,-14.22),Vector3(-0.18,1.71,-4.89),70.0],
  ["hall",Vector3(1.34,1.67,-15.08),Vector3(0.17,1.65,-25.1),73.0],
  ["cover",Vector3(focus.x,1.70,focus.z)+towards_middle*3.18,Vector3(focus.x,1.03,focus.z),66.0],
 ]
 for view: Array in views:
  camera.position=view[1]
  camera.look_at(view[2])
  camera.fov=view[3]
  await process_frame
  await RenderingServer.frame_post_draw
  if root.get_texture().get_image().save_jpg(folder.path_join(str(view[0])+".jpg"),0.94)!=OK:
   quit(2)
   return
 print("PASS captured six seeded views of the first sector")
 quit()
