extends RefCounted
## Section 01 seats four real display rows in the existing cabinet. The profile owns order.
const Style=preload("res://h03_garage/src/bunker_style.gd")
const STEP:=.516
const LOWER_SCALE:=.84
const AXLE:=Vector3(0,2.218,.156)
const FACE:=["OfferWindow","H02FlushAdapter","H02Cross","H02XPColumn","H02Cassette"]
const PARTS:=6
const TOP:=2.49
const SLAT_HEIGHT:=.086
const SLAT_STEP:=.091
const TURN_AXLE:=AXLE+Vector3(0,0,.033)
const ROLL_PLANE:=.374
const JAMB_PLANE:=.280
const APERTURE_LOW:=1.949
const APERTURE_HIGH:=2.483
const APERTURE_SIDE:=.925
static var fitted_shells: Dictionary={}

static func trim_display_slats(housing: Node3D) -> void:
 var skin:=housing.find_child("WorkshopBay",true,false) as MeshInstance3D
 if skin==null or skin.mesh==null: return
 var mesh:=skin.mesh
 var key:=mesh.get_instance_id()
 if fitted_shells.has(key):
  skin.mesh=fitted_shells[key]
  return
 var fitted:=ArrayMesh.new()
 for s in range(mesh.get_surface_count()):
  var material:=mesh.surface_get_material(s)
  var name:=material.resource_name.to_lower() if material!=null else ""
  if name.begins_with("rolled oxide") or name.begins_with("faint orange") or name.begins_with("green molded"):
   continue
  var arrays:=mesh.surface_get_arrays(s)
  # This surface also owns the old slats' bright lip. Preserve the outside shell.
  if name.begins_with("bare edges"):
   var src: PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
   var vertices: PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
   var kept:=PackedInt32Array()
   for i in range(0,src.size(),3):
    var a:=vertices[src[i]]; var b:=vertices[src[i+1]]; var c:=vertices[src[i+2]]
    var lower:=maxf(a.y,maxf(b.y,c.y))<1.90
    var central:=maxf(absf(a.x),maxf(absf(b.x),absf(c.x)))<.949
    var front:=minf(a.z,minf(b.z,c.z))>.19
    if not (lower and central and front):
     kept.append(src[i]);kept.append(src[i+1]);kept.append(src[i+2])
   arrays[Mesh.ARRAY_INDEX]=kept
  fitted.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
  fitted.surface_set_material(fitted.get_surface_count()-1,material)
 fitted_shells[key]=fitted
 skin.mesh=fitted

static func mount(housing: Node3D, total: int) -> void:
 trim_display_slats(housing)
 housing.set_meta("stack_offers",total)
 housing.set_meta("stack_count",4)
 total=4
 housing.set_meta("reel_row",0)
 var light:=housing.get_node("OfferLightStrip") as Node3D
 housing.set_meta("row_light_rest",light.position)
 var beds:=Node3D.new();beds.name="H02StackedCells";housing.add_child(beds)
 for i in range(total):
  var row:=Node3D.new();row.name="Row%02d"%i;beds.add_child(row)
  row.transform=cell_transform(i)
  if i>0:
   var back:=Style.bevel_panel(row,Vector3(0,2.218,-.170),Vector3(1.86,.557,.022),.015,.003,Color("#242520"),1)
   back.name="BlindBack"
   var header:=Style.bevel_panel(row,Vector3(0,2.509,.244),Vector3(1.87,.050,.292),.008,.003,Color("#36352b"),1)
   header.name="FixedDivider"
   for side in [-1,1]:
    Style.bevel_panel(row,Vector3(.929*side,2.220,.170),Vector3(.026,.552,.319),.008,.003,Color("#313128"),1)
  var backing:=Style.bevel_panel(row,Vector3.ZERO,Vector3(1.945,.566,.012),.002,.0008,Color("#24241e"),1)
  backing.name="OpaqueRollerBacking"
  backing.hide()
  var shutter:=Node3D.new();shutter.name="Roller";row.add_child(shutter)
  for n in range(PARTS):
   var leaf:=Style.bevel_panel(shutter,Vector3.ZERO,Vector3(1.81,SLAT_HEIGHT,.028),.008,.003,Color("#3a392e"),1)
   leaf.name="TurnSlat%02d"%n
   Style.mesh(leaf,Vector3(0,.026,.015),Vector3(1.742,.011,.004),Color("#585444"))
 var plinth:=Style.bevel_panel(beds,Vector3(0,.224,.350),Vector3(1.88,.386,.088),.008,.003,Color("#383830"),1)
 plinth.name="InertMetalPlinth"
 Style.mesh(plinth,Vector3(0,.186,.045),Vector3(1.813,.012,.008),Color("#514f44"))
 set_row(housing,0)

static func cell_transform(row: int) -> Transform3D:
 var k:=maxi(0,row)
 var stretch:=1.0 if k==0 else LOWER_SCALE
 return Transform3D(Basis.from_scale(Vector3(1,stretch,1)),Vector3(0,-float(k)*STEP+AXLE.y*(1.0-stretch),0))

static func offset(row: int) -> Vector3:
 return cell_transform(row).origin

# Bound the actual visible parts of both faces in cabinet-local coordinates.
# AABB edges are checked at each aperture boundary (not just clamped at corners).
static func append_boxes(node: Node3D, xform: Transform3D, result: Array[PackedVector3Array]) -> void:
 if not node.visible:return
 if node is MeshInstance3D and node.mesh!=null:
  var bounds: AABB=node.get_aabb()
  var box:=PackedVector3Array()
  for i in range(8):
   var part:=Vector3(float(i&1),float((i>>1)&1),float((i>>2)&1))
   box.append(xform*(bounds.position+bounds.size*part))
  result.append(box)
 for child in node.get_children():
  if child is Node3D:append_boxes(child,xform*child.transform,result)

static func bound_face(parent: Node3D, rest: Dictionary) -> Array[PackedVector3Array]:
 var boxes: Array[PackedVector3Array]=[]
 for id in FACE:
  var piece:=parent.get_node_or_null(id) as Node3D
  if piece!=null and rest.has(id):append_boxes(piece,rest[id],boxes)
 return boxes

static func clearance(boxes: Array, motion: Transform3D) -> Vector2:
 var front:=-INF
 var boundary:=-INF
 for source: PackedVector3Array in boxes:
  var b:=PackedVector3Array()
  for point in source:
   var p:=motion*point
   b.append(p)
   front=maxf(front,p.z)
   if p.y>APERTURE_HIGH or p.y<APERTURE_LOW or absf(p.x)>APERTURE_SIDE:
    boundary=maxf(boundary,p.z)
  for i in range(8):
   for mask in [1,2,4]:
    if (i&mask)!=0:continue
    var a:=b[i];var c:=b[i|mask]
    if absf(c.y-a.y)>.00001:
     for line in [APERTURE_LOW,APERTURE_HIGH]:
      var u: float=(line-a.y)/(c.y-a.y)
      if u>0.0 and u<1.0:boundary=maxf(boundary,lerpf(a.z,c.z,u))
    if absf(c.x-a.x)>.00001:
     for line in [-APERTURE_SIDE,APERTURE_SIDE]:
      var u: float=(line-a.x)/(c.x-a.x)
      if u>0.0 and u<1.0:boundary=maxf(boundary,lerpf(a.z,c.z,u))
 return Vector2(front,boundary)

static func guided_motion(angle: float, row: int, depth: float, boxes: Array) -> Transform3D:
 var basis:=Basis(Vector3.RIGHT,angle)
 var motion:=Transform3D(basis,TURN_AXLE-basis*TURN_AXLE+Vector3(0,0,depth))
 if not boxes.is_empty() and not is_zero_approx(angle):
  var raw:=clearance(boxes,motion)
  var inward:=maxf(maxf(raw.x-ROLL_PLANE,raw.y-JAMB_PLANE),0.0)
  # Blend over the first few degrees at the upright stop; all partly sideways
  # faces sit behind a real lip. Pure translation keeps the card rigid.
  motion.origin.z-=inward*smoothstep(.03,.24,absf(angle))
 return cell_transform(row)*motion

static func position_live(housing: Node3D, row: int, angle: float, depth: float=0.0, boxes: Array=[]) -> void:
 var rest: Dictionary=housing.get_meta("cassette_rest",{})
 var motion:=guided_motion(angle,row,depth,boxes)
 for id in FACE:
  if rest.has(id):
   var part:=housing.get_node(id) as Node3D
   part.visible=row>=0
   part.transform=motion*rest[id]
 
static func drive_cell_light(housing: Node3D, row: int, gain: float, fixture: bool) -> void:
 var lamp:=housing.get_node("OfferLightStrip") as Node3D
 var base: Vector3=housing.get_meta("row_light_rest",lamp.position)
 lamp.position=cell_transform(row)*base
 lamp.visible=row>=0
 for part in lamp.get_children():
  if part is MeshInstance3D: part.visible=row==0 and fixture
 for child in lamp.get_children():
  if child is Light3D:
   if not child.has_meta("unoccluded_energy"):
    child.set_meta("unoccluded_energy",child.light_energy)
   var extent:=gain
   if child.name=="CabinetBounce" or child.name=="CabinetReturn":
    extent*=.48 if row>=1 else .68
   child.light_energy=float(child.get_meta("unoccluded_energy"))*extent

static func shutter(housing: Node3D, row: int, closed: float) -> void:
 if row<0:return
 var roller:=housing.get_node_or_null("H02StackedCells/Row%02d/Roller"%row) as Node3D
 if roller==null:return
 roller.set_meta("closed",closed)
 var reach:=.552*clampf(closed,0,1)
 var backing:=roller.get_parent().get_node("OpaqueRollerBacking") as Node3D
 backing.visible=reach>.001
 backing.scale.y=maxf(.001,(reach+.019)/.566)
 backing.position=Vector3(0,TOP+.019-(reach+.019)*.5,.381)
 for i in range(roller.get_child_count()):
  var leaf:=roller.get_child(i) as Node3D
  var shown:=clampf(reach-float(i)*SLAT_STEP,0,SLAT_HEIGHT)
  leaf.visible=shown>.001
  leaf.scale.y=maxf(.001,shown/SLAT_HEIGHT)
  leaf.position=Vector3(0,TOP-float(i)*SLAT_STEP-shown*.5,.405)

static func set_row(housing: Node3D,index: int) -> void:
 var count:=int(housing.get_meta("stack_count",0))
 if count==0:return
 var offers:=int(housing.get_meta("stack_offers",count))
 var row:=index%count if index>=0 and index<offers else -1
 housing.set_meta("reel_row",row)
 housing.set_meta("stack_active_offer",index)
 if housing.has_meta("stack_transfer"):return
 position_live(housing,row,0.0)
 drive_cell_light(housing,row,1.0,true)
 for i in range(count):
  shutter(housing,i,0.0 if i==row else 1.0)

static func begin(housing: Node3D,new_index: int) -> void:
 var count:=int(housing.get_meta("stack_count",0))
 if count==0:return
 var from:=int(housing.get_meta("reel_row",0))
 var offers:=int(housing.get_meta("stack_offers",count))
 var target:=new_index%count if new_index<offers else -1
 housing.set_meta("stack_transfer",Vector2i(from,target))

# As a paid cassette is disconnected its indicators dim together.
# Materials are copied only for the departing snapshot, never the active row.
static func prepare_departing_lamps(frame: Node3D) -> void:
 var pixels: Array[MeshInstance3D]=[]
 var charge: Array[MeshInstance3D]=[]
 for node in frame.find_children("*","MeshInstance3D",true,false):
  var m:=node as MeshInstance3D
  if m.name.begins_with("ContinuousCharge") and m.material_override is ShaderMaterial:
   m.material_override=m.material_override.duplicate()
   charge.append(m)
  elif m.name.begins_with("Glow") and m.mesh!=null:
   for part in range(m.mesh.get_surface_count()):
    var original:=m.get_active_material(part) as StandardMaterial3D
    if original==null:continue
    var fresh:=original.duplicate() as StandardMaterial3D
    m.set_meta("base_lamp_%d"%part,fresh.emission_energy_multiplier)
    m.set_surface_override_material(part,fresh)
   pixels.append(m)
 frame.set_meta("departing_cells",pixels)
 frame.set_meta("departing_charge",charge)

static func guide_departing_lamps(frame: Node3D, t: float) -> void:
 if not frame.has_meta("departing_cells"):prepare_departing_lamps(frame)
 # Complete fill stays visible during the paid pause; only the retreat fades.
 var power:=1.0-smoothstep(.34,.67,t)
 for m: MeshInstance3D in frame.get_meta("departing_charge"):
  (m.material_override as ShaderMaterial).set_shader_parameter("lamp_gain",power)
  m.visible=power>.015
 # The battery bar is on the outside edge of the cassette: disconnect
 # it as it enters the right guide, before the inner cross dims.
 var bar_power:=1.0-smoothstep(.22,.38,t)
 for m: MeshInstance3D in frame.get_meta("departing_cells"):
  m.visible=bar_power>.015
  for s in range(m.mesh.get_surface_count()):
   var mat:=m.get_surface_override_material(s) as StandardMaterial3D
   if mat!=null:mat.emission_energy_multiplier=float(m.get_meta("base_lamp_%d"%s,0.0))*bar_power
 var digits:=frame.find_child("RemainingXP",true,false) as Label3D
 if digits!=null:
  var ink:=digits.modulate
  ink.a=power
  digits.modulate=ink
  digits.visible=power>.015

static func pose(housing: Node3D, t: float) -> bool:
 if not housing.has_meta("stack_transfer"):return false
 var pair: Vector2i=housing.get_meta("stack_transfer")
 # The next roller is already rolling away while the previous roller descends.
 var close:=smoothstep(.23,.74,t)
 var open:=smoothstep(.10,.70,t)
 shutter(housing,pair.x,close)
 shutter(housing,pair.y,1.0-open)
 var frame:=housing.get_node_or_null("H02OutgoingFace") as Node3D
 if frame!=null:
  var rest: Dictionary=housing.get_meta("cassette_rest",{})
  if not frame.has_meta("turn_bounds"):frame.set_meta("turn_bounds",bound_face(frame,rest))
  var a:=-PI*smoothstep(.18,.77,t)
  frame.transform=guided_motion(a,pair.x,-.039*sin(PI*t),frame.get_meta("turn_bounds"))
  guide_departing_lamps(frame,t)
  # It is physically behind the closed slats once the inlay has rolled into the well.
  frame.visible=close<.999
 var angle:=PI*.50*(1.0-smoothstep(.17,.70,t))
 if pair.y>=0 and not housing.has_meta("incoming_turn_bounds"):
  housing.set_meta("incoming_turn_bounds",bound_face(housing,housing.get_meta("cassette_rest",{})))
 position_live(housing,pair.y,angle,-.055*(1.0-open),housing.get_meta("incoming_turn_bounds",[]))
 # Separate light from cassette visibility: an opening is only lit while its
 # shutter is clear; GL Compatibility unshadowed fill must not cross the slats.
 if t<.44:
  drive_cell_light(housing,pair.x,1.0-smoothstep(.16,.33,t),t<.22)
 else:
  drive_cell_light(housing,pair.y,smoothstep(.65,.94,t),t>.88)
 if t>=1.0:
  if frame!=null:
   housing.remove_child(frame);frame.queue_free()
  housing.remove_meta("stack_transfer")
  if housing.has_meta("incoming_turn_bounds"):housing.remove_meta("incoming_turn_bounds")
  set_row(housing,int(housing.get_meta("stack_active_offer",-1)))
 return true
