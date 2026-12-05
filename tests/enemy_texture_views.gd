extends SceneTree
# Baseline and textured version use the exact same live scene, geometry and camera.
const Enemy=preload("res://src/enemy.gd")

func _initialize() -> void:
 call_deferred("run_test")

func run_test() -> void:
 var folder:=OS.get_environment("FAULT_BELOW_FRAMES")
 if folder.is_empty() or DisplayServer.get_name()=="headless" or DirAccess.make_dir_recursive_absolute(folder)!=OK:
  quit(1)
  return
 var level: Node=preload("res://main.tscn").instantiate()
 level.settings_path="user://enemy_texture_views_controls.cfg"
 level.store.path="user://enemy_texture_views_profile.cfg"
 root.add_child(level)
 await process_frame
 root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
 root.size=Vector2i(1280,720)
 level.graphics_shadows=true
 level.build_world(true,121)
 await physics_frame
 level.ui.hide()
 level.player.active=false
 level.player.camera.current=false
 if is_instance_valid(level.weapon_view): level.weapon_view.hide()
 var camera:=Camera3D.new()
 level.world.add_child(camera)
 camera.current=true
 var hall: Vector3=level.layout.center(1)
 var origins: Array[Vector3]=[]
 var actors: Array[Enemy]=[]
 for i in [0,1]:
  var actor:=Enemy.new()
  actor.configure("infected" if i==0 else "brute",1)
  level.world.add_child(actor)
  actor.position=hall+Vector3((i-0.5)*1.76,0,2.38)
  actor.label.hide()
  actor.set_physics_process(false)
  if actor.figure==null: quit(2); return
  actor.figure.set_process(false)
  actor.figure.rotation.y=PI
  if i==1 and OS.get_environment("FAULT_BELOW_DENSITY_BASELINE")=="1":
   actor.figure.shades.set_shader_parameter("p07_metric_detail",false)
   actor.figure.apron_surface.set_shader_parameter("p07_metric_detail",false)
  origins.append(actor.position)
  actors.append(actor)
 # Identical local inspection lamp in both fixture runs, not a game change.
 var practical:=OmniLight3D.new()
 level.world.add_child(practical)
 practical.position=hall+Vector3(-1.5,2.24,4.23)
 practical.omni_range=5
 practical.light_color=Color("#f5ead6")
 practical.light_energy=0.72
 var shots: Array=[
  ["01-room",hall+Vector3(0,1.53,6.65),hall+Vector3(0,1.00,2.38),55.0],
  ["02-archive",origins[0]+Vector3(-0.49,1.59,1.32),origins[0]+Vector3(0,1.26,0),51.0],
  ["03-keeper",origins[1]+Vector3(0.44,1.80,1.46),origins[1]+Vector3(0,1.51,0),53.0],
  ["04-mantle",origins[1]+Vector3(0.34,1.21,1.27),origins[1]+Vector3(0,0.84,0),53.0],
  ["05-back",origins[1]+Vector3(0.90,1.82,-1.37),origins[1]+Vector3(0,1.37,0),51.0],
  ["06-hood",origins[0]+Vector3(-0.49,1.73,0.83),origins[0]+Vector3(0,1.48,0),40.0],
  ["07-glove",origins[1]+Vector3(0.86,1.12,0.78),origins[1]+Vector3(0.43,0.99,-0.01),42.0],
  ["08-boot",origins[1]+Vector3(0.75,0.64,1.08),origins[1]+Vector3(0.05,0.28,0),45.0],
  ["09-visor-angle",origins[1]+Vector3(0.82,1.96,0.96),origins[1]+Vector3(0,1.91,0),37.0],
  ["10-profile",origins[1]+Vector3(2.84,1.55,0.88),origins[1]+Vector3(0,1.02,0),46.0],
 ]
 for view: Array in shots:
  camera.position=view[1]
  camera.look_at(view[2])
  camera.fov=view[3]
  await process_frame
  await RenderingServer.frame_post_draw
  if root.get_texture().get_image().save_jpg(folder.path_join(str(view[0])+".jpg"),0.95)!=OK:
   quit(2)
   return
 if OS.get_environment("FAULT_BELOW_TEXTURE_TURN")=="1":
  var subject: Vector3=(origins[0]+origins[1])*0.5
  camera.fov=52.0
  for i in range(36):
   var angle: float=lerpf(-0.49,0.56,float(i)/35.0)
   camera.position=subject+Vector3(sin(angle)*3.42,1.52,cos(angle)*3.42)
   camera.look_at(subject+Vector3(0,1.11,0))
   for actor in actors: actor.figure.update_pose(0.055,0.0,false)
   await process_frame
   await RenderingServer.frame_post_draw
   if root.get_texture().get_image().save_jpg(folder.path_join("turn-%03d.jpg"%i),0.94)!=OK:
    quit(3)
    return
  for actor in actors:
   actor.figure.shades.set_shader_parameter("wardrobe_uv_debug",true)
   if actor.figure.apron_surface!=null:
    actor.figure.apron_surface.set_shader_parameter("wardrobe_uv_debug",true)
  camera.position=subject+Vector3(1.54,1.71,2.77)
  camera.look_at(subject+Vector3(0,1.10,0))
  await process_frame
  await RenderingServer.frame_post_draw
  if root.get_texture().get_image().save_jpg(folder.path_join("qa-grid.jpg"),0.95)!=OK:
   quit(3)
   return
 if OS.get_environment("FAULT_BELOW_DENSITY_VIEWS")=="1":
  var keeper:=actors[1].figure
  var reference_baseline:=OS.get_environment("FAULT_BELOW_DENSITY_BASELINE")=="1"
  var test_materials: Array=[keeper.shades,keeper.apron_surface]
  for sample in test_materials:
   sample.set_shader_parameter("p07_metric_detail",not reference_baseline)
  # Capture a closer pair without rescaling the geometry or world light.
  camera.position=origins[1]+Vector3(0.19,1.94,0.79)
  camera.look_at(origins[1]+Vector3(0,1.93,0))
  camera.fov=38.0
  for grid in [false,true]:
   keeper.shades.set_shader_parameter("wardrobe_uv_debug",grid)
   keeper.shades.set_shader_parameter("wardrobe_grid_source",1)
   var key: String="visor-grid" if grid else "visor-material"
   if not await save_view(folder,key): quit(4); return
  keeper.shades.set_shader_parameter("wardrobe_uv_debug",false)
  camera.position=origins[1]+Vector3(0.51,1.08,1.03)
  camera.look_at(origins[1]+Vector3(0,0.70,0))
  camera.fov=49.0
  for bend in [0.018,0.052]:
   keeper.apron_surface.set_shader_parameter("apron_bend",bend)
   var key: String="rest" if bend<0.02 else "flex"
   for grid in [false,true]:
    keeper.apron_surface.set_shader_parameter("wardrobe_uv_debug",grid)
    keeper.apron_surface.set_shader_parameter("wardrobe_grid_source",0)
    if not await save_view(folder,key+("-grid" if grid else "-material")): quit(4); return
  print("PASS atlas texel and draped material inspection views")
 print("PASS ten same-camera material views")
 quit()


func save_view(folder: String, key: String) -> bool:
 await process_frame
 await RenderingServer.frame_post_draw
 return root.get_texture().get_image().save_jpg(folder.path_join(key+".jpg"),0.95)==OK
