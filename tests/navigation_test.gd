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
