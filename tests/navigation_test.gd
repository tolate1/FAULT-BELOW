extends SceneTree
const Nav=preload("res://src/room_navigation.gd")
const Encounters=preload("res://src/encounters.gd")
const Enemy=preload("res://src/enemy.gd")
func _initialize() -> void:
 var nav:=Nav.new(Vector3.ZERO,[Rect2(-0.5,-2,1,4)])
 var path:=nav.route(Vector3(-3,0,0),Vector3(3,0,0))
 if path.size()<=6 or path.back()!=Vector3(3,0,0):
  push_error("Navigation fails to route around barrier")
  quit(1)
  return
 for point in path:
  if not nav.valid(Vector2i(roundi(point.x),roundi(point.z))):
   push_error("Route enters obstacle")
   quit(1)
   return
 # A full-height barrier in a wide module has a route along the extra row.
 var wide:=Nav.new(Vector3.ZERO,[Rect2(-0.2,-6.0,0.4,12.0)],Vector2(7.0,8.2))
 var narrow:=Nav.new(Vector3.ZERO,[Rect2(-0.2,-6.0,0.4,12.0)])
 var wide_path:=wide.route(Vector3(-3,0,0),Vector3(3,0,0))
 if wide.bounds!=Vector2i(6,7) or not wide.valid(Vector2i(0,7)) or wide.valid(Vector2i(7,0)) or wide_path.is_empty() or wide_path.back()!=Vector3(3,0,0) or not narrow.route(Vector3(-3,0,0),Vector3(3,0,0)).is_empty():
  push_error("Rectangular module bounds or legacy routing")
  quit(1)
  return
 for point in wide_path:
  if not wide.valid(Vector2i(roundi(point.x),roundi(point.z))):
   push_error("Wide module route crosses obstacle or wall")
   quit(1)
   return
 var offset:=Vector3(20,0,-40)
 var long_room:=Nav.new(offset,[],Vector2(8.2,7.0))
 if long_room.bounds!=Vector2i(7,6) or long_room.nearest(offset+Vector3(20,0,20))!=Vector2i(7,6) or long_room.route(offset,offset+Vector3(7,0,0)).back()!=offset+Vector3(7,0,0):
  push_error("Rectangular bounds at translated room")
  quit(1)
  return
 var dynamic_nav:=Nav.new(Vector3.ZERO)
 var direct:=dynamic_nav.route(Vector3(0,0,-3),Vector3(0,0,3))
 if not dynamic_nav.add_temporary(17,Rect2(-1.1,-0.13,2.2,0.26)) or dynamic_nav.valid(Vector2i.ZERO) or dynamic_nav.add_temporary(17,Rect2(-1,-1,2,2)):
  push_error("Temporary cover registration")
  quit(1)
  return
 var detour:=dynamic_nav.route(Vector3(0,0,-3),Vector3(0,0,3))
 if detour.size()<=direct.size() or detour.back()!=Vector3(0,0,3):
  push_error("Temporary cover route detour")
  quit(1)
  return
 dynamic_nav.remove_temporary(17)
 if not dynamic_nav.valid(Vector2i.ZERO) or dynamic_nav.route(Vector3(0,0,-3),Vector3(0,0,3))!=direct or dynamic_nav.add_temporary(18,Rect2(-7,-0.2,14,0.4)) or not dynamic_nav.temporary.is_empty():
  push_error("Temporary cover cleanup or disconnected-grid rejection")
  quit(1)
  return
 var types: Dictionary={}
 for sector in range(1,4):
  for room in [1,2]:
   for id in Encounters.roster(sector,room):
    if not Enemy.TYPES.has(id):
     push_error("Unknown enemy "+id)
     quit(1)
     return
    types[id]=true
 if types.size()!=10:
  push_error("Missing enemy archetypes")
  quit(1)
  return
 var elites: Dictionary={}
 for seed_value in range(100):
  elites[Encounters.elite(2,2,0,seed_value)]=true
 if elites.size()!=5:
  push_error("Elite pool")
  quit(1)
  return
 print("Navigation failures: 0; 10 archetypes; 5 elite modifiers")
 quit()
