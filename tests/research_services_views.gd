extends SceneTree
# Exact same cameras and layout in the prior and current package.
const Modules=preload("res://src/room_modules.gd")
func _initialize() -> void:
 call_deferred("run_test")
func run_test() -> void:
 var folder:=OS.get_environment("FAULT_BELOW_FRAMES")
 if folder.is_empty() or DisplayServer.get_name()=="headless" or DirAccess.make_dir_recursive_absolute(folder)!=OK:
  quit(1)
  return
 var scene: Node=preload("res://main.tscn").instantiate()
 scene.settings_path="user://research_services_views_settings.cfg"
 scene.store.path="user://research_services_views_profile.cfg"
 root.add_child(scene)
 await process_frame
 root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
 root.size=Vector2i(1280,720)
 scene.apply_language("ru")
 scene.graphics_shadows=true
 scene.build_world(true,121)
 await physics_frame
 scene.ui.hide()
 scene.player.active=false
 scene.player.camera.current=false
 if is_instance_valid(scene.weapon_view): scene.weapon_view.hide()
 var camera:=Camera3D.new()
 scene.world.add_child(camera)
 camera.current=true
 var views: Array=[]
 for id in range(5,9):
  var kind: String=scene.layout.rooms[id].kind
  var c: Vector3=scene.layout.center(id)
  var target:=Vector3(3,1.25,-3) if id!=5 else Vector3(0,1.36,-4)
  var position:=Vector3(-1.6,1.69,3.8) if id!=8 else Vector3(-2,1.70,2.1)
  views.append([kind,c+position,c+target,70.0])
  var wall:=Vector3.FORWARD
  if scene.layout.has_opening(id,Vector2i.UP):
   wall=Vector3.BACK
   for dir in [Vector2i.DOWN,Vector2i.LEFT,Vector2i.RIGHT]:
    if not scene.layout.has_opening(id,dir):
     wall=Vector3(dir.x,0,dir.y)
     break
  var half: Vector2=scene.layout.module(id).half
  var tangent:=Vector3(-wall.z,0,wall.x)
  var distance:=half.y if absf(wall.z)>0.1 else half.x
  views.append([kind+"_detail",c+wall*(distance-(3.25 if id==5 or id==7 else 4.9))+tangent*(0.30 if id==5 or id==7 else 1.35)+Vector3.UP*1.75,c+wall*(distance-0.21)+Vector3.UP*1.73,58.0])
 var edge: Vector2i=scene.layout.links[4]
 var start: Vector3=scene.layout.center(edge.x)
 var end: Vector3=scene.layout.center(edge.y)
 var path: Vector3=(end-start).normalized()
 var tunnel:=Modules.corridor(start,end,scene.layout.module(edge.x).half,scene.layout.module(edge.y).half)
 var t: Vector3=tunnel.middle
 views.append(["passage",t-path*3.1+Vector3.UP*1.67,t+path*7.5+Vector3.UP*1.7,66.0])
 for shot: Array in views:
  camera.position=shot[1]
  camera.look_at(shot[2])
  camera.fov=shot[3]
  await process_frame
  await RenderingServer.frame_post_draw
  if root.get_texture().get_image().save_jpg(folder.path_join(str(shot[0])+".jpg"),0.94)!=OK:
   quit(2)
   return
 print("PASS captured four service rooms, four wall details and one signed passage")
 quit()
