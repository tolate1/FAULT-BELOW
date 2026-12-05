extends RefCounted
## Presentation of the existing practice room. The playable courses, targets,
## saves and interaction bodies are created and owned by main.gd.
const Style=preload("res://src/bunker_style.gd")
const AMBIENT: float=0.46
const ROOF_UNDERSIDE: float=5.60
const CONCRETE := Color("#6a6b63")
const STEEL := Color("#545b54")
const COLD := Color("#c2d8d1")
const WARM := Color("#d3b581")

static func material(body: StaticBody3D, tint: Color, finish: int=3, amount: float=0.72) -> StaticBody3D:
 var face:=body.get_child(0) as MeshInstance3D
 Style.wear(face,tint,finish,amount,true)
 return body

static func overlay(parent: Node3D, labels: Dictionary, shadows: bool) -> void:
 var art:=Node3D.new()
 art.name="PracticePresentation"
 parent.add_child(art)
 var roof:=Style.mesh(art,Vector3(0,5.73,-6),Vector3(18,0.26,36),Color("#515750"))
 Style.wear(roof,Color("#515750"),3,0.68,true)
 for side in [-1,1]:
  var crown:=Style.mesh(art,Vector3(side*8.98,5.27,-6),Vector3(0.39,0.70,36),CONCRETE)
  Style.wear(crown,CONCRETE,3,0.68,true)
  crown=Style.mesh(art,Vector3(0,5.27,-6+side*17.96),Vector3(17.67,0.70,0.39),CONCRETE)
  Style.wear(crown,CONCRETE,3,0.68,true)
 # Crossbeams above all playable platforms and a capped central cable ladder.
 for z in [8.9,2.4,-5.7,-13.7,-21.5]:
  var beam:=Style.mesh(art,Vector3(0,5.45,z),Vector3(17.60,0.31,0.46),STEEL)
  Style.wear(beam,STEEL,1,0.68,true)
 for x in [-0.86,-0.43]:
  Style.mesh(art,Vector3(x,5.12,-6),Vector3(0.047,0.106,33.8),Color("#4c594f"))
 for i in range(49):
  Style.mesh(art,Vector3(-0.65,5.075,-22.5+i*0.68),Vector3(0.48,0.028,0.045),Color("#566358"))
 for x in [-0.72,-0.60]:
  Style.pipe(art,Vector3(x,5.12,-6),33.55,0.022,Color("#3a453e"))
 # Neutral main light and restrained warm light over the obstacle lane.
 for z in [8.5,1.9,-4.7,-11.3,-17.9,-22.0]:
  Style.corridor_fixture(art,Vector3(0.48,5.15,z),Color("#e4f0e9"),1.63)
 for z in [1.9,-6.0,-13.2,-20.4]:
  var east:=Style.spot(art,Vector3(6.7,5.32,z),Vector3(6.7,0.25,z),Color("#f0d7b6"),2.42,57,shadows)
  east.spot_range=8.2
  east.spot_angle_attenuation=1.30
  var west:=Style.spot(art,Vector3(-6.7,5.32,z),Vector3(-6.7,0.25,z),Color("#dce8df"),2.18,57,shadows)
  west.spot_range=8.2
  west.spot_angle_attenuation=1.28
  for x in [-6.7,6.7]:
   var housing:=Style.bevel_panel(art,Vector3(x,5.40,z),Vector3(1.37,0.27,0.09),0.018,0.016,STEEL)
   housing.rotation.x=PI*0.5
   Style.mesh(art,Vector3(x,5.346,z),Vector3(1.17,0.022,0.17),Color("#f1dfbf") if x>0.0 else Color("#dcf0e2"),true)
 # Floor marks echo the bunker but do not add or replace course triggers.
 for x in [-4.6,4.6]:
  floor_line(art,x,-10.0,23.40,WARM.darkened(0.13))
 for x in [-8.05,-5.63,5.63,8.05]:
  floor_line(art,x,-8.7,27.50,WARM.darkened(0.23) if x>0.0 else COLD.darkened(0.26))
 for x in [-1.47,1.47]:
  floor_line(art,x,-9.6,25.15,COLD.darkened(0.22))
 for x in [-6.77,0.0,6.77]:
  Style.route_arrow(art,Vector3(x,0.027,3.97 if absf(x)>0.0 else 0.9),0.0,0.91,COLD if x<=0.0 else WARM)
 # Visible boundaries in depth. Hardware sits on top of existing dividers.
 for side in [-1,1]:
  var top:=Style.mesh(art,Vector3(side*4.953,2.716,-10.5),Vector3(0.30,0.044,22.96),Color("#687368"))
  Style.wear(top,Color("#687368"),1,0.70,true)
  for z in [-2.7,-8.5,-14.3,-20.1]:
   Style.bevel_panel(art,Vector3(side*4.81,1.26,z),Vector3(0.052,2.42,0.21),0.016,0.013,Color("#59645a"))
  for i in range(7):
   var z: float=-20.05+i*3.13
   var face:=Style.mesh(art,Vector3(side*4.811,0.86,z),Vector3(0.023,1.46,2.95),Color("#49534b"))
   Style.wear(face,Color("#49534b"),1,0.61,true)
   for y in [0.26,1.48]:
    Style.mesh(art,Vector3(side*4.794,y,z),Vector3(0.019,0.024,2.85),Color("#515e53"))
 # Far wall only, behind all of the existing targets.
 var backing:=Style.bevel_panel(art,Vector3(0,1.51,-23.743),Vector3(9.23,2.87,0.060),0.036,0.019,Color("#313b36"))
 backing.name="RangeBackstop"
 for i in range(11):
  var at:=Vector3(float(i-5)*0.803,1.49,-23.698)
  Style.bevel_panel(art,at,Vector3(0.764,2.66,0.061),0.019,0.016,Color("#39423d") if i%2==0 else Color("#3d4540"))
  for dy in [-1.15,1.15]:
   Style.bolt(art,at+Vector3(0.31,dy,0.037),0.012,0.008,Color("#677267"))
 lane_sign(art,Vector3(0,3.66,-23.55),labels.targets,COLD,3.1,false)
 lane_sign(art,Vector3(0,3.53,-2.95),labels.targets,COLD,3.0)
 lane_sign(art,Vector3(-6.80,3.70,5.76),labels.vertical,COLD,2.72)
 lane_sign(art,Vector3(6.80,3.70,5.76),labels.movement,WARM,2.72)

static func floor_line(art: Node3D,x: float,z: float,length: float,tint: Color) -> void:
 var stripe:=Style.mesh(art,Vector3(x,0.015,z),Vector3(0.092,0.016,length),tint)
 Style.wear(stripe,tint,2,0.69,true)
 (stripe.material_override as ShaderMaterial).set_shader_parameter("texture_stage",0)

static func lane_sign(parent: Node3D, at: Vector3, caption: String, tint: Color, width: float, suspended: bool=true) -> void:
 var assembly:=Node3D.new()
 assembly.name="LaneSign"
 parent.add_child(assembly)
 assembly.position=at
 Style.bevel_panel(assembly,Vector3.ZERO,Vector3(width,0.284,0.082),0.025,0.015,Color("#36453e"))
 var scale:=minf(0.0035,width/maxf(1.0,caption.length()*27.0)*0.87)
 Style.signage(assembly,Vector3(0,0,0.047),caption,tint,0,scale)
 for x in [-0.43,0.43]:
  Style.bolt(assembly,Vector3(width*x,0,0.049),0.012,0.008,Color("#72796a"))
  if suspended:
   var height:=ROOF_UNDERSIDE-at.y-0.15
   Style.pipe(assembly,Vector3(width*x,height*0.5+0.14,0),height,0.014,Color("#555c51"),false)

static func equipment_front(body: StaticBody3D, title: String, accent: Color, yaw: float=0.0) -> void:
 # Match the original 1.3x1.4x0.8 block envelope.
 for child: Node in body.get_children():
  if child is VisualInstance3D:
   child.hide()
 var cabinet:=Node3D.new()
 body.add_child(cabinet)
 cabinet.rotation.y=yaw
 var casing:=Color("#535d52")
 Style.bevel_panel(cabinet,Vector3.ZERO,Vector3(1.30,1.40,0.80),0.058,0.036,casing)
 Style.bevel_panel(cabinet,Vector3(0,-0.25,0.394),Vector3(1.15,0.72,0.025),0.023,0.010,Color("#3d4840"))
 Style.vent(cabinet,Vector3(0.23,-0.36,0.406),0,0.43,0.22,true)
 var panel:=Style.bevel_panel(cabinet,Vector3(0,0.378,0.402),Vector3(1.14,0.38,0.049),0.029,0.013,Color("#263431"))
 Style.signage(cabinet,Vector3(0,0.403,0.436),title,accent,0,0.00192)
 Style.mesh(cabinet,Vector3(0,0.269,0.438),Vector3(0.59,0.010,0.006),accent.darkened(0.24),true)
 panel.name="PracticeConsoleFace"


# Painted direction cues are only a thin skin on original collision shapes.
static func obstacle_edge(body: StaticBody3D, y: float, z: float, width: float, thick: float) -> void:
 var housing:=Node3D.new()
 body.add_child(housing)
 housing.position=Vector3(0,y,z)
 housing.name="PracticeEdgePaint"
 var tread:=Style.mesh(housing,Vector3.ZERO,Vector3(width,thick,0.014),Color("#414a40"))
 Style.wear(tread,Color("#414a40"),1,0.58,true)
 var slots:=maxi(1,floori(width/0.242))
 for i in range(slots):
  var paint:=Node3D.new()
  housing.add_child(paint)
  paint.position.x=(float(i)-float(slots-1)*0.5)*0.240
  paint.scale.y=thick/0.22
  Style.hazard_bar(paint,Vector3(0,0,0.010),Color("#ae9360"))

# Reuse the exact practice hit shape. Nothing is hidden or enlarged; the new
# graphics sit a few millimetres off the existing capsule front.
static func target_finish(dummy: Node3D, number: int) -> void:
 var display:=Node3D.new()
 display.name="PracticeTargetFinish"
 dummy.add_child(display)
 dummy.material.albedo_color=Color("#4e7878")
 dummy.material.roughness=0.76
 # Conform the marking to the curved surface rather than laying a flat ring
 # across it. This keeps distant edges from intersecting the hit mesh.
 var rings:=SurfaceTool.new()
 rings.begin(Mesh.PRIMITIVE_TRIANGLES)
 rings.set_normal(Vector3.BACK)
 for radius in [0.104,0.205]:
  for i in range(40):
   var points: Array[Vector3]=[]
   for step in [0,1]:
    var angle: float=TAU*(i+step)/40.0
    for offset in [-0.007,0.006]:
     var x: float=cos(angle)*(radius+offset)
     var y: float=0.924+sin(angle)*(radius+offset)
     points.append(Vector3(x,y,sqrt(maxf(0.0,0.16-x*x))+0.006))
   for vertex in [0,2,1,1,2,3]:
    rings.add_vertex(points[vertex])
 var mark:=MeshInstance3D.new()
 mark.mesh=rings.commit()
 var ink:=StandardMaterial3D.new()
 ink.albedo_color=Color("#bdd3cc")
 ink.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 ink.cull_mode=BaseMaterial3D.CULL_DISABLED
 mark.material_override=ink
 display.add_child(mark)
 var base:=Style.bevel_panel(display,Vector3(0,0.049,0.012),Vector3(0.616,0.096,0.407),0.029,0.014,STEEL)
 base.name="TargetVisualMount"
 Style.signage(display,Vector3(0,1.244,0.408),"%02d"%number,COLD,0,0.00155)
