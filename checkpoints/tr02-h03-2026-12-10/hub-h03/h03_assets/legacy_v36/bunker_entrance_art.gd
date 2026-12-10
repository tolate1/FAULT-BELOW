extends RefCounted
## The arrival end of the hub. This is scenery behind the spawn, not a second expedition exit.
const Style=preload("res://h03_assets/legacy_v36/bunker_style.gd")
const GLASS=preload("res://h03_assets/legacy_v36/bunker_arrival_glass.gdshader")

static func steel(parent: Node3D, at: Vector3, size: Vector3, tint: Color, detail: float=0.56) -> void:
 Style.wear(Style.mesh(parent,at,size,tint),tint,1,detail)

static func mount(parent: Node3D, caption: String, shadows: bool) -> void:
 var bay:=Node3D.new()
 bay.name="ArrivalBay"
 parent.add_child(bay)
 bay.position=Vector3(0,0,6.47)
 bay.rotation.y=PI
 var surround:=Color("#4e5149")
 var leaf:=Color("#4e5551")
 var rim:=Color("#343c39")
 for side in [-1,1]:
  Style.bevel_panel(bay,Vector3(side*1.35,1.30,0.27),Vector3(0.26,2.60,0.63),0.020,0.020,surround)
  steel(bay,Vector3(side*1.205,1.22,0.10),Vector3(0.10,2.44,0.28),rim)
  steel(bay,Vector3(side*1.34,0.31,0.61),Vector3(0.255,0.57,0.047),Style.LOWER)
 Style.bevel_panel(bay,Vector3(0,2.59,0.25),Vector3(2.96,0.28,0.69),0.045,0.026,surround)
 # A narrow, dark shadow channel hides the mounting face of the steel lintel.
 steel(bay,Vector3(0,2.672,0.601),Vector3(2.69,0.044,0.037),rim)
 var plate:=Style.bevel_panel(bay,Vector3(0,2.582,0.609),Vector3(1.42,0.138,0.032),0.010,0.008,Color("#3e4742"))
 plate.name="ArrivalIdentification"
 Style.signage(bay,Vector3(0,2.574,0.629),caption,Color("#b7c1af"),0,0.00242)
 for side in [-1,1]:
  Style.bolt(bay,Vector3(side*0.667,2.582,0.629),0.008,0.008,Color("#697165"))
 # Cast reveal at the junction between the entrance returns and the
 # overhead beam; held clear of the actual headroom.
 steel(bay,Vector3(0,2.774,1.135),Vector3(3.04,0.029,0.021),Color("#494a41"))
 steel(bay,Vector3(0,2.747,1.139),Vector3(3.04,0.015,0.023),Color("#77756a"))
 for side in [-1,1]:
  Style.bevel_panel(bay,Vector3(side*1.35,2.56,0.612),Vector3(0.081,0.114,0.037),0.008,0.007,Color("#64675b"))
 steel(bay,Vector3(0,2.45,0.18),Vector3(2.50,0.068,0.65),rim)
 # Two solid service leaves against the existing collision wall.
 for side in [-1,1]:
  var x: float=0.593*side
  Style.bevel_panel(bay,Vector3(x,1.204,0.05),Vector3(1.166,2.385,0.14),0.053,0.020,rim,6)
  Style.bevel_panel(bay,Vector3(x,1.204,0.122),Vector3(1.108,2.30,0.055),0.041,0.016,leaf,6)
  var window:=Vector3(x,1.685,0.145)
  Style.bevel_panel(bay,window,Vector3(0.465,0.722,0.065),0.043,0.013,Color("#4a544e"))
  Style.cut_panel(bay,window+Vector3(0,0,0.033),Vector3(0.398,0.635,0.011),0.032,rim)
  var pane:=MeshInstance3D.new()
  pane.name="InspectionWindow"+str(side)
  var quad:=QuadMesh.new()
  quad.size=Vector2(0.337,0.553)
  pane.mesh=quad
  var glass:=ShaderMaterial.new()
  glass.shader=GLASS
  pane.material_override=glass
  bay.add_child(pane)
  pane.position=window+Vector3(0,0,0.040)
  for bolt_x in [-0.202,0.202]:
   for bolt_y in [-0.322,0.322]:
    Style.bolt(bay,window+Vector3(bolt_x,bolt_y,0.037),0.009,0.008,Color("#6a7165"))
  for y in [0.46,1.96]:
   Style.bevel_panel(bay,Vector3(x+side*0.51,y,0.159),Vector3(0.072,0.18,0.065),0.010,0.011,surround)
  var latch:=Vector3(side*0.143,1.00,0.151)
  Style.cut_panel(bay,latch,Vector3(0.098,0.35,0.035),0.014,rim)
  for y in [-0.101,0.101]:
   Style.bevel_panel(bay,latch+Vector3(0,y,0.038),Vector3(0.059,0.047,0.055),0.011,0.009,Color("#565e56"))
  Style.bevel_panel(bay,latch+Vector3(0,0,0.073),Vector3(0.043,0.243,0.035),0.012,0.011,Color("#767c6f"))
  Style.bevel_panel(bay,Vector3(x,0.17,0.163),Vector3(1.06,0.24,0.028),0.021,0.008,Color("#424a43"),6)
  for x_offset in [-0.48,0.48]:
   Style.bolt(bay,Vector3(x+x_offset,0.204,0.182),0.011,0.007,Color("#70776b"))
 Style.bevel_panel(bay,Vector3(0,0.021,0.226),Vector3(2.46,0.039,0.43),0.012,0.010,surround)
 for z in [0.27,0.33,0.39]:
  steel(bay,Vector3(0,0.041,z),Vector3(2.40,0.006,0.015),Color("#62675d"))
 steel(bay,Vector3(0,2.364,0.426),Vector3(0.95,0.095,0.239),rim)
 Style.mesh(bay,Vector3(0,2.31,0.438),Vector3(0.81,0.023,0.098),Color("#dce8e7"),true)
 var bounce:=Style.spot(bay,Vector3(0,2.290,0.555),Vector3(0,1.12,0.12),Color("#d5e7ee"),0.49,61,shadows)
 bounce.name="ArrivalLight"
 bounce.spot_range=2.70
 var floor_fill:=Style.spot(bay,Vector3(0,2.24,0.51),Vector3(0,0.01,1.76),Color("#dce8f1"),0.54,39,shadows)
 floor_fill.spot_range=4.4
 for side in [-1,1]:
  var run:=Node3D.new()
  bay.add_child(run)
  run.position=Vector3(side*2.535,0,1.8)
  run.rotation.y=-PI*0.5*side
  var conduit:=Color("#51564d")
  Style.pipe(run,Vector3(0,2.43,0.059),1.68,0.022,conduit,false)
  for y in [1.71,2.20,2.87]:
   steel(run,Vector3(0,y,0.061),Vector3(0.098,0.047,0.092),surround)
  Style.cut_panel(run,Vector3(0,1.46,0.063),Vector3(0.26,0.36,0.083),0.014,conduit)
  steel(run,Vector3(0,1.46,0.113),Vector3(0.143,0.249,0.020),conduit.darkened(0.14))
  Style.mesh(run,Vector3(0,1.409,0.130),Vector3(0.033,0.017,0.013),rim)
