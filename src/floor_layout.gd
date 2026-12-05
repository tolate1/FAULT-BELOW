extends RefCounted
const Footprint=preload("res://src/room_footprint.gd")
const Modules=preload("res://src/room_modules.gd")
const STEP := 20.0
const HALF := 7.0
const DIRS = [Vector2i(1,0),Vector2i(-1,0),Vector2i(0,1),Vector2i(0,-1)]
const MAIN = ["start","combat","combat","boss","exit"]
const SIDE = ["shop","wheel","cleanser","supply"]
var rooms: Array[Dictionary] = []
var links: Array[Vector2i] = []
var seed_value: int
var extra_shops: int=0
var extra_wheels: int=0
var event_count: int=0
var geometry_version: int=1
var biome: int=1
var footprints: Dictionary={}
var rng := RandomNumberGenerator.new()
func _init(value: int,shops: int=0,wheels: int=0,events: int=0,geometry: int=1,sector: int=1) -> void:
 geometry_version=clampi(geometry,1,Footprint.VERSION)
 biome=clampi(sector,1,3)
 event_count=clampi(events,0,2)
 extra_shops=clampi(shops,0,2)
 extra_wheels=clampi(wheels,0,2)
 seed_value=value
 rng.seed=value
 for attempt in range(24):
  if generate():
   return
 # Deterministic known-good fallback.
 rooms.clear()
 links.clear()
 for i in range(5):
  add_room(Vector2i(0,-i),MAIN[i],i-1)
 add_room(Vector2i(-1,-1),"shop",1)
 add_room(Vector2i(1,-1),"wheel",1)
 add_room(Vector2i(-1,-2),"cleanser",2)
 add_room(Vector2i(1,-2),"supply",2)
 append_bonus_rooms()
 append_shortcut()
func add_room(cell: Vector2i,kind: String,parent: int) -> void:
 var id := rooms.size()
 rooms.append({"cell":cell,"kind":kind,"variant":rng.randi_range(0,2)})
 if parent>=0:
  links.append(Vector2i(parent,id))
func free_neighbors(cell: Vector2i) -> Array[Vector2i]:
 var result: Array[Vector2i] = []
 for direction in DIRS:
  var next: Vector2i=cell+direction
  if id_at(next)<0:
   result.append(next)
 return result
func id_at(cell: Vector2i) -> int:
 for i in range(rooms.size()):
  if rooms[i].cell==cell:
   return i
 return -1
func generate() -> bool:
 rooms.clear()
 links.clear()
 add_room(Vector2i.ZERO,"start",-1)
 # Always face the initial door at spawn; remaining route varies by seed.
 add_room(Vector2i(0,-1),"combat",0)
 for i in range(2,MAIN.size()):
  var choices := free_neighbors(rooms[i-1].cell)
  if choices.is_empty():
   return false
  add_room(choices[rng.randi_range(0,choices.size()-1)],MAIN[i],i-1)
 for kind in SIDE:
  var choices: Array[Dictionary]=[]
  for parent in [1,2]:
   for cell in free_neighbors(rooms[parent].cell):
    choices.append({"cell":cell,"parent":parent})
  if choices.is_empty():
   return false
  var pick: Dictionary=choices[rng.randi_range(0,choices.size()-1)]
  add_room(pick.cell,kind,pick.parent)
 append_bonus_rooms()
 append_shortcut()
 return valid()
func append_bonus_rooms() -> void:
 var kinds: Array[String]=[]
 for i in range(extra_shops):
  kinds.append("shop")
 for i in range(extra_wheels):
  kinds.append("wheel")
 for i in range(event_count):
  kinds.append("event")
 if geometry_version>=2: kinds.append("explore")
 for kind in kinds:
  var choices: Array[Dictionary]=[]
  # Prefer the last pre-boss combat room, then side rooms. Never attach behind the boss gate.
  for parent in range(rooms.size()):
   if parent in [0,3,4]:
    continue
   for cell in free_neighbors(rooms[parent].cell):
    var distance: Vector2i=cell-rooms[2].cell
    choices.append({"cell":cell,"parent":parent,"distance":absi(distance.x)+absi(distance.y)})
  if choices.is_empty():
   # The start has spare exits if the other accessible rooms are enclosed.
   for cell in free_neighbors(rooms[0].cell):
    choices.append({"cell":cell,"parent":0,"distance":99})
  if choices.is_empty():
   return
  var best:=999
  for candidate in choices:
   best=mini(best,int(candidate.distance))
  var nearest: Array[Dictionary]=[]
  for candidate in choices:
   if candidate.distance==best:
    nearest.append(candidate)
  var pick: Dictionary=nearest[rng.randi_range(0,nearest.size()-1)]
  add_room(pick.cell,kind,pick.parent)
# A single optional loop among pre-boss side rooms. The original tree is
# preserved byte-for-byte, including room IDs, RNG consumption and gates.
func expected_shortcut() -> Vector2i:
 if geometry_version<6: return Vector2i(-1,-1)
 var options: Array[Vector2i]=[]
 for a in range(5,rooms.size()):
  for b in range(a+1,rooms.size()):
   var diff: Vector2i=rooms[a].cell-rooms[b].cell
   if absi(diff.x)+absi(diff.y)!=1: continue
   var edge:=Vector2i(a,b)
   # Only consider the original tree; validation also calls this after adding the loop.
   if edge not in links.slice(0,rooms.size()-1):
    options.append(edge)
 if options.is_empty(): return Vector2i(-1,-1)
 return options[posmod(seed_value,options.size())]
func append_shortcut() -> void:
 var edge:=expected_shortcut()
 if edge.x>=0: links.append(edge)
func shortcut() -> Vector2i:
 return links.back() if links.size()==rooms.size() else Vector2i(-1,-1)
func center(id: int) -> Vector3:
 var cell: Vector2i=rooms[id].cell
 return Vector3(cell.x*STEP,0,cell.y*STEP)
func connected(a: int,b: int) -> bool:
 return Vector2i(a,b) in links or Vector2i(b,a) in links
func has_opening(id: int,direction: Vector2i) -> bool:
 var other := id_at(rooms[id].cell+direction)
 return other>=0 and connected(id,other)
func module(id: int) -> Dictionary:
 return Modules.spec(rooms[id].kind,rooms[id].variant,biome,geometry_version)
func footprint_style(id: int) -> String:
 return Footprint.variant(id,biome,geometry_version)
func outline(id: int) -> PackedVector2Array:
 if not footprints.has(id):
  footprints[id]=Footprint.points(module(id).half,footprint_style(id))
 return footprints[id]
func interior(id: int) -> PackedVector2Array:
 return Footprint.inner(footprint_style(id))
func wall_edges(id: int) -> Array[Dictionary]:
 var doors: Array[Vector2i]=[]
 for dir in DIRS:
  if has_opening(id,dir): doors.append(dir)
 var segments:=Footprint.edges(outline(id),module(id).half,doors)
 segments.append_array(Footprint.edges(interior(id),Vector2.ZERO,[]))
 return segments
func room_at(pos: Vector3) -> int:
 for i in range(rooms.size()):
  var relative := pos-center(i)
  var half: Vector2=module(i).half
  if absf(relative.x)<half.x and absf(relative.z)<half.y:
   if footprint_style(i).is_empty() or Footprint.contains(Vector2(relative.x,relative.z),outline(i),0.0,interior(i)):
    return i
 return -1
func valid() -> bool:
 if rooms.size()!=9+extra_shops+extra_wheels+event_count+(1 if geometry_version>=2 else 0):
  return false
 var expected:=expected_shortcut()
 if links.size()!=rooms.size()-1+(1 if expected.x>=0 else 0): return false
 if expected.x>=0 and links.back()!=expected: return false
 var occupied: Dictionary={}
 for room in rooms:
  if occupied.has(room.cell):
   return false
  occupied[room.cell]=true
 var seen: Dictionary={0:true}
 for edge in links.slice(0,rooms.size()-1):
  if edge.x<0 or edge.y>=rooms.size() or edge.x>=edge.y or not seen.has(edge.x) or seen.has(edge.y):
   return false
  var diff: Vector2i=rooms[edge.x].cell-rooms[edge.y].cell
  if abs(diff.x)+abs(diff.y)!=1:
   return false
  seen[edge.y]=true
 for i in range(5):
  if rooms[i].kind!=MAIN[i] or (i>0 and not connected(i-1,i)):
   return false
 for i in range(SIDE.size()):
  if rooms[5+i].kind!=SIDE[i]:
   return false
 var shops:=0
 var wheels:=0
 var events:=0
 var exploration:=0
 var safe: Dictionary={0:true}
 for edge in links.slice(0,rooms.size()-1):
  if safe.has(edge.x) and edge.y not in [3,4]:
   safe[edge.y]=true
 for i in range(9,rooms.size()):
  if not safe.has(i):
   return false
  if rooms[i].kind=="shop":
   shops+=1
  elif rooms[i].kind=="wheel":
   wheels+=1
  elif rooms[i].kind=="event":
   events+=1
  elif rooms[i].kind=="explore":
   exploration+=1
  else:
   return false
 return seen.size()==rooms.size() and shops==extra_shops and wheels==extra_wheels and events==event_count and exploration==(1 if geometry_version>=2 else 0)
