extends RefCounted
## Room-local X/Z coordinates. The four cardinal doorway axes stay fixed.
const VERSION:=13
const DOOR_CLEAR_HALF:=1.7

static func variant(id: int, biome: int, geometry: int) -> String:
 if geometry<11 or biome!=1: return ""
 match id:
  1: return "elbow"
  2: return "fork" if geometry>=13 else ("loop" if geometry>=12 else "stepped")
  3: return "cross"
 return ""

static func points(half: Vector2, style: String) -> PackedVector2Array:
 var x:=half.x
 var z:=half.y
 match style:
  "elbow":
   return PackedVector2Array([Vector2(-x,-3.15),Vector2(-2.85,-3.15),Vector2(-2.85,-z),Vector2(x,-z),Vector2(x,z),Vector2(-x,z)])
  "stepped":
   return PackedVector2Array([Vector2(-x,-z),Vector2(3.35,-z),Vector2(3.35,-3.22),Vector2(x,-3.22),Vector2(x,3.55),Vector2(4.35,3.55),Vector2(4.35,z),Vector2(-x,z)])
  "loop":
   # Central long flow forks into two corridors; the offset east spur
   # becomes a visible, physically walkable observation pocket.
   return PackedVector2Array([Vector2(-5.65,-z),Vector2(5.65,-z),Vector2(5.65,-4.1),Vector2(x,-4.1),Vector2(x,2.7),Vector2(5.15,2.7),Vector2(5.15,4.0),Vector2(6.4,4.0),Vector2(6.4,6.1),Vector2(4.1,6.1),Vector2(4.1,z),Vector2(-5.55,z),Vector2(-5.55,3.8),Vector2(-x,3.8),Vector2(-x,-2.8),Vector2(-5.65,-2.8)])
  "fork":
   # A true open U: one crossbar and two legs, not a closed ring.
   # The south door joins the longer west leg; the east terminus
   # stays separate. East/west vestibules retain every grid door.
   return PackedVector2Array([
    Vector2(-2.2,-z),Vector2(2.2,-z),Vector2(2.2,-6.15),Vector2(6.25,-6.15),
    Vector2(6.25,-2.3),Vector2(x,-2.3),Vector2(x,2.15),Vector2(6.05,2.15),
    Vector2(6.05,3.8),Vector2(6.65,3.8),Vector2(6.65,6.35),Vector2(3.55,6.35),
    Vector2(3.55,2.65),Vector2(2.3,2.65),Vector2(2.3,-3.05),Vector2(-2.25,-3.05),
    Vector2(-2.25,-1.25),Vector2(0.35,-1.25),Vector2(0.35,1.35),Vector2(-2.25,1.35),
    Vector2(-2.25,4.35),Vector2(2.05,4.35),Vector2(2.05,z),Vector2(-2.15,z),
    Vector2(-2.15,6.1),Vector2(-6.2,6.1),Vector2(-6.2,2.4),Vector2(-x,2.4),
    Vector2(-x,-2.3),Vector2(-6.25,-2.3),Vector2(-6.25,-6.15),Vector2(-2.2,-6.15)])
  "cross":
   var arm:=5.55
   return PackedVector2Array([Vector2(-arm,-z),Vector2(arm,-z),Vector2(arm,-arm),Vector2(x,-arm),Vector2(x,arm),Vector2(arm,arm),Vector2(arm,z),Vector2(-arm,z),Vector2(-arm,arm),Vector2(-x,arm),Vector2(-x,-arm),Vector2(-arm,-arm)])
 return PackedVector2Array([Vector2(-x,-z),Vector2(x,-z),Vector2(x,z),Vector2(-x,z)])

static func inner(style: String) -> PackedVector2Array:
 if style!="loop": return PackedVector2Array()
 return PackedVector2Array([Vector2(-2.4,-4.15),Vector2(1.6,-4.15),Vector2(1.6,-1.95),Vector2(2.55,-1.95),Vector2(2.55,2.85),Vector2(-1.25,2.85),Vector2(-1.25,0.8),Vector2(-2.4,0.8)])

static func contains(p: Vector2, outline: PackedVector2Array, clearance: float=0.0, hole: PackedVector2Array=PackedVector2Array()) -> bool:
 if not Geometry2D.is_point_in_polygon(p,outline): return false
 if not hole.is_empty() and Geometry2D.is_point_in_polygon(p,hole): return false
 if clearance<=0.0: return true
 return edge_clear(p,outline,clearance) and edge_clear(p,hole,clearance)

static func edge_clear(p: Vector2, outline: PackedVector2Array, clearance: float) -> bool:
 for i in range(outline.size()):
  var near:=Geometry2D.get_closest_point_to_segment(p,outline[i],outline[(i+1)%outline.size()])
  if near.distance_squared_to(p)<clearance*clearance: return false
 return true

static func fits_box(at: Vector3, size: Vector3, outline: PackedVector2Array) -> bool:
 var center:=Vector2(at.x,at.z)
 if not contains(center,outline,0.22): return false
 var half:=Vector2(size.x,size.z)*0.5
 for x in [-1,1]:
  for z in [-1,1]:
   if not contains(center+half*Vector2(x,z),outline,0.22): return false
 return true

## Axis-aligned filled strips; no rectangular ground remains in the cutouts.
static func decks(outline: PackedVector2Array,hole: PackedVector2Array=PackedVector2Array()) -> Array[Rect2]:
 var cuts: Array[float]=[]
 for ring in [outline,hole]:
  for p in ring:
   if p.y not in cuts: cuts.append(p.y)
 cuts.sort()
 var result: Array[Rect2]=[]
 for i in range(cuts.size()-1):
  var y: float=(cuts[i]+cuts[i+1])*0.5
  var hits: Array[float]=[]
  for ring in [outline,hole]:
   for j in range(ring.size()):
    var a: Vector2=ring[j]
    var b: Vector2=ring[(j+1)%ring.size()]
    if y>minf(a.y,b.y) and y<maxf(a.y,b.y): hits.append(a.x)
  hits.sort()
  for k in range(0,hits.size(),2):
   result.append(Rect2(hits[k],cuts[i],hits[k+1]-hits[k],cuts[i+1]-cuts[i]))
 return result

## Edge records used by both wall colliders and minimap. An actual opening
## splits its edge and contributes one tagged lintel, never a false map wall.
static func edges(outline: PackedVector2Array, half: Vector2, doors: Array[Vector2i]) -> Array[Dictionary]:
 var result: Array[Dictionary]=[]
 for i in range(outline.size()):
  var a:=outline[i]
  var b:=outline[(i+1)%outline.size()]
  var vertical:=is_equal_approx(a.x,b.x)
  var axis: float=a.x if vertical else a.y
  var limit: float=half.x if vertical else half.y
  var direction:=Vector2i(int(signf(axis)),0) if vertical else Vector2i(0,int(signf(axis)))
  var av: float=a.y if vertical else a.x
  var bv: float=b.y if vertical else b.x
  if not is_equal_approx(absf(axis),limit) or direction not in doors or minf(av,bv)>-DOOR_CLEAR_HALF or maxf(av,bv)<DOOR_CLEAR_HALF:
   result.append({"a":a,"b":b,"header":false})
   continue
  var first: float=-DOOR_CLEAR_HALF*signf(bv-av)
  var door_a:=Vector2(axis,first) if vertical else Vector2(first,axis)
  var door_b:=Vector2(axis,-first) if vertical else Vector2(-first,axis)
  result.append({"a":a,"b":door_a,"header":false})
  result.append({"a":door_a,"b":door_b,"header":true})
  result.append({"a":door_b,"b":b,"header":false})
 return result
