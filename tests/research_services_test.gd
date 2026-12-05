extends SceneTree
# Art is confined to sector one and doesn't move or intercept existing bodies.
var scene: Node
func _initialize() -> void:
 call_deferred("run_test")
func check(ok: bool, message: String) -> bool:
 if not ok:
  push_error(message)
  quit(1)
 return ok
func fingerprint() -> String:
 var bodies: Array[String]=[]
 for node: Node in scene.world.get_children():
  if not node is StaticBody3D: continue
  var tags: Array=[node.get_meta("stage",0),node.get_meta("module_structure",-1),node.collision_layer,node.collision_mask,node.transform]
  for child: Node in node.get_children():
   if child is CollisionShape3D:
    var shape: Shape3D=child.shape
    tags.append([child.transform,child.disabled,shape.get_class(),str(shape.size) if shape is BoxShape3D else ""])
  bodies.append(str(tags))
 bodies.sort()
 return JSON.stringify([bodies,scene.layout.rooms,scene.layout.links]).sha256_text()
func walk(target: Vector3) -> bool:
 Input.action_press("forward")
 for i in range(310):
  var delta: Vector3=(target-scene.player.global_position)*Vector3(1,0,1)
  if delta.length()<0.17:
   Input.action_release("forward")
   await physics_frame
   return true
  scene.player.rotation.y=atan2(-delta.x,-delta.z)
  await physics_frame
 Input.action_release("forward")
 return false
func supply_route() -> bool:
 if not scene.layout.connected(1,8): return false
 var hall: Vector3=scene.layout.center(1)
 var cache_room: Vector3=scene.layout.center(8)
 if not await walk(hall): return false
 if not await walk(cache_room): return false
 if not scene.visited.has(8): return false
 if not await walk(cache_room+Vector3(3,0,-1.23)): return false
 scene.player.rotation.y=0.0
 scene.player.pitch=-0.26
 scene.player.camera.rotation.x=-0.26
 await physics_frame
 var hit: Dictionary=scene.ray(2.5)
 if hit.is_empty() or hit.collider.get_meta("stage",0)!=-6: return false
 var before: int=scene.weapon.reserve
 Input.action_press("interact")
 await physics_frame
 await process_frame
 Input.action_release("interact")
 return scene.supply_used and scene.weapon.reserve==before+36
func run_test() -> void:
 scene=preload("res://main.tscn").instantiate()
 scene.settings_path="user://research_services_test_settings.cfg"
 scene.store.path="user://research_services_test_profile.cfg"
 root.add_child(scene)
 await process_frame
 var decorated:=OS.get_environment("FAULT_BELOW_EXPECT_SERVICE_ART")=="1"
 for seed_value in [121,777,42421,7229]:
  scene.apply_language("ru" if seed_value in [121,42421] else "en")
  scene.build_world(true,seed_value)
  await physics_frame
  if not check(scene.in_run and scene.layout.valid() and not scene.profile.checkpoint.is_empty(),"Initial world did not build"): return
  print("SERVICE_FINGERPRINT ",seed_value," ",fingerprint())
  if decorated:
   var label_keys: Array=["EXCHANGE","SIGNAL WHEEL","DECONTAMINATION","SUPPLY DEPOT"]
   for id in range(5,9):
    var art: Node=scene.world.get_node_or_null("ResearchService%02d"%id)
    if not check(art!=null and art.find_children("*","CollisionObject3D",true,false).is_empty(),"Service art changed physical bodies: "+str(id)): return
    var required: String=scene.loc(label_keys[id-5])
    var room_labels: Array=art.find_children("*","Label3D",true,false)
    if not check(room_labels.any(func(label: Label3D): return label.text==required),"Service sign missing: "+required): return
    for direction in [Vector2i.UP,Vector2i.DOWN,Vector2i.LEFT,Vector2i.RIGHT]:
     if not scene.layout.has_opening(id,direction): continue
     var dest: int=scene.layout.id_at(scene.layout.rooms[id].cell+direction)
     if dest in range(5,9):
      var dest_sign: String=scene.loc(label_keys[dest-5])
      if not check(room_labels.any(func(label: Label3D): return label.text==dest_sign),"Wrong destination sign: "+dest_sign): return
   for body: Node in scene.service_bodies.values():
    var last: Node=body.get_child(body.get_child_count()-1)
    if not check(last is Label3D and body.has_node("ResearchTerminalSkin"),"Station label ordering or skin changed"): return
   if not check(scene.wheel.has_node("ResearchWheelSkin") and scene.wheel.rotor.visible,"Wheel indicator hidden"): return
  if seed_value==121:
   if not check(await supply_route(),"Player could not reach and claim the supply cache"): return
 print("PASS four service fingerprints, localization, and real supply route")
 quit()
