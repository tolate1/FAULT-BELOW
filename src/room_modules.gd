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
  if version>=2:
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
