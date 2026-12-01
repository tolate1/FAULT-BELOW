extends RefCounted
# Module envelopes keep the existing cardinal grid contract but change the physical geometry.
const ROLES=["transit","combat","boss","trade","event","explore"]
const BIOMES=["Research complex","Maintenance tunnels","Dead forest"]
const COLORS=[Color(0.38,0.46,0.48),Color(0.44,0.38,0.29),Color(0.32,0.40,0.30)]
const WALLS=[Color(0.31,0.39,0.42),Color(0.36,0.31,0.25),Color(0.27,0.34,0.25)]
static func role(kind: String) -> String:
 if kind in ["start","exit"]: return "transit"
 if kind in ["shop","wheel","cleanser","supply"]: return "trade"
 return kind
static func spec(kind: String,variant: int,biome: int,version: int) -> Dictionary:
 if version==1: return {"id":"legacy","half":Vector2(7,7),"height":4.0}
 var r:=role(kind)
 var v:=clampi(variant,0,2)
 var b:=clampi(biome-1,0,2)
 var half:=Vector2(7.0,7.0)
 var height:=4.0
 match r:
  "transit": half=[Vector2(7,7.6),Vector2(7.8,7),Vector2(7.4,7.4)][v]
  "combat": half=[Vector2(8.1,7),Vector2(7,8.1),Vector2(7.8,7.8)][v]
  "boss": half=[Vector2(8,8),Vector2(8.2,7.5),Vector2(7.5,8.2)][v]
  "trade": half=[Vector2(7.2,7.8),Vector2(7.8,7.2),Vector2(7.4,7.4)][v]
  "event": half=[Vector2(7.8,7.2),Vector2(7.2,7.8),Vector2(8,8)][v]
  "explore": half=[Vector2(8,7.6),Vector2(7.6,8),Vector2(8.2,8.2)][v]
 height=4.4+float(v)*0.45+float(b)*0.55
 if r in ["boss","explore"]: height+=0.7
 return {"id":"%d:%s:%d"%[biome,r,v],"half":half,"height":height}
static func corridor(a: Vector3,b: Vector3,ha: Vector2,hb: Vector2) -> Dictionary:
 var along_x:=absf(a.x-b.x)>1.0
 var dir: Vector3=(b-a).normalized()
 var first:=a+dir*(ha.x if along_x else ha.y)
 var last:=b-dir*(hb.x if along_x else hb.y)
 return {"middle":(first+last)*0.5,"length":first.distance_to(last)+0.4,"along_x":along_x}

static func cover(variant: int,biome: int,version: int) -> Array[Dictionary]:
 var corners: Array[Vector3]=[]
 if variant==0:
  corners.assign([Vector3(-4.8,0,-4.8),Vector3(4.8,0,4.8)])
 else:
  corners.assign([Vector3(-4.8,0,4.8),Vector3(4.8,0,-4.8)])
 if variant==2: corners.append(Vector3(4.8,0,4.8))
 var result: Array[Dictionary]=[]
 for i in range(corners.size()):
  var shape:=Vector3(1.5,1.3,1.5)
  var color:=Color(0.28,0.32,0.34)
  var form: String="box"
  if version>=3:
   match biome:
    1:
     shape=Vector3(2.0,1.15,1.15) if (i+variant)%2==0 else Vector3(1.1,1.75,1.65)
     color=Color(0.35,0.44,0.48)
    2:
     shape=Vector3(1.35,2.1,1.35) if i==0 else Vector3(2.1,1.0,1.1)
     color=Color(0.38,0.33,0.26)
    3:
     if (i+variant)%2==0:
      shape=Vector3(1.25,4.3,1.25)
      color=Color(0.25,0.20,0.14)
      form="trunk"
     else:
      shape=Vector3(1.8,1.05,1.6)
      color=Color(0.30,0.35,0.29)
  var p:=corners[i]+Vector3.UP*shape.y*0.5
  result.append({"position":p,"size":shape,"color":color,"form":form})
 return result

# Nine authored structural kits for transit rooms. The central crossing,
# spawn area and all four door approaches remain unoccupied.
static func architecture(kind: String,variant: int,biome: int,version: int) -> Array[Dictionary]:
 var parts: Array[Dictionary]=[]
 if version>=9 and kind in ["combat","boss"]:
  return arena_architecture(kind,variant,biome)
 if version>=8 and role(kind) in ["trade","event"]:
  return side_architecture(role(kind),variant,biome)
 if version<7 or role(kind)!="transit": return parts
 var v:=clampi(variant,0,2)
 var b:=clampi(biome,1,3)
 var descriptors: Array=[]
 match b:
  1:
   match v:
    0: # Laboratory observation cells
     descriptors=[[-5.2,-4.2,0.32,2.4,2.8],[-4.0,-5.5,2.4,2.4,0.32],[5.2,4.2,0.32,2.4,2.8],[4.0,5.5,2.4,2.4,0.32]]
    1: # Containment columns and low workstations
     descriptors=[[-5.3,-5.3,1.0,3.8,1.0],[5.3,-5.3,1.0,3.8,1.0],[-4.7,4.7,2.4,0.9,1.2],[4.7,4.7,1.2,0.9,2.4]]
    2: # Angled-path equipment bays (orthogonal partitions)
     descriptors=[[-4.9,-4.9,2.6,1.55,0.5],[-5.8,-4.3,0.5,1.55,1.6],[4.9,4.9,0.5,1.55,2.6],[4.3,5.8,1.6,1.55,0.5]]
  2:
   match v:
    0: # Heavy pump banks
     descriptors=[[-4.9,-4.9,2.6,2.0,1.8],[4.9,4.9,1.8,2.0,2.6]]
    1: # Reinforced service piers
     descriptors=[[-5.2,-5.2,1.45,3.8,1.45],[5.2,-5.2,1.45,3.8,1.45],[-5.2,5.2,1.45,3.8,1.45],[5.2,5.2,1.45,3.8,1.45]]
    2: # Staggered storage partitions
     descriptors=[[-4.8,-5.6,2.6,1.2,0.8],[-5.6,-4.1,0.8,2.4,1.4],[4.8,5.6,2.6,1.2,0.8],[5.6,4.1,0.8,2.4,1.4]]
  3:
   match v:
    0: # Ruined boundary walls
     descriptors=[[-5.1,-4.9,0.55,1.6,2.8],[4.9,5.1,2.8,1.6,0.55]]
    1: # Broken stone monoliths
     descriptors=[[-5.2,-5.2,1.5,3.1,1.2],[5.2,5.2,1.2,2.3,1.5],[-4.6,4.6,1.8,0.65,1.8]]
    2: # Collapsed foundations
     descriptors=[[-4.8,-4.8,2.4,0.65,2.4],[4.8,-4.8,2.4,0.9,1.4],[4.8,4.8,1.4,1.1,2.4]]
 for row in descriptors:
  var size:=Vector3(row[2],row[3],row[4])
  parts.append({"position":Vector3(row[0],size.y*0.5,row[1]),"size":size,"color":WALLS[b-1].lightened(0.10)})
 return parts

# Authored trade/event structures use edge strips and overhead spans.
# Rows: x, z, width, height, depth, base elevation.
static func side_architecture(room_role: String,variant: int,biome: int) -> Array[Dictionary]:
 var index:=clampi(biome-1,0,2)*3+clampi(variant,0,2)
 var trade=[
  [[-6.2,-4.6,0.35,2.4,2.8,0],[6.2,4.6,0.35,2.4,2.8,0],[-4.7,-5.5,3.0,0.28,1.3,2.7],[4.7,5.5,3.0,0.28,1.3,2.7]],
  [[-6.3,4.5,0.55,3.0,0.65,0],[6.3,-4.5,0.55,3.0,0.65,0],[-4.8,4.5,3.4,0.45,0.8,3.0],[4.8,-4.5,3.4,0.45,0.8,3.0]],
  [[-6.3,-5.6,0.4,2.8,1.2,0],[6.3,5.6,0.4,2.8,1.2,0],[-4.7,-4.7,3.1,0.55,2.7,2.75],[4.7,4.7,2.7,0.55,3.1,2.75]],
  [[-6.2,4.7,0.5,2.6,2.6,0],[6.2,-4.7,0.5,2.6,2.6,0],[-4.7,5.1,2.8,0.6,1.1,2.8],[4.7,-5.1,2.8,0.6,1.1,2.8]],
  [[-6.3,-5.5,0.6,3.4,0.6,0],[6.3,5.5,0.6,3.4,0.6,0],[-4.8,-5.5,3.4,0.4,0.65,3.15],[4.8,5.5,3.4,0.4,0.65,3.15]],
  [[-6.25,4.9,0.45,2.1,2.5,0],[6.25,-4.9,0.45,2.1,2.5,0],[-4.8,4.8,3.0,0.2,2.8,2.65],[-4.8,4.8,3.0,0.2,2.8,3.25]],
  [[-6.25,-4.7,0.45,1.25,2.6,0],[6.25,4.7,0.45,1.65,2.6,0],[-5.0,-6.15,2.5,0.9,0.4,0],[5.0,6.15,2.5,1.15,0.4,0]],
  [[-6.25,5.5,0.65,2.8,0.8,0],[6.25,-5.5,0.65,2.8,0.8,0],[-4.8,5.5,3.4,0.6,1.2,2.8],[4.8,-5.5,3.4,0.6,1.2,2.8]],
  [[-6.3,-5.2,0.5,2.0,1.4,0],[6.3,5.2,0.5,2.8,1.4,0],[-6.3,5.2,0.5,1.5,1.4,0],[6.3,-5.2,0.5,0.85,1.4,0]]
 ]
 var event=[
  [[-5.5,5.2,0.35,2.2,2.0,0],[-4.9,6.1,1.6,2.2,0.35,0],[5.5,5.2,0.35,2.2,2.0,0],[4.9,6.1,1.6,2.2,0.35,0]],
  [[-5.5,5.5,1.35,2.5,1.2,0],[5.6,5.6,1.1,1.0,1.1,0],[5.4,5.4,2.0,0.35,1.7,2.7]],
  [[-5.7,4.8,0.45,1.3,1.7,0],[-4.8,5.9,2.0,1.3,0.45,0],[5.5,5.4,1.6,1.85,1.1,0]],
  [[-5.4,5.4,1.8,1.9,1.5,0],[5.5,5.5,1.2,2.8,1.4,0]],
  [[-5.8,5.5,0.5,3.2,1.5,0],[5.8,5.5,0.5,3.2,1.5,0],[-5.0,5.5,1.8,0.45,1.5,2.8],[5.0,5.5,1.8,0.45,1.5,2.8]],
  [[-5.6,5.3,0.45,2.5,2.1,0],[-4.9,6.2,1.7,1.0,0.35,0],[5.4,5.4,1.7,1.6,1.7,0]],
  [[-5.6,5.2,0.55,1.7,2.0,0],[5.2,5.6,2.0,1.45,0.55,0]],
  [[-5.4,5.4,1.8,0.65,1.6,0],[5.5,5.5,1.15,3.0,1.25,0]],
  [[-5.5,5.5,1.15,1.2,1.15,0],[5.8,4.8,0.5,2.0,1.8,0],[4.9,5.9,1.8,0.9,0.5,0]]
 ]
 var rows: Array=trade[index] if room_role=="trade" else event[index]
 var result: Array[Dictionary]=[]
 for row in rows:
  var size:=Vector3(row[2],row[3],row[4])
  result.append({"position":Vector3(row[0],float(row[5])+size.y*0.5,row[1]),"size":size,"color":WALLS[clampi(biome-1,0,2)].lightened(0.08)})
 return result

# Optional crouch shortcut across a partition within the exploration room.
static func vent(version: int) -> Dictionary:
 if version<8: return {}
 return {"x":4.5,"z":3.65,"width":1.45,"height":1.28,"length":2.5,"partition_height":2.5,"end_x":6.85,"start_x":2.65}

# Nine biome/variant route patterns keep the optional upper combat route away
# from reserved spawns, objective zones and all four doorway approaches.
static func vertical_route(variant: int,biome: int) -> Dictionary:
 var routes=[
  {"x":1.5,"start_z":-5.0,"direction":1.0,"id":"east-south"},
  {"x":-1.5,"start_z":-5.0,"direction":1.0,"id":"west-south"},
  {"x":1.5,"start_z":5.0,"direction":-1.0,"id":"east-north"},
  {"x":-1.5,"start_z":5.0,"direction":-1.0,"id":"west-north"},
  {"x":1.5,"start_z":-5.4,"direction":1.0,"id":"east-south-deep"},
  {"x":-1.5,"start_z":-5.4,"direction":1.0,"id":"west-south-deep"},
  {"x":1.5,"start_z":5.4,"direction":-1.0,"id":"east-north-deep"},
  {"x":-1.5,"start_z":5.4,"direction":-1.0,"id":"west-north-deep"},
  {"x":1.5,"start_z":-4.6,"direction":1.0,"id":"east-south-inner"}
 ]
 return routes[clampi(biome-1,0,2)*3+clampi(variant,0,2)]

# Arena architecture lives outside the legacy cover, enemy/objective spawn
# slots and the four door approaches. Indoor gantries are physically solid;
# forest variants preserve open sky over the central combat space.
static func arena_architecture(kind: String,variant: int,biome: int) -> Array[Dictionary]:
 var index:=clampi(biome-1,0,2)*3+clampi(variant,0,2)
 # Rows: x, z, width, height, depth, base elevation.
 var combat=[
  [[-6.4,-4.7,0.4,2.6,2.4,0],[6.4,4.7,0.4,2.6,2.4,0],[-5.0,-6.3,2.5,0.9,0.35,0],[5.0,6.3,2.5,0.9,0.35,0]],
  [[-6.35,4.9,0.5,3.0,2.2,0],[6.35,-4.9,0.5,3.0,2.2,0],[-5.0,5.1,2.9,0.3,1.3,2.9],[5.0,-5.1,2.9,0.3,1.3,2.9]],
  [[-6.35,-5.6,0.45,2.0,1.1,0],[6.35,-5.6,0.45,2.0,1.1,0],[-5.0,-6.35,2.2,1.6,0.35,0],[5.0,-6.35,2.2,1.6,0.35,0],[6.35,5.6,0.45,1.2,1.1,0]],
  [[-6.35,4.7,0.55,2.8,2.7,0],[6.35,-4.7,0.55,2.8,2.7,0],[-4.9,6.35,2.3,2.4,0.35,0]],
  [[-6.4,-5.2,0.45,3.4,1.15,0],[6.4,5.2,0.45,3.4,1.15,0],[-4.9,-5.2,3.0,0.45,1.0,3.1],[4.9,5.2,3.0,0.45,1.0,3.1]],
  [[-6.4,-4.5,0.45,1.25,2.5,0],[6.4,4.5,0.45,1.9,2.5,0],[5.0,-6.35,2.6,2.7,0.35,0],[-5.0,6.35,2.6,2.7,0.35,0]],
  [[-6.4,-5.1,0.45,1.5,2.3,0],[6.4,5.1,0.45,0.9,2.3,0],[-5.1,-6.35,2.0,1.15,0.4,0]],
  [[-6.3,5.3,0.7,3.2,0.85,0],[6.3,-5.3,0.7,2.4,0.85,0],[-4.9,-6.35,2.2,0.65,0.4,0],[4.9,6.35,2.2,0.65,0.4,0]],
  [[-6.35,-5.1,0.55,2.2,1.5,0],[6.35,-5.1,0.55,1.2,1.5,0],[6.35,5.1,0.55,2.6,1.5,0],[-5.0,6.35,2.4,0.8,0.4,0]]
 ]
 var boss=[
  [[-6.5,-4.8,0.45,3.2,2.6,0],[6.5,4.8,0.45,3.2,2.6,0],[-5.0,-6.5,2.7,0.5,0.45,3.2],[5.0,6.5,2.7,0.5,0.45,3.2]],
  [[-6.5,5.5,0.6,3.6,0.8,0],[6.5,-5.5,0.6,3.6,0.8,0],[-4.9,5.5,3.2,0.45,0.85,3.6],[4.9,-5.5,3.2,0.45,0.85,3.6]],
  [[-6.4,-5.0,0.45,2.9,1.8,0],[6.4,-5.0,0.45,2.9,1.8,0],[-5.1,6.45,2.4,2.3,0.45,0],[5.1,6.45,2.4,2.3,0.45,0]],
  [[-6.5,4.7,0.55,2.5,2.8,0],[6.5,-4.7,0.55,2.5,2.8,0],[-5.0,-6.5,2.6,0.7,0.5,3.05],[5.0,6.5,2.6,0.7,0.5,3.05]],
  [[-6.5,-5.4,0.7,3.8,0.9,0],[6.5,5.4,0.7,3.8,0.9,0],[-4.9,-5.4,3.2,0.6,0.9,3.25],[4.9,5.4,3.2,0.6,0.9,3.25]],
  [[-6.35,5.0,0.55,3.5,1.65,0],[6.35,5.0,0.55,3.5,1.65,0],[-4.8,-6.5,2.3,1.7,0.4,0],[4.8,-6.5,2.3,1.7,0.4,0]],
  [[-6.5,-5.1,0.55,2.5,2.4,0],[6.5,5.1,0.55,1.5,2.4,0],[-4.8,-6.5,2.5,0.95,0.4,0]],
  [[-6.45,5.3,0.75,3.8,1.0,0],[6.45,-5.3,0.75,2.7,1.0,0],[-5.0,-6.45,2.5,1.35,0.45,0],[5.0,6.45,2.5,0.8,0.45,0]],
  [[-6.35,-5.1,0.55,3.1,1.4,0],[6.35,-5.1,0.55,2.2,1.4,0],[-6.35,5.1,0.55,1.35,1.4,0],[5.0,6.5,2.5,1.6,0.5,0]]
 ]
 var rows: Array=combat[index] if kind=="combat" else boss[index]
 var result: Array[Dictionary]=[]
 for row in rows:
  var size:=Vector3(row[2],row[3],row[4])
  result.append({"position":Vector3(row[0],float(row[5])+size.y*0.5,row[1]),"size":size,"color":WALLS[clampi(biome-1,0,2)].lightened(0.13)})
 return result
