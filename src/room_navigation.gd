extends RefCounted
# Small deterministic navigation grid for one graybox combat room.
# Grid cells are expanded around static obstacles for the agent's radius.
const Footprint=preload("res://src/room_footprint.gd")
const HALF:=6
const DIRS=[Vector2i(1,0),Vector2i(-1,0),Vector2i(0,1),Vector2i(0,-1)]
var blocked: Dictionary={}
var temporary: Dictionary={}
var center: Vector3
var bounds: Vector2i=Vector2i(HALF,HALF)
func _init(origin: Vector3,obstacles: Array=[],room_half: Vector2=Vector2(7,7),outline: PackedVector2Array=PackedVector2Array(),hole: PackedVector2Array=PackedVector2Array()) -> void:
 center=origin
 # Retain a full metre of clearance from each enclosing wall.
 bounds=Vector2i(clampi(floori(room_half.x-1.0),1,16),clampi(floori(room_half.y-1.0),1,16))
 for x in range(-bounds.x,bounds.x+1):
  for z in range(-bounds.y,bounds.y+1):
   var cell:=Vector2i(x,z)
   if not outline.is_empty() and not Footprint.contains(Vector2(cell),outline,0.79,hole):
    blocked[cell]=true
    continue
   for rect in obstacles:
    if rect.grow(0.78).has_point(Vector2(x,z)):
     blocked[cell]=true
     break
func valid(cell: Vector2i) -> bool:
 if absi(cell.x)>bounds.x or absi(cell.y)>bounds.y or blocked.has(cell): return false
 for cells in temporary.values():
  if cells.has(cell): return false
 return true
# Reject a cover placement that divides the currently walkable grid.
func add_temporary(id: int,rect: Rect2) -> bool:
 if temporary.has(id): return false
 var cells: Dictionary={}
 var expanded:=rect.grow(0.78)
 for x in range(-bounds.x,bounds.x+1):
  for z in range(-bounds.y,bounds.y+1):
   var cell:=Vector2i(x,z)
   if expanded.has_point(Vector2(x,z)): cells[cell]=true
 temporary[id]=cells
 var open_cells: Array[Vector2i]=[]
 for x in range(-bounds.x,bounds.x+1):
  for z in range(-bounds.y,bounds.y+1):
   var cell:=Vector2i(x,z)
   if valid(cell): open_cells.append(cell)
 if open_cells.is_empty():
  temporary.erase(id)
  return false
 var frontier: Array[Vector2i]=[open_cells[0]]
 var seen: Dictionary={open_cells[0]:true}
 var cursor:=0
 while cursor<frontier.size():
  var cell:=frontier[cursor]
  cursor+=1
  for direction in DIRS:
   var next: Vector2i=cell+direction
   if valid(next) and not seen.has(next):
    seen[next]=true
    frontier.append(next)
 if seen.size()!=open_cells.size():
  temporary.erase(id)
  return false
 return true
func remove_temporary(id: int) -> void:
 temporary.erase(id)
func nearest(pos: Vector3) -> Vector2i:
 var local:=pos-center
 var cell:=Vector2i(clampi(roundi(local.x),-bounds.x,bounds.x),clampi(roundi(local.z),-bounds.y,bounds.y))
 if valid(cell):
  return cell
 var best:=Vector2i.ZERO
 var distance:=INF
 for x in range(-bounds.x,bounds.x+1):
  for z in range(-bounds.y,bounds.y+1):
   var candidate:=Vector2i(x,z)
   if valid(candidate) and Vector2(candidate).distance_squared_to(Vector2(local.x,local.z))<distance:
    best=candidate
    distance=Vector2(candidate).distance_squared_to(Vector2(local.x,local.z))
 return best
func route(from: Vector3,to: Vector3) -> Array[Vector3]:
 var start:=nearest(from)
 var goal:=nearest(to)
 var result: Array[Vector3]=[]
 if not valid(start) or not valid(goal):
  return result
 var frontier: Array[Vector2i]=[start]
 var parents: Dictionary={start:start}
 var cursor:=0
 while cursor<frontier.size():
  var cell:=frontier[cursor]
  cursor+=1
  if cell==goal:
   break
  for direction in DIRS:
   var next: Vector2i=cell+direction
   if valid(next) and not parents.has(next):
    parents[next]=cell
    frontier.append(next)
 if not parents.has(goal):
  return result
 var step:=goal
 while step!=start:
  result.push_front(center+Vector3(step.x,0,step.y))
  step=parents[step]
 return result
