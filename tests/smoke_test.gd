extends SceneTree
const Enemy=preload("res://src/enemy.gd")
func _initialize() -> void:
 call_deferred("run_test")
func capture(name: String) -> void:
 await RenderingServer.frame_post_draw
 var image := root.get_texture().get_image()
 if image==null or image.is_empty() or image.save_png("res://captures/"+name+".png")!=OK:
  push_error("Capture failed: "+name)
func go(scene: Node,id: int,offset: Vector3=Vector3(0,0.1,4)) -> void:
 scene.player.position=scene.layout.center(id)+offset
 scene.player.rotation.y=0
 scene.player.velocity=Vector3.ZERO
 await physics_frame
 await physics_frame
 await process_frame
func check(ok: bool, message: String) -> bool:
 if not ok:
  push_error(message)
  quit(1)
 return ok
func run_test() -> void:
 var scene = load("res://main.tscn").instantiate()
 root.add_child(scene)
 await process_frame
 await capture("01-menu")
 scene.build_world(false)
 await physics_frame
 await capture("02-hub")
 if not check(scene.stations.size()==5,"Hub failed"):
  return
 scene.build_world(true,42)
 await physics_frame
 await process_frame
 if not check(scene.remaining==6 and scene.visited.size()==1,"Floor startup"):
  return
 await capture("03-start")
 await go(scene,5)
 await capture("04-shop")
 var credits: int=scene.run_state.credits
 if not check(scene.buy_offer(2) and scene.run_state.credits<credits,"Shop integration"):
  return
 await go(scene,6,Vector3(0,0.1,2))
 await capture("05-wheel")
 scene.run_state.credits=300
 if not check(scene.start_spin() and not scene.start_spin(),"Wheel integration"):
  return
 scene.advance_wheel(4.0)
 if not check(scene.fortune.pending==-1,"Wheel settlement"):
  return
 await go(scene,7,Vector3(0,0.1,1))
 await capture("06-cleanser")
 for id in [1,2]:
  await go(scene,id)
  if not check(scene.visited.has(id),"Room discovery"):
   return
  var n := 0
  for node in scene.world.get_children():
   if node is Enemy and node.room_center==scene.layout.center(id):
    n+=1
    node.hurt(1000)
  if not check(n==(2 if id==1 else 3) and scene.cleared.has(id),"Room combat reward"):
   return
  await process_frame
 await physics_frame
 if not check(scene.boss_gate.position.y>4.0,"Boss gate failed"):
  return
 await go(scene,3)
 await capture("07-boss")
 var boss_count := 0
 for node in scene.world.get_children():
  if node is Enemy and node.boss:
   boss_count+=1
   node.hurt(120)
   if not check(node.phase==2,"Boss phase 2"):
    return
   node.hurt(120)
   if not check(node.phase==3,"Boss phase 3"):
    return
   node.hurt(120)
 if not check(boss_count==1 and scene.cleared.has(3) and scene.remaining==0,"Boss completion"):
  return
 await go(scene,4)
 await capture("08-exit")
 scene.hp=100
 scene.armor=25
 scene.on_damage(12)
 if not check(scene.armor==17 and scene.hp==96,"Damage resolution"):
  return
 scene.show_menu()
 await process_frame
 print("Scene smoke passed")
 quit()
