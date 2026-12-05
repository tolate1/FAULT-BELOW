extends SceneTree
# Render the real lobby from the three review points in the multi-angle brief.
# No runtime camera or room geometry is modified by this capture-only script.

const VIEWS=[
 ["workshop",Vector3(-3.13,1.66,0.63),Vector3(-2.20,1.45,-5.70),73.0],
 ["terminal",Vector3(1.42,1.64,0.67),Vector3(-0.88,1.53,-5.90),70.0],
 ["reverse",Vector3(0.10,1.64,-3.84),Vector3(0.04,1.44,6.45),62.0],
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
 # Rebuild no geometry: the same camera and light nodes also render on Safe.
 scene.graphics_shadows=false
 scene.apply_graphics_settings()
 for light: Node in scene.world.find_children("*","SpotLight3D",true,false):
  if (light as SpotLight3D).shadow_enabled:
   push_error("Safe left a bunker spotlight shadow enabled.")
   quit(2)
   return
 if not await capture(folder.path_join("reverse-safe.jpg")):
  quit(2)
  return
 scene.graphics_shadows=true
 scene.apply_graphics_settings()
 # A cutaway of the rendered level. Remove only the horizontal roof slab
 # from this private scene; the actual floor, walls and props stay in place.
 for node: Node in scene.world.get_children():
  if node is StaticBody3D and is_equal_approx(node.position.y,3.87):
   node.hide()
 for node: Node in scene.world.find_children("*","MeshInstance3D",true,false):
  var part:=node as MeshInstance3D
  if part.global_position.y>3.34:
   part.hide()
 camera.position=Vector3(0.20,17.0,0.10)
 camera.look_at(Vector3(0.20,0.0,0.10),Vector3.FORWARD)
 camera.projection=Camera3D.PROJECTION_ORTHOGONAL
 camera.size=15.3
 if not await capture(folder.path_join("plan.jpg")):
  quit(2)
  return
 print("PASS captured front, workshop, terminal, reverse (Balanced and Safe), and the level cutaway")
 quit()
