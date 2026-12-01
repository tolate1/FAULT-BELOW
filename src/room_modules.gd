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
