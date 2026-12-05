extends SceneTree
# Fingerprint unchanged static collision and graph state in both revisions.
# Also walks the real player from the spawn into the first hall.
var scene: Node

func _initialize() -> void:
 call_deferred("run_test")

func require(ok: bool, detail: String) -> bool:
 if not ok:
  push_error(detail)
  quit(1)
 return ok

func shape_id(body: StaticBody3D) -> String:
 var result:=str(body.transform)
 for child in body.get_children():
  if child is CollisionShape3D:
   var shape: Shape3D=child.shape
   result+="|"+shape.get_class()+"|"+str(child.transform)
   if shape is BoxShape3D: result+="|"+str(shape.size)
   elif shape is CylinderShape3D: result+="|"+str([shape.radius,shape.height])
   elif shape is CapsuleShape3D: result+="|"+str([shape.radius,shape.height])
   result+="|"+str(child.disabled)
 return result

func fingerprint() -> String:
 var shapes: Array[String]=[]
 for node: Node in scene.world.get_children():
  if node is StaticBody3D:
   shapes.append(shape_id(node))
 shapes.sort()
 return JSON.stringify([shapes,scene.layout.rooms,scene.layout.links,scene.room_enemies]).sha256_text()

func enter_hall() -> bool:
 Input.action_press("forward")
 for i in range(255):
  await physics_frame
  if scene.current_room==1 and scene.player.position.z<-14.3:
   Input.action_release("forward")
   await physics_frame
   return true
 Input.action_release("forward")
 return false

func run_test() -> void:
 scene=preload("res://main.tscn").instantiate()
 scene.settings_path="user://research_entry_geometry_settings.cfg"
 scene.store.path="user://research_entry_geometry_profile.cfg"
 root.add_child(scene)
 await process_frame
 var themed:=OS.get_environment("FAULT_BELOW_EXPECT_RESEARCH_ART")=="1"
 for seed_value in [121,777,42421]:
  scene.build_world(true,seed_value)
  await physics_frame
  if not require(scene.in_run and scene.sector==1 and not scene.profile.checkpoint.is_empty(),"Initial checkpoint missing"): return
  var digest:=fingerprint()
  print("FINGERPRINT ",seed_value," ",digest)
  if themed:
   for name in ["ResearchIntake","ResearchFirstHall","ResearchAccessPassage"]:
    var art: Node=scene.world.get_node_or_null(name)
    if not require(art!=null and art.find_children("*","CollisionObject3D",true,false).is_empty(),"Presentation added a collision body in "+name): return
  if seed_value==121:
   if not require(await enter_hall(),"Cannot walk from intake into the first hall"): return
   if not require(scene.visited.has(1) and scene.current_room==1,"First hall did not register through play"): return
 print("PASS three first-sector fingerprints and real arrival-to-hall route")
 quit()
