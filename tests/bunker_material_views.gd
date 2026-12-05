extends SceneTree
# Render designated material close-ups against a matching previous revision.
# No runtime camera or room geometry is modified by this capture-only script.

const VIEWS=[
 ["airlock",Vector3(0.66,1.44,-4.18),Vector3(-0.02,1.27,-5.90),64.0],
 ["threshold",Vector3(-0.73,0.84,-4.23),Vector3(0.35,0.33,-5.75),57.0],
 ["concrete",Vector3(1.11,1.33,2.52),Vector3(2.77,0.91,3.54),57.0],
 ["floor",Vector3(-0.67,1.11,-1.69),Vector3(0.83,0.02,-4.06),60.0],
 ["counter",Vector3(1.11,1.54,0.55),Vector3(2.86,1.23,-0.05),59.0],
 ["agent",Vector3(2.67,1.62,-2.61),Vector3(3.28,1.42,-4.04),56.0],
 ["arrival",Vector3(0.68,1.41,4.59),Vector3(0.03,1.32,6.20),60.0],
 ["ceiling",Vector3(0.39,1.65,-0.62),Vector3(0.97,3.62,-3.56),71.0],
 ["fixture_close",Vector3(1.71,2.52,-2.62),Vector3(0.54,3.58,-4.00),63.0],
 ["service_way",Vector3(3.30,1.61,1.64),Vector3(6.10,2.00,1.47),71.0],
 ["service_archive",Vector3(5.00,1.49,1.33),Vector3(6.61,1.43,0.94),66.0],
 ["service_storage",Vector3(7.78,1.56,2.98),Vector3(9.67,1.07,2.67),65.0],
 ["service_range",Vector3(6.64,1.61,5.95),Vector3(8.03,1.48,5.41),64.0],
]

func _initialize() -> void:
 call_deferred("run")

func capture(path: String) -> bool:
 await process_frame
 await RenderingServer.frame_post_draw
 return root.get_texture().get_image().save_jpg(path,0.94)==OK

func run() -> void:
 var folder:=OS.get_environment("FAULT_BELOW_FRAMES")
 if folder.is_empty() or DisplayServer.get_name()=="headless":
  push_error("Use an OpenGL window and set FAULT_BELOW_FRAMES.")
  quit(1)
  return
 if DirAccess.make_dir_recursive_absolute(folder)!=OK:
  push_error("Cannot create the capture folder.")
  quit(1)
  return
 var scene: Node=preload("res://main.tscn").instantiate()
 scene.settings_path="user://bunker_reference_settings.cfg"
 scene.store.path="user://bunker_reference_profile.cfg"
 root.add_child(scene)
 await process_frame
 root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
 root.size=Vector2i(1280,720)
 scene.apply_language("ru")
 scene.graphics_shadows=true
 scene.show_menu()
 await process_frame
 scene.ui.hide()
 if scene.stations.size()!=17:
  push_error("Could not build the complete lobby.")
  quit(2)
  return
 var camera:=scene.world.get_node("TitleCamera") as Camera3D
 if not await capture(folder.path_join("front.jpg")):
  quit(2)
  return
 for view: Array in VIEWS:
  camera.position=view[1]
  camera.look_at(view[2])
  camera.fov=view[3]
  if not await capture(folder.path_join(str(view[0])+".jpg")):
   quit(2)
   return
 print("PASS captured thirteen real material and hardware viewpoints plus the title view")
 quit()
