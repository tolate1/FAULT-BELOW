extends SceneTree
# Stable Godot cameras, relative to the interactive face of the cabinet.
func _initialize() -> void:
 call_deferred("run_test")
func run_test() -> void:
 var folder:=OS.get_environment("FAULT_BELOW_FRAMES")
 if folder.is_empty() or DisplayServer.get_name()=="headless" or DirAccess.make_dir_recursive_absolute(folder)!=OK:
  quit(1)
  return
 var scene: Node=preload("res://main.tscn").instantiate()
 scene.settings_path="user://workshop_display_views_settings.cfg"
 scene.store.path="user://workshop_display_views_profile.cfg"
 root.add_child(scene)
 await process_frame
 root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
 root.size=Vector2i(1280,720)
 scene.apply_language("ru")
 scene.graphics_shadows=true
 scene.build_world(false)
 await physics_frame
 scene.ui.hide()
 scene.player.active=false
 var body: Node3D
 for station: Node3D in scene.stations:
  if station.get_meta("stage",-100)==0 and station.has_node("WorkshopV9"):
   body=station
   break
 if not is_instance_valid(body):
  quit(2)
  return
 var camera:=Camera3D.new()
 scene.world.add_child(camera)
 camera.current=true
 var views: Array=[
  ["entry",Vector3(-4.42,1.67,-0.65),Vector3(-4.80,1.40,-3.50),65.0,false],
  ["front",Vector3(-0.74,0.96,2.24),Vector3(-0.74,0.50,0.25),62.0,true],
  ["left",Vector3(-1.22,0.94,1.13),Vector3(-0.16,0.69,0.28),62.0,true],
  ["right",Vector3(1.03,0.99,1.18),Vector3(-0.23,0.70,0.29),60.0,true],
  ["close",Vector3(-0.21,0.93,0.94),Vector3(-0.14,0.79,0.29),52.0,true],
 ]
 for view: Array in views:
  camera.position=body.to_global(view[1]) if view[4] else view[1]
  camera.look_at(body.to_global(view[2]) if view[4] else view[2])
  camera.fov=view[3]
  await process_frame
  await RenderingServer.frame_post_draw
  if root.get_texture().get_image().save_jpg(folder.path_join(str(view[0])+".jpg"),0.94)!=OK:
   quit(2)
   return
 print("PASS captured entry and four angles of the real workshop cabinet")
 quit()
