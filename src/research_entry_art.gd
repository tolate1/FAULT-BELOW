extends RefCounted
## Presentation of the intake, initial corridor and first research hall.
## All real wall, floor, cover and navigation geometry is still built in main.
const Style=preload("res://src/bunker_style.gd")
const WALL:=Color("#6b6d65")
const FLOOR:=Color("#575d58")
const CEILING:=Color("#4e5551")
const STEEL:=Color("#414d47")
const COOL:=Color("#dce8e7")
const AMBER:=Color("#b79c62")

static func material(body: StaticBody3D, tint: Color, finish: int=3, amount: float=0.76) -> StaticBody3D:
 var face:=body.get_child(0) as MeshInstance3D
 Style.wear(face,tint,finish,amount,true)
 (face.material_override as ShaderMaterial).set_shader_parameter("wall_damp_scale",0.58)
 return body

static func room(parent: Node3D, layout: RefCounted, id: int, labels: Dictionary, shadows: bool) -> void:
 var module: Dictionary=layout.module(id)
 var half: Vector2=module.half
 var shaped: bool=not layout.footprint_style(id).is_empty()
 var service_loop: bool=layout.footprint_style(id)=="loop"
 var contour: PackedVector2Array=layout.outline(id)
 var height: float=module.height
 var art:=Node3D.new()
 art.name=["ResearchIntake","ResearchFirstHall","ResearchSecondHall"][id]
 parent.add_child(art)
 art.position=layout.center(id)
 for dir in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
  var normal:=Vector3(dir.x,0,dir.y)
  var distance:=half.x if dir.x!=0 else half.y
  var face:=Node3D.new()
  art.add_child(face)
  face.position=normal*(distance-0.216)
  face.rotation.y=atan2(-normal.x,-normal.z)
  if layout.has_opening(id,dir):
   var other: int=layout.id_at(layout.rooms[id].cell+dir)
   var caption: String=labels.get(other,labels.passage)
   var first_heading: bool=id==0 and dir==Vector2i.UP
   var inbound: bool=id==1 and dir==Vector2i.DOWN
   if first_heading: caption=labels.hall
   elif inbound: caption=labels.intake
   portal(face,caption,first_heading or inbound or labels.has(other))
  elif not shaped:
   var available:=half.y if dir.x!=0 else half.x
   sealed_wall(face,available,id==0 and dir==Vector2i.DOWN,labels.intake)
 # Existing slabs remain; these slim beams and suspended runs supply scale.
 if layout.footprint_style(id)=="fork":
  Style.route_arrow(art,Vector3(-0.1,0.025,-4.63),PI*0.5,0.68,Color("#d8b27c"))
  Style.route_arrow(art,Vector3(1.19,0.025,-4.63),-PI*0.5,0.68,Color("#94ced8"))
  Style.route_arrow(art,Vector3(-0.15,0.025,5.18),PI*0.5,0.86,Color("#d8b27c"))
  Style.signage(art,Vector3(0,2.05,-3.273),str(labels.fork_split),Color("#cdd6c7"),PI,0.0040)
  Style.signage(art,Vector3(0.105,1.87,0),str(labels.fork_alcove),Color("#cdd6c7"),PI*0.5,0.0030)
  Style.vent(art,Vector3(5.12,1.55,6.115),PI,1.15,0.50,true)
  for p in [Vector3(-4.1,height-0.22,3.4),Vector3(-4.1,height-0.22,-4.45),Vector3(4.15,height-0.22,-0.5),Vector3(5.1,height-0.22,4.95)]:
   practical(art,p,Color("#e8d0a6") if p.x<0.0 else COOL,0.88)
  return
 if service_loop:
  # No passage is painted through the solid laboratory block.
  Style.route_arrow(art,Vector3(-1.85,0.025,4.63),PI*0.5,0.68,Color("#d8b27c"))
  Style.route_arrow(art,Vector3(2.93,0.025,4.4),-PI*0.5,0.68,Color("#94ced8"))
  Style.signage(art,Vector3(0.59,2.15,3.073),str(labels.get("loop_split","BYPASS 01 / 02")),Color("#cdd6c7"),0,0.0039)
  Style.vent(art,Vector3(5.18,1.56,5.87),PI,0.82,0.48,true)
  return # Old central ceiling kit would cross the solid core.
 for z in [-half.y*0.72,0.0,half.y*0.72]:
  var beam:=Style.mesh(art,Vector3(0,height-0.115,z),Vector3(6.0 if shaped and not is_zero_approx(z) else half.x*2-0.42,0.21,0.30),STEEL)
  Style.wear(beam,STEEL,1,0.58,true)
 for x in [-2.27,-1.86]:
  Style.mesh(art,Vector3(x,height-0.36,0),Vector3(0.048,0.10,half.y*2-0.53),Color("#4e5750"))
 for i in range(23):
  var z: float=lerpf(-half.y+0.38,half.y-0.38,float(i)/22.0)
  Style.mesh(art,Vector3(-2.06,height-0.404,z),Vector3(0.425,0.032,0.051),Color("#5f685d"))
 for x in [-2.15,-2.07,-1.99]:
  Style.pipe(art,Vector3(x,height-0.346,0),half.y*2-0.56,0.019,Color("#39433e"))
 for z in [-half.y*0.63,half.y*0.63]:
  for side in [-1,1]:
   var x: float=side*(half.x*0.46)
   if shaped and not Geometry2D.is_point_in_polygon(Vector2(x,z),contour): continue
   practical(art,Vector3(x,height-0.22,z),COOL if side>0.0 or id==1 else Color("#e8d0a6"),0.77 if side>0.0 else 0.91)
   var fill:=Style.spot(art,Vector3(x,height-0.45,z),Vector3(x,0.1,z*0.82),COOL if id==1 or side>0.0 else Color("#f0d7b4"),0.44 if id==1 else 0.52,44,shadows)
   fill.spot_range=6.9
 for x in [-1.46,1.46]:
  var lane_end: float=-half.y+0.36 if id==0 else half.y-0.36
  var y:=0.012
  var paint:=Style.mesh(art,Vector3(x,y,lane_end*0.5),Vector3(0.082,0.013,absf(lane_end)),Color("#c1cbbd"))
  Style.wear(paint,Color("#c1cbbd"),2,0.63,true)
 if id==0:
  Style.route_arrow(art,Vector3(0,0.023,-2.92),0.0,1.17,Color("#bdc9b9"))

static func portal(face: Node3D, caption: String, main: bool) -> void:
 var trim:=Color("#4a5650")
 for side in [-1,1]:
  var x: float=side*1.826
  Style.bevel_panel(face,Vector3(x,1.49,0.065),Vector3(0.252,2.978,0.183),0.036,0.018,trim)
  Style.bevel_panel(face,Vector3(x,0.296,0.162),Vector3(0.189,0.531,0.048),0.024,0.012,Color("#505a50"))
  for y in [0.20,2.53]:
   Style.bolt(face,Vector3(x+side*0.039,y,0.191),0.016,0.012,Color("#737c70"))
  if main:
   Style.mesh(face,Vector3(x,2.394,0.166),Vector3(0.046,0.206,0.023),Color("#a8c8bc"),true)
 Style.bevel_panel(face,Vector3(0,3.221,0.073),Vector3(3.92,0.414,0.179),0.080,0.020,Color("#38453f"))
 Style.signage(face,Vector3(0,3.218,0.172),caption,Color("#d3ddd2"),0,0.0040 if main else 0.0030)
 if main:
  for x in [-1.79,1.79]:
   Style.bolt(face,Vector3(x,3.226,0.181),0.019,0.010,Color("#6b766b"))

static func sealed_wall(face: Node3D, half: float, is_rear: bool, caption: String) -> void:
 for side in [-1,1]:
  var x: float=side*half*0.53
  var panel:=Style.bevel_panel(face,Vector3(x,1.279,0.077),Vector3(1.40,1.57,0.124),0.037,0.021,Color("#4c5650"))
  panel.name="ResearchServicePanel"+str(side)
  Style.vent(face,Vector3(x,1.015,0.123),0.0,0.80,0.31,true)
  for y in [0.66,1.88]:
   Style.bolt(face,Vector3(x+side*0.58,y,0.149),0.016,0.010,Color("#71796d"))
  Style.pipe(face,Vector3(x,2.90,0.105),1.73,0.031,Color("#46524b"),false)
  for y in [2.28,3.42]:
   Style.mesh(face,Vector3(x,y,0.103),Vector3(0.119,0.051,0.086),Color("#58615a"))
 if is_rear:
  var plate:=Style.bevel_panel(face,Vector3(0,2.63,0.098),Vector3(2.76,0.408,0.085),0.038,0.012,Color("#414c44"))
  plate.name="IntakeIdentification"
  Style.signage(face,Vector3(0,2.626,0.152),caption,Color("#bfcdc2"),0,0.00368,true)

static func passage(parent: Node3D, corridor: Dictionary, shadows: bool, intake_link: bool=true) -> void:
 var art:=Node3D.new()
 art.name="ResearchAccessPassage" if intake_link else "ResearchServicePassage"
 parent.add_child(art)
 art.position=corridor.middle
 art.rotation.y=PI*0.5 if corridor.along_x else 0.0
 var depth: float=corridor.length
 for z in [-depth*0.265,depth*0.265]:
  practical(art,Vector3(0.06,3.80,z),COOL,0.82)
  var spot:=Style.spot(art,Vector3(0.06,3.68,z),Vector3(0.07,0.02,z),COOL,0.47,47,shadows)
  spot.spot_range=5.1
 for x in [-1.42,1.42]:
  var stripe:=Style.mesh(art,Vector3(x,0.012,0),Vector3(0.08,0.014,depth-0.26),Color("#bdc8b9"))
  Style.wear(stripe,Color("#bdc8b9"),2,0.70,true)
 for side in [-1,1]:
  Style.pipe(art,Vector3(side*1.59,3.53,0),depth-0.41,0.041,Color("#53645a"))
  for z in [-depth*0.31,0.0,depth*0.31]:
   Style.bevel_panel(art,Vector3(side*1.615,3.52,z),Vector3(0.122,0.116,0.057),0.01,0.008,Color("#61695f"))

static func practical(parent: Node3D, at: Vector3, tint: Color, power: float) -> void:
 var case:=Style.bevel_panel(parent,at,Vector3(1.45,0.24,0.113),0.023,0.016,STEEL)
 case.rotation.x=PI*0.5
 for z in [-0.047,0.047]:
  Style.mesh(parent,at+Vector3(0,-0.075,z),Vector3(1.19,0.024,0.062),tint,true)
 for x in [-0.574,0.574]:
  var rod:=Style.bolt(parent,at+Vector3(x,0.101,0),0.031,0.156,Color("#585f55"))
  rod.rotation=Vector3.ZERO
 var light:=OmniLight3D.new()
 light.omni_range=7.6
 light.omni_attenuation=1.42
 light.light_color=tint
 light.light_energy=power
 parent.add_child(light)
 light.position=at-Vector3(0,0.32,0)

static func fixture(body: StaticBody3D, size: Vector3, is_cover: bool) -> void:
 material(body,Color("#4b5752") if is_cover else Color("#59635d"),1,0.70)
 if not is_cover: return
 var length:=maxf(0.22,size.x-0.13)
 for sign_value in [-1,1]:
  var piece:=Style.bevel_panel(body,Vector3(0,size.y*0.27,sign_value*size.z*0.5),Vector3(length,0.134,0.022),0.015,0.007,Color("#68736a"))
  for x in [-length*0.40,length*0.40]:
   var screw:=Style.bolt(body,Vector3(x,size.y*0.27,sign_value*(size.z*0.5+0.019)),0.014,0.008,Color("#747c74"))
   if sign_value<0: screw.rotation.x=-PI*0.5
  piece.name="ResearchCoverTrim"+str(sign_value)


# Only shorten the rendered corridor ends; the original collision extends
# through the seams. This removes coplanar caps at room/corridor junctions.
static func seam(body: StaticBody3D, enabled: bool, along_x: bool, tint: Color) -> StaticBody3D:
 if not enabled: return body
 var face:=body.get_child(0) as MeshInstance3D
 var base:=face.mesh as BoxMesh
 var size:=base.size
 if along_x: size.x=maxf(0.10,size.x-0.43)
 else: size.z=maxf(0.10,size.z-0.43)
 base.size=size
 return material(body,tint,3)

static func stair_face(step: StaticBody3D, direction: float, width: float, tread: float) -> void:
 material(step,STEEL,1)
 var shape:=step.get_child(1).shape as BoxShape3D
 var nose:=Style.mesh(step,Vector3(0,shape.size.y*0.5-0.018,-direction*(tread*0.5+0.006)),Vector3(width-0.024,0.038,0.013),AMBER)
 Style.wear(nose,AMBER,1,0.61,true)
