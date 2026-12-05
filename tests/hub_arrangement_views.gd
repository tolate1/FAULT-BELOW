extends SceneTree
# Capture both versions from the same world positions and window.
func _initialize() -> void:
 call_deferred("run_test")
func snap(dir: String, key: String) -> bool:
 await process_frame
 await RenderingServer.frame_post_draw
 return root.get_texture().get_image().save_jpg(dir.path_join(key+".jpg"),0.94)==OK
func run_test() -> void:
 var folder:=OS.get_environment("FAULT_BELOW_FRAMES")
 if folder.is_empty() or DisplayServer.get_name()=="headless" or DirAccess.make_dir_recursive_absolute(folder)!=OK:
  quit(1)
  return
 var scene: Node=preload("res://main.tscn").instantiate()
 scene.settings_path="user://hub_arrangement_views_settings.cfg"
 scene.store.path="user://hub_arrangement_views_profile.cfg"
 root.add_child(scene)
 await process_frame
 root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
 root.size=Vector2i(1280,720)
 scene.apply_language("ru")
 scene.graphics_shadows=true
 scene.show_menu()
 await process_frame
 if not await snap(folder,"menu"):
  quit(2)
  return
 scene.build_world(false)
 await physics_frame
 scene.ui.hide()
 scene.player.active=false
 var camera:=Camera3D.new()
 scene.world.add_child(camera)
 camera.current=true
 for view: Array in [
  ["junction",Vector3(-0.74,1.66,1.14),Vector3(-3.9,1.24,-3.67),70.0],
  ["entry",Vector3(-3.10,1.67,-0.65),Vector3(-5.17,1.12,-3.42),64.0],
  ["detail",Vector3(-4.22,1.60,-1.69),Vector3(-5.22,1.21,-3.40),60.0],
 ]:
  camera.position=view[1]
  camera.look_at(view[2])
  camera.fov=view[3]
  if not await snap(folder,view[0]):
   quit(2)
   return
 print("PASS title, junction, approach and cabinet detail")
 quit()
