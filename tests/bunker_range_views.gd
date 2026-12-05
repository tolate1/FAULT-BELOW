extends SceneTree
# Fixed cameras in the actual practice scene, with no change to the player test.

const VIEWS=[
 ["spawn",Vector3(0,1.67,3.18),Vector3(-0.15,1.76,-12.1),76.0],
 ["east",Vector3(6.78,1.69,5.08),Vector3(6.81,1.54,-8.10),67.0],
 ["west",Vector3(-6.43,1.67,9.68),Vector3(-6.79,1.94,-7.70),65.0],
 ["target",Vector3(0.90,1.69,-13.21),Vector3(0.20,1.64,-23.43),67.0],
 ["return",Vector3(-0.16,1.71,-1.34),Vector3(-0.14,1.56,6.12),73.0],
 ["east_low",Vector3(6.83,0.97,-2.62),Vector3(6.79,1.09,-10.65),70.0],
]

func _initialize() -> void:
 call_deferred("run_test")

func run_test() -> void:
 var folder:=OS.get_environment("FAULT_BELOW_FRAMES")
 if folder.is_empty() or DisplayServer.get_name()=="headless" or DirAccess.make_dir_recursive_absolute(folder)!=OK:
  push_error("Use an OpenGL window and set a writable FAULT_BELOW_FRAMES")
  quit(1)
  return
 var scene: Node=preload("res://main.tscn").instantiate()
 scene.settings_path="user://bunker_range_views_settings.cfg"
 scene.store.path="user://bunker_range_views_profile.cfg"
 root.add_child(scene)
 await process_frame
 root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
 root.size=Vector2i(1280,720)
 scene.apply_language("ru")
 scene.graphics_shadows=true
 scene.open_practice()
 await physics_frame
 await process_frame
 if not scene.practice_mode:
  push_error("The practice room failed to open")
  quit(2)
  return
 scene.ui.hide()
 if is_instance_valid(scene.weapon_view): scene.weapon_view.hide()
 scene.player.active=false
 scene.player.camera.current=false
 var camera:=Camera3D.new()
 scene.world.add_child(camera)
 camera.current=true
 for view: Array in VIEWS:
  camera.position=view[1]
  camera.look_at(view[2])
  camera.fov=view[3]
  await process_frame
  await RenderingServer.frame_post_draw
  if root.get_texture().get_image().save_jpg(folder.path_join(str(view[0])+".jpg"),0.94)!=OK:
   quit(2)
   return
 print("PASS captured six matching practice views")
 quit()
