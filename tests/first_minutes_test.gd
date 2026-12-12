extends SceneTree

const Enemy=preload("res://src/enemy.gd")
const DIRS=[Vector2i(1,0),Vector2i(-1,0),Vector2i(0,1),Vector2i(0,-1)]
var scene: Node
var language: String

func _initialize() -> void:
 call_deferred("run_test")

func check(ok: bool, message: String) -> bool:
 if not ok:
  push_error(message+" | "+str(scene.status)+" | "+str(scene.player.position if is_instance_valid(scene.player) else "menu"))
 return ok

func frame() -> void:
 await physics_frame
 await process_frame

func tap(action: String) -> void:
 Input.action_press(action)
 await frame()
 Input.action_release(action)
 await frame()

func key(code: int) -> void:
 for down in [true,false]:
  var event:=InputEventKey.new()
  event.physical_keycode=code
  event.keycode=code
  event.pressed=down
  Input.parse_input_event(event)
  Input.flush_buffered_events()
  await frame()

func aim(point: Vector3) -> void:
 var player=scene.player
 var offset: Vector3=point-player.camera.global_position
 var yaw:=atan2(-offset.x,-offset.z)
 var pitch:=atan2(offset.y,Vector2(offset.x,offset.z).length())
 var motion:=InputEventMouseMotion.new()
 motion.relative=Vector2(wrapf(player.rotation.y-yaw,-PI,PI),player.pitch+player.recoil_offset-pitch)/(0.002*player.mouse_sensitivity)
 Input.parse_input_event(motion)
 Input.flush_buffered_events()

func floor_point(cell: Vector2i) -> Vector3:
 return Vector3(cell.x,0.035,cell.y)

func passable(cell: Vector2i) -> bool:
 var point:=floor_point(cell)
 var space=scene.player.get_world_3d().direct_space_state
 var floor_query:=PhysicsRayQueryParameters3D.create(point,point-Vector3.UP*0.17)
 floor_query.exclude=[scene.player.get_rid()]
 if space.intersect_ray(floor_query).is_empty():
  return false
 var query:=PhysicsShapeQueryParameters3D.new()
 query.shape=scene.player.capsule
 query.transform=Transform3D(Basis.IDENTITY,point+Vector3.UP*0.9)
 query.exclude=[scene.player.get_rid()]
 for hit in space.intersect_shape(query,16):
  if hit.collider is StaticBody3D:
   return false
 return true

func flat(point: Vector3) -> Vector2:
 return Vector2(point.x,point.z)

func route(goal: Vector3) -> Array[Vector3]:
 var start:=Vector2i(flat(scene.player.global_position).round())
 var target:=Vector2i(flat(goal).round())
 var queue: Array[Vector2i]=[start]
 var parents: Dictionary={start:start}
 var blocked: Dictionary={}
 var cursor:=0
 while cursor<queue.size() and not parents.has(target) and cursor<10000:
  var cell:=queue[cursor]
  cursor+=1
  for direction in DIRS:
   var next: Vector2i=cell+direction
   if parents.has(next) or blocked.has(next):
    continue
   if passable(next):
    parents[next]=cell
    queue.append(next)
   else:
    blocked[next]=true
 var path: Array[Vector3]=[]
 if not parents.has(target):
  return path
 var step:=target
 while step!=start:
  path.push_front(floor_point(step))
  step=parents[step]
 path.append(goal)
 return path

func steer(point: Vector3,frames: int) -> bool:
 for i in range(frames):
  if scene.ended:
   break
  if flat(point).distance_to(flat(scene.player.global_position))<0.19:
   Input.action_release("forward")
   return true
  aim(Vector3(point.x,scene.player.camera.global_position.y,point.z))
  Input.action_press("forward")
  await frame()
 Input.action_release("forward")
 return false

func walk(goal: Vector3) -> bool:
 if flat(goal).distance_to(flat(scene.player.global_position))<0.19:
  return true
 var path:=route(goal)
 for point in path:
  if not await steer(point,45):
   return false
 return not path.is_empty()

func near(body: Node3D,y: float) -> bool:
 var center: Vector3=body.global_position
 var target:=Vector3(center.x,y,center.z)
 var offsets: Array[Vector3]=[Vector3.BACK,Vector3.FORWARD,Vector3.RIGHT,Vector3.LEFT]
 for offset in offsets:
  var approach:=center+offset*2.0
  if not await walk(approach):
   continue
  aim(target)
  await frame()
  if scene.ray(2.5).get("collider")==body:
   return true
 return false

func fire_at(target: Enemy) -> bool:
 var height: float=target.get_child(0).shape.height
 aim(target.global_position+Vector3.UP*height*0.82)
 if scene.ray(80).get("collider")!=target:
  return false
 if scene.weapon.can_fire():
  await tap("fire")
 return true

func fight(room: int) -> bool:
 var center: Vector3=scene.layout.center(room)
 var positions: Array[Vector3]=[]
 for edge: Vector2i in scene.layout.links:
  if room not in [edge.x,edge.y]:
   continue
  var other:=edge.x if room==edge.y else edge.y
  var dir: Vector3=(scene.layout.center(other)-center).normalized()
  positions.append(center+dir*4.65)
 positions.sort_custom(func(a: Vector3,b: Vector3): return a.distance_to(scene.player.global_position)<b.distance_to(scene.player.global_position))
 var tried:=0
 for attempt in range(12):
  var place:=positions[attempt%positions.size()] if attempt<positions.size()*2 else center+Vector3((attempt%3-1)*3,0,(attempt/3%3-1)*3)
  if not await walk(place):
   continue
  tried+=1
  for tick in range(1300):
   if scene.cleared.has(room):
    return true
   if scene.ended or (scene.weapon.magazine==0 and scene.weapon.reserve==0):
    return false
   if (scene.weapon.magazine==0 or scene.weapon.jammed) and scene.weapon.reload_left<=0 and scene.weapon.clear_left<=0:
    await tap("reload")
   var seen:=false
   for foe in scene.world.get_children():
    if not foe is Enemy or foe.dead or foe.room_center!=center:
     continue
    if foe.boss and foe.boss_rules!=null and foe.boss_rules.objectives>0:
     continue
    if await fire_at(foe):
     seen=true
     break
   if not seen:
    break
   await frame()
 print("Fight could not resolve ",room," positions=",tried," remaining=",scene.remaining," ammo=",scene.weapon.magazine,"/",scene.weapon.reserve)
 return false

func capture(name: String) -> void:
 if OS.get_environment("FAULT_BELOW_CAPTURE")!="1":
  return
 RenderingServer.render_loop_enabled=true
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png("res://captures/first-minutes-"+language+"-"+name+".png")
 RenderingServer.render_loop_enabled=false

func choose(caption: String) -> bool:
 for button: Button in scene.ui.find_children("*","Button",true,false):
  if button.name==caption or button.text==scene.loc(caption):
   button.grab_focus()
   await key(KEY_ENTER)
   return true
 return check(false,"Missing button "+caption)

func clean_game() -> void:
 scene=load("res://main.tscn").instantiate()
 scene.store.path="user://first_minutes_"+language+".cfg"
 scene.settings_path="user://first_minutes_controls_"+language+".cfg"
 for path: String in [scene.store.path,scene.settings_path]:
  for ext in ["",".tmp",".bak"]:
   var file:=ProjectSettings.globalize_path(path+ext)
   if FileAccess.file_exists(file):
    DirAccess.remove_absolute(file)
 root.add_child(scene)
 if language=="ru":
  var selector: OptionButton=scene.ui.find_child("LanguageChoice",true,false)
  selector.select(1)
 root.size=Vector2i(1280,720)
 for i in range(4): await frame()

func visit() -> bool:
 if not check(scene.profile.xp==0 and scene.profile.unlocked==["p9"],"Clean profile") or not await choose("FirstSkip") or not await choose("Enter hub"):
  return false
 scene.control_keys["interact"]=KEY_K
 scene.install_bindings()
 await frame()
 await capture("hub")
 var entrance: Node3D
 for station in scene.stations:
  if station.get_meta("stage")==-1:
   entrance=station
 if not check(await near(entrance,0.8) and scene.prompt.text.begins_with("[K]"),"Lit expedition entrance shows the assigned key"):
  return false
 await key(KEY_K)
 var seed_input: LineEdit=scene.ui.find_child("SeedInput",true,false)
 seed_input.text="121"
 if not await choose("StartExpedition"):
  return false
 await frame()
 if not check(scene.geometry_version==11 and scene.layout.module(1).half==Vector2(5.8,5.8) and not scene.floor_map.show_objective,"Compact first room with one current goal"):
  return false
 var center: Vector3=scene.layout.center(1)
 if not check(await walk(center+Vector3(0,0,4.7)),"Walk through lit containment door"):
  return false
 aim(center+Vector3.UP)
 await frame()
 await capture("arena")
 if not check(await fight(1),"Clear the first arena with the P9"):
  return false
 await frame()
 if not check(scene.caches.has(1) and scene.caches[1].beacon and scene.heading.text.contains(scene.loc("Room clear · check the lit supply crate")),"Clearing the room flags the crate"):
  return false
 var cache: Node3D=scene.caches[1]
 aim(cache.global_position+Vector3.UP*0.7)
 for i in range(12): await frame()
 await capture("cache")
 if not check(await near(cache,0.7) and scene.prompt.text.begins_with("[K]"),"Focused crate uses the assigned key"):
  return false
 await key(KEY_K)
 if not cache.claimed:
  await key(KEY_K)
 if not check(cache.claimed and scene.heading.text.contains(scene.loc("Follow the green exit to the next room")),"Crate resolves and the wayfinding goal advances"):
  return false
 if not check(await near(scene.service_bodies.ammo,0.7) and scene.prompt.text.begins_with("[K]") and scene.prompt.text.contains("15 CR"),"Find the ammo counter and read price and remapped key"):
  return false
 await capture("ammo")
 var credits: int=scene.run_state.credits
 var ammo: int=scene.weapon.reserve
 await key(KEY_K)
 if not check(scene.run_state.credits==credits-15 and scene.weapon.reserve==ammo+24 and scene.prompt.text==scene.loc("Ammo restock used this sector"),"Ammo rates and consumed state"):
  return false
 await key(KEY_K)
 return check(scene.run_state.credits==credits-15 and scene.weapon.reserve==ammo+24,"Pressing reload purchase again does not charge twice")

func run_test() -> void:
 RenderingServer.render_loop_enabled=false
 var args:=OS.get_cmdline_user_args()
 language=args[0] if not args.is_empty() else "en"
 await clean_game()
 var passed:=await visit()
 if passed:
  print("First five minutes passed in ",language)
 quit(0 if passed else 1)
