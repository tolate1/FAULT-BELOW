extends SceneTree

var scene: Node
var folder: String
var frame_index:=0

func _initialize() -> void:
 call_deferred("run_test")

func require(ok: bool, detail: String) -> bool:
 if not ok:
  push_error(detail)
  quit(1)
 return ok

func walk(action: String, axis: Vector3, destination: float) -> bool:
 var direction: float=signf(destination-scene.player.position.dot(axis))
 Input.action_press(action)
 for i in range(162):
  await physics_frame
  if (scene.player.position.dot(axis)-destination)*direction>=0:
   Input.action_release(action)
   await physics_frame
   return true
  if i%4==0:
   await grab()
 Input.action_release(action)
 return false

func aim(yaw: float, pitch: float=0.0) -> void:
 scene.player.rotation.y=yaw
 scene.player.pitch=pitch
 scene.player.camera.rotation.x=pitch

func grab() -> void:
 if folder.is_empty():
  return
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png(folder.path_join("%04d.png"%frame_index))
 frame_index+=1

func hold(count: int) -> void:
 if folder.is_empty():
  return
 for i in range(count):
  await grab()

func turn(yaw: float, pitch: float=0.0) -> void:
 if folder.is_empty():
  aim(yaw,pitch)
  return
 var from_yaw: float=scene.player.rotation.y
 var from_pitch: float=scene.player.pitch
 for i in range(1,16):
  var rate:=smoothstep(0.0,1.0,float(i)/15.0)
  aim(lerp_angle(from_yaw,yaw,rate),lerpf(from_pitch,pitch,rate))
  await grab()

func stage_visible(id: int) -> bool:
 var hit: Dictionary=scene.ray(2.5)
 return not hit.is_empty() and hit.collider.get_meta("stage",-999)==id

func interact() -> void:
 Input.action_press("interact")
 await physics_frame
 await process_frame
 Input.action_release("interact")
 await process_frame

func station_bounds(id: int) -> AABB:
 for station: StaticBody3D in scene.stations:
  if station.get_meta("stage",-999)==id:
   var collision:=station.get_child(1) as CollisionShape3D
   var size: Vector3=(collision.shape as BoxShape3D).size
   return collision.global_transform*AABB(-size*0.5,size)
 return AABB()

func run_test() -> void:
 folder=OS.get_environment("FAULT_BELOW_FRAMES")
 if not folder.is_empty():
  if not require(DisplayServer.get_name()!="headless" and DirAccess.make_dir_recursive_absolute(folder)==OK,"Capture needs a writable output and OpenGL"): return
  root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
  root.size=Vector2i(960,540)
 scene=preload("res://main.tscn").instantiate()
 scene.settings_path="user://bunker_service_settings.cfg"
 scene.store.path="user://bunker_service_profile.cfg"
 root.add_child(scene)
 await process_frame
 scene.profile.checkpoint={}
 if not folder.is_empty(): scene.apply_language("ru")
 scene.build_world(false)
 await physics_frame
 await physics_frame
 if not require(scene.stations.size()==17 and scene.world.has_node("BunkerPresentation/ServiceWayfinding"),"Service work added or removed a station"): return
 var range_bounds:=station_bounds(108)
 var location_bounds:=station_bounds(106)
 if not require(range_bounds.has_volume() and location_bounds.has_volume() and not range_bounds.intersects(location_bounds),"Location and training terminals overlap"): return
 var bench:=scene.world.get_node("ServiceStorage") as StaticBody3D
 var space: PhysicsDirectSpaceState3D=scene.player.get_world_3d().direct_space_state
 var query:=PhysicsRayQueryParameters3D.create(Vector3(8.42,0.62,2.68),Vector3(9.86,0.62,2.68))
 var storage_hit:=space.intersect_ray(query)
 if not require(not storage_hit.is_empty() and storage_hit.collider==bench and not bench.has_meta("stage"),"Storage must be solid, but not a station"): return
 if not folder.is_empty():
  await turn(PI,-0.045)
  if not require(await walk("forward",Vector3.BACK,4.80),"Arrival bay not reachable"): return
  await hold(14)
  await turn(0,0)
 if not require(await walk("forward",Vector3.BACK,1.60),"Could not reach service entrance"): return
 await turn(-PI*0.5,0.10)
 if not require(await walk("forward",Vector3.RIGHT,5.87),"Service entrance inaccessible"): return
 await turn(-1.13,-0.22)
 if not require(stage_visible(107),"Archive is not accessible from the marked route"): return
 var old_player: Node=scene.player
 await interact()
 if not require(is_instance_valid(scene.hub_station_overlay),"Archive did not open"): return
 await hold(18)
 scene.close_hub_station_panel()
 if not require(old_player==scene.player and old_player.active,"Archive closed back to a different world"): return
 await hold(9)
 await turn(PI,-0.10)
 if not require(await walk("forward",Vector3.BACK,5.50),"Storage obstructs the marked route to training"): return
 await turn(-PI*0.5,-0.13)
 if not require(stage_visible(108),"Range console is not accessible from the marked route"): return
 await hold(12)
 await interact()
 if not require(scene.practice_mode and not scene.in_run and scene.profile.checkpoint.is_empty(),"Range did not launch isolated practice"): return
 await hold(20)
 print("PASS archive and practice access, clear service route, solid storage and original station count; captured frames: ",frame_index)
 quit()
