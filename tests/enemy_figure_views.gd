extends SceneTree
# Real CharacterBody enemy instances in the actual game sector; only capture fixtures move actors into shot.
const Enemy=preload("res://src/enemy.gd")
var level: Node
var camera: Camera3D
var folder: String

func _initialize() -> void:
 call_deferred("run_test")

func shot(key: String) -> bool:
 await process_frame
 await RenderingServer.frame_post_draw
 return root.get_texture().get_image().save_jpg(folder.path_join(key+".jpg"),0.94)==OK

func run_test() -> void:
 folder=OS.get_environment("FAULT_BELOW_FRAMES")
 if folder.is_empty() or DisplayServer.get_name()=="headless" or DirAccess.make_dir_recursive_absolute(folder)!=OK:
  quit(1)
  return
 level=preload("res://main.tscn").instantiate()
 level.settings_path="user://enemy_figure_views_settings.cfg"
 level.store.path="user://enemy_figure_views_profile.cfg"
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
 camera=Camera3D.new()
 level.world.add_child(camera)
 camera.current=true
 var hall: Vector3=level.layout.center(1)
 var actors: Array[Enemy]=[]
 for i in range(2):
  var e:=Enemy.new()
  e.configure("infected" if i==0 else "brute",1)
  level.world.add_child(e)
  e.position=hall+Vector3((i-0.5)*1.52,0,2.38)
  e.label.hide()
  e.set_physics_process(false)
  if e.figure==null:
   push_error("Enemy does not have requested art")
   quit(2)
   return
  e.figure.set_process(false)
  e.figure.rotation.y=PI
  actors.append(e)
 var accent:=OmniLight3D.new()
 level.world.add_child(accent)
 accent.position=hall+Vector3(0,2.62,4.0)
 accent.omni_range=5
 accent.light_energy=0.46
 camera.fov=52
 camera.position=hall+Vector3(0,1.53,6.60)
 camera.look_at(hall+Vector3(0,1.00,2.38))
 if not await shot("01-idle"): quit(3); return
 camera.position=hall+Vector3(-1.72,1.60,-1.44)
 camera.look_at(hall+Vector3(0,1.00,2.38))
 if not await shot("02-rear"): quit(3); return
 for f in range(24):
  actors[0].figure.update_pose(0.0333,2.00,false)
  actors[1].figure.update_pose(0.0333,1.65,false)
 camera.position=hall+Vector3(2.03,1.47,6.09)
 camera.look_at(hall+Vector3(0.18,1.00,2.38))
 if not await shot("03-stride"): quit(3); return
 camera.position=hall+Vector3(0,1.57,6.60)
 camera.look_at(hall+Vector3(0,1.00,2.38))
 for i in range(48):
  for j in range(2):
   var speed:=0.0 if i<9 or i>=37 else (1.36 if j==0 else 1.11)
   actors[j].figure.update_pose(1.0/15.0,speed,false)
   # Translate the fixture with the measured stride instead of treadmill feet.
   actors[j].position.z+=speed/15.0
  var center: Vector3=(actors[0].position+actors[1].position)*0.5
  camera.position=center+Vector3(1.0,1.56,3.8)
  camera.look_at(center+Vector3(0,1.0,0))
  if not await shot("walk-%03d"%i): quit(3); return
 print("PASS captured two live game character rigs, idle and motion")
 quit()
