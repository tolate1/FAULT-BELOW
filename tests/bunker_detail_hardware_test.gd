extends SceneTree

func _initialize() -> void:
 call_deferred("run_test")

func require(ok: bool, detail: String) -> bool:
 if not ok:
  push_error(detail)
  quit(1)
 return ok

func run_test() -> void:
 var scene: Node=preload("res://main.tscn").instantiate()
 scene.settings_path="user://bunker_hardware_settings.cfg"
 scene.store.path="user://bunker_hardware_profile.cfg"
 root.add_child(scene)
 await process_frame
 scene.build_world(false)
 await physics_frame
 var airlock: StaticBody3D
 var rewards: StaticBody3D
 for node: Node in scene.stations:
  if node.get_meta("stage",0)==-1: airlock=node
  if node.get_meta("stage",0)==113: rewards=node
 if not require(airlock!=null and rewards!=null and scene.stations.size()==17,"Interactive stations changed"): return
 var drain:=airlock.find_child("ThresholdGrate",true,false) as Node3D
 if not require(drain!=null and drain.find_children("*","CollisionObject3D",true,false).is_empty(),"Threshold must not introduce a collision seam"): return
 var slats:=drain.get_node("GrateCrossbars") as MeshInstance3D
 var top: float=slats.to_global(slats.get_aabb().end).y
 if not require(top>0.0 and top<0.05 and slats.get_aabb().size.x>3.0,"Grate is out of the original threshold envelope"): return
 if not require(airlock.find_children("LouverHousing","Node3D",true,false).size()==2,"Door must retain two independent louvers"): return
 if not require(rewards.find_children("CaseClasp*","Node3D",true,false).size()==6,"Reward hatch lost a case clasp"): return
 var lights: Array[Node]=scene.world.find_children("RecessedStrip_*","Node3D",true,false)
 if not require(lights.size()==4,"Corridor fixture positions changed"): return
 for light in lights:
  if not require(light.has_node("TubeA") and light.has_node("TubeB"),"Fixture lost a separate tube"): return
 print("PASS threshold clearance, two louvers, six clasps, four dual-tube fixtures and original stations")
 quit()
