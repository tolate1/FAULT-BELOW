extends RefCounted
const STEP := 20.0
const HALF := 7.0
const DIRS = [Vector2i(1,0),Vector2i(-1,0),Vector2i(0,1),Vector2i(0,-1)]
const MAIN = ["start","combat","combat","boss","exit"]
const SIDE = ["shop","wheel","cleanser","supply"]
var rooms: Array[Dictionary] = []
var links: Array[Vector2i] = []
var seed_value: int
var rng := RandomNumberGenerator.new()
func _init(value: int) -> void:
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
 return valid()
func center(id: int) -> Vector3:
 var cell: Vector2i=rooms[id].cell
 return Vector3(cell.x*STEP,0,cell.y*STEP)
func connected(a: int,b: int) -> bool:
 return Vector2i(a,b) in links or Vector2i(b,a) in links
func has_opening(id: int,direction: Vector2i) -> bool:
 var other := id_at(rooms[id].cell+direction)
 return other>=0 and connected(id,other)
func room_at(pos: Vector3) -> int:
 for i in range(rooms.size()):
  var relative := pos-center(i)
  if absf(relative.x)<HALF and absf(relative.z)<HALF:
   return i
 return -1
func valid() -> bool:
 if rooms.size()!=9 or links.size()!=8:
  return false
 var occupied: Dictionary={}
 for room in rooms:
  if occupied.has(room.cell):
   return false
  occupied[room.cell]=true
 var seen: Dictionary={0:true}
 for edge in links:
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
 return seen.size()==rooms.size()
