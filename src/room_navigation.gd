extends RefCounted
# Small deterministic navigation grid for one graybox combat room.
# Grid cells are expanded around static obstacles for the agent's radius.
const HALF:=6
const DIRS=[Vector2i(1,0),Vector2i(-1,0),Vector2i(0,1),Vector2i(0,-1)]
var blocked: Dictionary={}
var center: Vector3
func _init(origin: Vector3,obstacles: Array=[]) -> void:
 center=origin
 for x in range(-HALF,HALF+1):
  for z in range(-HALF,HALF+1):
   var cell:=Vector2i(x,z)
   for rect in obstacles:
    if rect.grow(0.78).has_point(Vector2(x,z)):
     blocked[cell]=true
     break
func valid(cell: Vector2i) -> bool:
 return absi(cell.x)<=HALF and absi(cell.y)<=HALF and not blocked.has(cell)
func nearest(pos: Vector3) -> Vector2i:
 var local:=pos-center
 var cell:=Vector2i(clampi(roundi(local.x),-HALF,HALF),clampi(roundi(local.z),-HALF,HALF))
 if valid(cell):
  return cell
 var best:=Vector2i.ZERO
 var distance:=INF
 for x in range(-HALF,HALF+1):
  for z in range(-HALF,HALF+1):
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
