extends SceneTree
const Layout=preload("res://src/floor_layout.gd")
const Footprint=preload("res://src/room_footprint.gd")
const Checkpoint=preload("res://src/checkpoint.gd")
func _initialize() -> void: call_deferred("test_shapes")
func check(ok: bool, message: String) -> bool:
 if not ok:
  push_error(message)
  quit(1)
 return ok
func vec(p: Vector2) -> Array:
 return [p.x,p.y]
func shape_rows(seed_value: int, version: int) -> Dictionary:
 var layout:=Layout.new(seed_value,0,0,2,version,1)
 var rooms: Array=[]
 for id in range(layout.rooms.size()):
  var center:=layout.center(id)
  var outline: Array=[]
  var walls: Array=[]
  for p in layout.outline(id): outline.append(vec(p))
  for edge in layout.wall_edges(id):
   walls.append({"a":vec(edge.a),"b":vec(edge.b),"header":edge.header})
  rooms.append({"id":id,"kind":layout.rooms[id].kind,"style":layout.footprint_style(id),"center":[center.x,center.z],"outline":outline,"walls":walls,"half":vec(layout.module(id).half)})
 var links: Array=[]
 for edge in layout.links: links.append([edge.x,edge.y])
 return {"seed":seed_value,"geometry":version,"rooms":rooms,"links":links}
func test_shapes() -> void:
 for seed_value in range(120):
  var old:=Layout.new(seed_value,0,0,2,10,1)
  var now:=Layout.new(seed_value,0,0,2,11,1)
  if not check(now.valid() and now.rooms==old.rooms and now.links==old.links,"Topology changed at seed "+str(seed_value)): return
  for id in [1,2,3]:
   var polygon:=now.outline(id)
   if not check(polygon.size() in [6,8,12] and Geometry2D.triangulate_polygon(polygon).size()==3*(polygon.size()-2),"Invalid concave contour "+str(id)): return
   var decks:=Footprint.decks(polygon)
   var area:=0.0
   for deck in decks: area+=deck.get_area()
   var triangles:=Geometry2D.triangulate_polygon(polygon)
   var expected:=0.0
   for j in range(0,triangles.size(),3):
    expected+=absf((polygon[triangles[j+1]]-polygon[triangles[j]]).cross(polygon[triangles[j+2]]-polygon[triangles[j]]))*0.5
   if not check(is_equal_approx(area,expected) and area<old.module(id).half.x*old.module(id).half.y*4.0,"Decks do not match polygon"): return
   var door_count:=0
   for edge in now.wall_edges(id):
    if edge.header:
     door_count+=1
     if not check(is_equal_approx(edge.a.distance_to(edge.b),3.4),"Door lost portal width"): return
   var expected_doors:=0
   for link in now.links:
    if id==link.x or id==link.y: expected_doors+=1
   if not check(door_count==expected_doors,"A corridor no longer has a physical doorway"): return
 var scene=preload("res://main.tscn").instantiate()
 scene.settings_path="user://shape_room_settings.cfg"
 scene.store.path="user://shape_room_profile_%d.cfg"%OS.get_process_id()
 root.add_child(scene)
 await process_frame
 scene.new_run_geometry_version=11
 scene.build_world(true,121)
 await physics_frame
 await physics_frame
 if not check(scene.geometry_version==11 and scene.profile.checkpoint.geometry_version==11 and Checkpoint.valid(scene.profile.checkpoint),"Fresh run and persisted geometry v11"): return
 var state: PhysicsDirectSpaceState3D=scene.player.get_world_3d().direct_space_state
 var cutouts: Array[Vector2]=[Vector2(-6.3,-5.7),Vector2(6.25,-5.75),Vector2(6.25,6.25)]
 for id in [1,2,3]:
  var p: Vector2=cutouts[id-1]
  var center: Vector3=scene.layout.center(id)
  var outside:=center+Vector3(p.x,0,p.y)
  var inner:=center+Vector3(0,0,2.4)
  var missing_floor:=state.intersect_ray(PhysicsRayQueryParameters3D.create(outside+Vector3.UP*0.5,outside-Vector3.UP*0.3))
  var retained_floor:=state.intersect_ray(PhysicsRayQueryParameters3D.create(inner+Vector3.UP*0.5,inner-Vector3.UP*0.3))
  var directly_inside:=center+Vector3(p.x,0,[-2.65,-2.72,5.02][id-1])
  var probe:=PhysicsRayQueryParameters3D.create(outside+Vector3.UP*2.35,directly_inside+Vector3.UP*2.35)
  var wall_hit:=state.intersect_ray(probe)
  if not check(missing_floor.is_empty() and not retained_floor.is_empty(),"Physics floor still square or lost inside area "+str(id)): return
  if not check(scene.layout.room_at(outside)==-1 and not scene.navigation_rooms[id].valid(Vector2i(roundi(p.x),roundi(p.y))),"Map, room detection and nav do not agree"): return
  if not check(not wall_hit.is_empty() and wall_hit.collider.get_meta("footprint_wall",false),"New contour does not physically contain the room "+str(id)): return
 var old_saved: Dictionary=scene.profile.checkpoint.duplicate(true)
 old_saved.geometry_version=10
 if not check(Checkpoint.valid(old_saved),"Geometry v10 checkpoint rejected"): return
 scene.show_menu()
 scene.build_world(true,-1,false,old_saved)
 await physics_frame
 await physics_frame
 if not check(scene.in_run and scene.geometry_version==10 and scene.layout.outline(1).size()==4 and scene.layout.room_at(scene.layout.center(1)+Vector3(-6.3,0,-5.7))==1,"Resuming v10 relocated old walls"): return
 var file_path:=OS.get_environment("FAULT_BELOW_OUTLINE_EXPORT")
 if not file_path.is_empty():
  var file:=FileAccess.open(file_path,FileAccess.WRITE)
  if not check(file!=null,"Cannot export blueprint data"): return
  file.store_string(JSON.stringify([shape_rows(121,10),shape_rows(121,11),shape_rows(777,11)],"  "))
  file.close()
 print("PASS 120 seeds; outline / floor / collision / navigation; unchanged topology and v10 save")
 quit()
