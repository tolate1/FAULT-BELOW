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
 var path:=OS.get_environment("FAULT_BELOW_FORK_EXPORT")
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
  var old:=Layout.new(seed_value,0,0,2,12,1)
  var now:=Layout.new(seed_value,0,0,2,13,1)
  if not check(now.valid() and now.rooms==old.rooms and now.links==old.links and old.footprint_style(2)=="loop" and now.footprint_style(2)=="fork","fork changed room graph at seed "+str(seed_value)): return
  var outer:=now.outline(2)
  if not check(now.interior(2).is_empty() and Geometry2D.triangulate_polygon(outer).size()==3*(outer.size()-2),"invalid outline"): return
  var openings:=0
  for edge in now.wall_edges(2):
   if edge.header:
    openings+=1
    if not check(is_equal_approx(edge.a.distance_to(edge.b),3.4),"portal width changed"): return
  var links:=0
  for edge in now.links:
   if edge.x==2 or edge.y==2: links+=1
  if not check(openings==links,"external connection blocked"): return
  for p in [Vector2(-4.15,2.65),Vector2(4.25,0.55),Vector2(-0.25,-4.65)]:
   if not check(Footprint.contains(p,outer,0.84),"spawn overlaps fork walls"): return
  var center:=now.center(2)
  if not check(now.room_at(center+Vector3(0,0,2.5))==-1 and now.room_at(center+Vector3(2.78,0,5.25))==-1,"U mouth is a traversable floor"): return
 var scene=preload("res://main.tscn").instantiate()
 scene.settings_path="user://service_fork_controls.cfg"
 scene.store.path="user://service_fork_%d.cfg"%OS.get_process_id()
 root.add_child(scene)
 await process_frame
 scene.build_world(true,121)
 await physics_frame
 await physics_frame
 if not check(scene.geometry_version==13 and scene.profile.checkpoint.geometry_version==13 and Checkpoint.valid(scene.profile.checkpoint),"new shell did not persist"): return
 var center: Vector3=scene.layout.center(2)
 var state: PhysicsDirectSpaceState3D=scene.player.get_world_3d().direct_space_state
 for p in [Vector3(-4.2,0,3.55),Vector3(4.8,0,5.2),Vector3(-0.75,0,0),Vector3(0,0,-4.5),Vector3(0,0,5.1)]:
  var q:=PhysicsRayQueryParameters3D.create(center+p+Vector3.UP*0.5,center+p-Vector3.UP*0.3)
  if not check(not state.intersect_ray(q).is_empty() and scene.layout.room_at(center+p)==2,"missing branch deck"): return
 for p in [Vector3(0,0,2.6),Vector3(2.8,0,5.25)]:
  var q:=PhysicsRayQueryParameters3D.create(center+p+Vector3.UP*0.5,center+p-Vector3.UP*0.3)
  if not check(state.intersect_ray(q).is_empty(),"U cutout has physical floor"): return
 var left:=Vector3(-4.2,0.9,5.1)
 var right:=Vector3(4.8,0.9,5.1)
 var hit:=state.intersect_ray(PhysicsRayQueryParameters3D.create(center+left,center+right))
 if not check(not hit.is_empty() and hit.collider.get_meta("footprint_wall",false),"exterior wall did not separate tips"): return
 var nav=scene.navigation_rooms[2]
 var reach: Array[Vector3]=nav.route(center+left,center+right)
 if not check(not reach.is_empty() and reach.any(func(pt: Vector3): return pt.z-center.z<=-4.0) and not nav.valid(Vector2i(0,3)),"AI cannot walk the top of the U, or crosses the void"): return
 var previous: Dictionary=scene.profile.checkpoint.duplicate(true)
 previous.geometry_version=12
 scene.show_menu()
 scene.build_world(true,-1,false,previous)
 await physics_frame
 await physics_frame
 if not check(scene.geometry_version==12 and scene.layout.footprint_style(2)=="loop" and not scene.layout.interior(2).is_empty(),"old v12 changed layout"): return
 export_polygons(Layout.new(121,0,0,2,12,1),Layout.new(121,0,0,2,13,1))
 print("PASS service fork: 120 seeds; compass doors, decks and cutouts; AI crossbar; preserved v12 checkpoint")
 quit()
