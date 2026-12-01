extends SceneTree
func _initialize() -> void:
 call_deferred("run_test")
func capture(name: String) -> void:
 await RenderingServer.frame_post_draw
 var image := root.get_texture().get_image()
 if image == null or image.is_empty() or image.save_png("res://captures/"+name+".png") != OK:
  push_error("Capture failed: "+name)
func run_test() -> void:
 var scene = load("res://main.tscn").instantiate()
 root.add_child(scene)
 await process_frame
 await capture("01-menu")
 scene.build_world(false)
 await physics_frame
 await process_frame
 if not is_instance_valid(scene.player) or scene.stations.size() != 5:
  push_error("Hub failed")
  quit(1)
  return
 await capture("02-hub")
 scene.build_world(true)
 await physics_frame
 await process_frame
 if scene.remaining != 3 or scene.hp != 100:
  push_error("Combat sector failed")
  quit(1)
  return
 await capture("03-combat")
 var starting_credits: int = scene.run_state.credits
 if not scene.buy_offer(2) or scene.run_state.credits >= starting_credits:
  push_error("Physical shop integration failed")
  quit(1)
  return
 scene.player.rotation.y = PI
 await process_frame
 await capture("04-shop")
 scene.player.rotation.y=PI/2.0
 await process_frame
 await capture("05-wheel")
 scene.run_state.credits=300
 if not scene.start_spin() or scene.start_spin():
  push_error("Wheel integration failed")
  quit(1)
  return
 scene.advance_wheel(4.0)
 if scene.fortune.pending!=-1:
  push_error("Wheel did not settle")
  quit(1)
  return
 scene.player.rotation.y=-PI/2.0
 await process_frame
 await capture("06-cleanser")
 scene.hp=100
 scene.on_damage(12)
 if scene.armor != 17 or scene.hp != 96:
  push_error("Damage resolution failed")
  quit(1)
  return
 scene.show_menu()
 await process_frame
 print("Scene smoke passed")
 quit()
