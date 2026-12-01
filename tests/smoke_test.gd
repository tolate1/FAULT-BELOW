extends SceneTree
func _initialize() -> void:
 call_deferred("run_test")
func run_test() -> void:
 var scene = load("res://main.tscn").instantiate()
 root.add_child(scene)
 await process_frame
 scene.build_world(false)
 await physics_frame
 if not is_instance_valid(scene.player) or scene.stations.size() != 5:
  push_error("Hub failed")
  quit(1)
  return
 scene.build_world(true)
 await physics_frame
 if scene.remaining != 3 or scene.hp != 100:
  push_error("Combat sector failed")
  quit(1)
  return
 scene.on_damage(12)
 if scene.armor != 17 or scene.hp != 96:
  push_error("Damage resolution failed")
  quit(1)
  return
 scene.show_menu()
 await process_frame
 print("Scene smoke passed")
 quit()
