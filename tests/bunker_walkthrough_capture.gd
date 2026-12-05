extends SceneTree
# Records ordinary movement and interactions with the real character controller.
# Set FAULT_BELOW_FRAMES to an empty destination and run under OpenGL.

var scene: Node
var frame_index:=0
var folder: String

func _initialize() -> void:
 call_deferred("run")

func grab() -> void:
 await RenderingServer.frame_post_draw
 var file:=folder.path_join("%04d.png"%frame_index)
 root.get_texture().get_image().save_png(file)
 frame_index+=1

func hold(count: int) -> void:
 for i in range(count):
  await grab()

func look(yaw: float,pitch: float, steps: int=14) -> void:
 var from_yaw: float=scene.player.rotation.y
 var from_pitch: float=scene.player.pitch
 for i in range(1,steps+1):
  var rate:=smoothstep(0.0,1.0,float(i)/steps)
  scene.player.rotation.y=lerp_angle(from_yaw,yaw,rate)
  scene.player.pitch=lerpf(from_pitch,pitch,rate)
  scene.player.camera.rotation.x=scene.player.pitch
  await physics_frame
  await grab()

func walk(action: String, axis: Vector3, destination: float) -> bool:
 var direction: float=signf(destination-scene.player.position.dot(axis))
 Input.action_press(action)
 for i in range(180):
  await physics_frame
  if (scene.player.position.dot(axis)-destination)*direction>=0:
   Input.action_release(action)
   await physics_frame
   return true
  if i%4==0:
   await grab()
 Input.action_release(action)
 return false

func sees(id: int) -> bool:
 var hit: Dictionary=scene.ray(2.5)
 return not hit.is_empty() and hit.collider.get_meta("stage",-999)==id

func interact() -> void:
 Input.action_press("interact")
 await physics_frame
 await process_frame
 Input.action_release("interact")
 await process_frame

func find_back(node: Node) -> Button:
 if node is Button and node.text==scene.loc("Back"):
  return node
 for child: Node in node.get_children():
  var result:=find_back(child)
  if result!=null:
   return result
 return null

func run() -> void:
 folder=OS.get_environment("FAULT_BELOW_FRAMES")
 if folder.is_empty() or DisplayServer.get_name()=="headless":
  quit(1)
  return
 DirAccess.make_dir_recursive_absolute(folder)
 root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
 root.size=Vector2i(960,540)
 scene=preload("res://main.tscn").instantiate()
 scene.settings_path="user://bunker_walkthrough_settings.cfg"
 scene.store.path="user://bunker_walkthrough_profile.cfg"
 root.add_child(scene)
 await process_frame
 scene.apply_language("ru")
 scene.graphics_shadows=true
 scene.show_menu()
 await process_frame
 await hold(12)
 (scene.ui.find_child("EnterHub",true,false) as Button).pressed.emit()
 await physics_frame
 await physics_frame
 await look(PI,-0.05,17)
 if not await walk("forward",Vector3.BACK,5.23):
  push_error("Arrival approach blocked")
  quit(2)
  return
 await hold(12)
 await look(0,0,22)
 if not await walk("forward",Vector3.BACK,-0.38) or not await walk("left",Vector3.RIGHT,-4.13):
  push_error("Workshop approach blocked")
  quit(2)
  return
 await look(0.19,-0.11)
 await hold(15)
 await look(0,0)
 if not await walk("right",Vector3.RIGHT,0.0) or not await walk("back",Vector3.BACK,0.10) or not await walk("right",Vector3.RIGHT,1.48):
  push_error("Could not walk from the title into the rewards aisle")
  quit(2)
  return
 await look(-PI*0.5,-0.10)
 if not sees(113):
  push_error("Rewards window not visible")
  quit(3)
  return
 await hold(12)
 await interact()
 var back:=find_back(scene.ui)
 if back==null:
  push_error("Rewards window did not open")
  quit(3)
  return
 await hold(15)
 back.pressed.emit()
 await physics_frame
 await physics_frame
 if not scene.player.active or not sees(113):
  push_error("Closing rewards did not return to the same counter")
  quit(3)
  return
 await hold(9)
 await look(0,0)
 if not await walk("left",Vector3.RIGHT,0.0) or not await walk("forward",Vector3.BACK,-3.36) or not await walk("right",Vector3.RIGHT,3.75):
  push_error("Could not approach the agent")
  quit(4)
  return
 await look(0.34,-0.35)
 if not sees(-8):
  push_error("Agent terminal not visible")
  quit(5)
  return
 var agent: Node=scene.ray(2.5).collider
 var armor:=agent.find_child("ArmorValue",true,false) as Label3D
 await hold(10)
 Input.action_press("cycle")
 await process_frame
 await physics_frame
 Input.action_release("cycle")
 await physics_frame
 if armor==null or armor.text!="ARM 40":
  push_error("Class display did not update")
  quit(8)
  return
 await hold(14)
 await look(0,-0.08)
 if not await walk("left",Vector3.RIGHT,0.0) or not await walk("forward",Vector3.BACK,-4.55) or not sees(-1):
  push_error("Could not approach the airlock")
  quit(6)
  return
 await hold(13)
 Input.action_press("interact")
 await process_frame
 Input.action_release("interact")
 await process_frame
 if scene.ui.find_child("StartExpedition",true,false)==null:
  push_error("Airlock did not open the briefing")
  quit(7)
  return
 await hold(15)
 print("PASS captured real first-person route, ",frame_index," frames")
 quit()
