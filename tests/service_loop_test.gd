extends SceneTree
const Layout=preload("res://src/floor_layout.gd")
const Footprint=preload("res://src/room_footprint.gd")
const Checkpoint=preload("res://src/checkpoint.gd")
func _initialize() -> void: call_deferred("run_test")
func check(ok: bool, message: String) -> bool:
 if not ok:
  push_error(message)
  quit(1)
 return ok
func vec(value: Vector2) -> Array:
 return [value.x,value.y]
func export_polygons(old: Layout, now: Layout) -> void:
 var path:=OS.get_environment("FAULT_BELOW_LOOP_EXPORT")
 if path.is_empty(): return
 var rows: Array=[]
 for layout in [old,now]:
  var polygon: Array=[]
  var hole: Array=[]
  var walls: Array=[]
  var strips: Array=[]
  for point in layout.outline(2): polygon.append(vec(point))
  for point in layout.interior(2): hole.append(vec(point))
  for edge in layout.wall_edges(2): walls.append({"a":vec(edge.a),"b":vec(edge.b),"header":edge.header})
  for deck in Footprint.decks(layout.outline(2),layout.interior(2)): strips.append([vec(deck.position),vec(deck.size)])
  rows.append({"polygon":polygon,"hole":hole,"walls":walls,"strips":strips,"version":layout.geometry_version})
 var out:=FileAccess.open(path,FileAccess.WRITE)
 out.store_string(JSON.stringify(rows,"  "))
 out.close()
func run_test() -> void:
 for seed_value in range(120):
  var old:=Layout.new(seed_value,0,0,2,11,1)
  var now:=Layout.new(seed_value,0,0,2,12,1)
  if not check(now.valid() and now.rooms==old.rooms and now.links==old.links and old.footprint_style(2)=="stepped" and now.footprint_style(2)=="loop","loop broke graph at seed "+str(seed_value)): return
  var outer:=now.outline(2)
  var core:=now.interior(2)
  if not check(Geometry2D.triangulate_polygon(outer).size()==3*(outer.size()-2) and Geometry2D.triangulate_polygon(core).size()==3*(core.size()-2),"invalid shell or core"): return
  var holes:=0
  for edge in now.wall_edges(2):
   if edge.header:
    holes+=1
    if not check(is_equal_approx(edge.a.distance_to(edge.b),3.4),"portal width changed"): return
  var links:=0
  for edge in now.links:
   if edge.x==2 or edge.y==2: links+=1
  if not check(holes==links,"external connection blocked"): return
  var spawn_points: Array[Vector2]=[Vector2(-4.15,-2.25),Vector2(4.3,0.85),Vector2(0,-5.6)]
  for spawn in spawn_points:
   if not check(Footprint.contains(spawn,outer,0.84,core),"combat spawn overlaps loop walls"): return
  if not check(now.room_at(now.center(2))==-1 and old.room_at(old.center(2))==2,"loop core still marked as a room"): return
 var scene=preload("res://main.tscn").instantiate()
 scene.settings_path="user://service_loop_test_controls.cfg"
 scene.store.path="user://service_loop_test_%d.cfg"%OS.get_process_id()
 root.add_child(scene)
 await process_frame
 scene.new_run_geometry_version=12
 scene.build_world(true,121)
 await physics_frame
 await physics_frame
 if not check(scene.geometry_version==12 and scene.profile.checkpoint.geometry_version==12 and Checkpoint.valid(scene.profile.checkpoint),"new shell did not persist"): return
 var center: Vector3=scene.layout.center(2)
 var state: PhysicsDirectSpaceState3D=scene.player.get_world_3d().direct_space_state
 var pocket:=center+Vector3(5.55,0,5.1)
 var left:=center+Vector3(-4.15,0,-1.7)
 var right:=center+Vector3(4.15,0,-0.75)
 for point in [left,right,pocket]:
  var floor_ray:=PhysicsRayQueryParameters3D.create(point+Vector3.UP*0.5,point-Vector3.UP*0.3)
  if not check(not state.intersect_ray(floor_ray).is_empty() and scene.layout.room_at(point)==2,"branch or pocket has no floor"): return
 var floor_core:=PhysicsRayQueryParameters3D.create(center+Vector3.UP*0.5,center-Vector3.UP*0.3)
 if not check(state.intersect_ray(floor_core).is_empty(),"solid core still has navigable deck"): return
 var inner_wall:=state.intersect_ray(PhysicsRayQueryParameters3D.create(left+Vector3.UP*0.8,center+Vector3.UP*0.8))
 if not check(not inner_wall.is_empty() and inner_wall.collider.get_meta("footprint_wall",false),"new inner wall has no collision"): return
 var nav=scene.navigation_rooms[2]
 if not check(not nav.valid(Vector2i.ZERO) and nav.valid(Vector2i(-4,0)) and nav.valid(Vector2i(4,0)),"AI navigation crosses the core"): return
 var reach: Array[Vector3]=nav.route(center+Vector3(0,0,5),center+Vector3(0,0,-5))
 if not check(not reach.is_empty() and reach.any(func(pt: Vector3): return absf(pt.x-center.x)>=3.0),"AI cannot route around laboratory core"): return
 var previous: Dictionary=scene.profile.checkpoint.duplicate(true)
 previous.geometry_version=11
 scene.show_menu()
 scene.build_world(true,-1,false,previous)
 await physics_frame
 await physics_frame
 if not check(scene.geometry_version==11 and scene.layout.interior(2).is_empty() and scene.layout.room_at(scene.layout.center(2))==2,"old v11 expedition changed layout"): return
 export_polygons(Layout.new(121,0,0,2,11,1),Layout.new(121,0,0,2,12,1))
 print("PASS service loop: 120 seeds, physical inner wall, two decks and pocket, AI connectivity, old save")
 quit()
