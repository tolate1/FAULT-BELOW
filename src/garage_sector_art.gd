extends RefCounted

const Art=preload("res://src/first_arena_art.gd")
const STEEL=Color(0.23,0.30,0.31)
const CONCRETE=Color(0.45,0.47,0.43)
const AMBER=Color(0.71,0.52,0.25)
const PISTACHIO=Color(0.51,0.84,0.64)
const BLUE=Color(0.37,0.72,0.78)

static func plaque(parent: Node3D, label: String, position: Vector3, width: float, angle := 0.0) -> Label3D:
 var frame:=Node3D.new()
 parent.add_child(frame)
 frame.position=position
 frame.rotation.y=angle
 Art.block(frame,Vector3.ZERO,Vector3(width,0.38,0.13),STEEL)
 return Art.plate(frame,label,Vector3(0,0,0.074),0.18)

static func line(parent: Node3D, a: Vector3,b: Vector3, color: Color, raised:=0.0) -> void:
 var d:=b-a
 var stripe:=Art.block(parent,(a+b)*0.5+Vector3.UP*(raised+0.011),Vector3(0.091,0.013,d.length()),color)
 stripe.rotation.y=atan2(d.x,d.z)

static func lamp(parent: Node3D, position: Vector3, warm: bool) -> void:
 Art.block(parent,position,Vector3(1.23,0.13,0.32),STEEL)
 Art.marker(parent,position-Vector3.UP*0.074,Vector3(1.02,0.028,0.19),Color(0.86,0.86,0.66))
 var light:=OmniLight3D.new()
 light.omni_range=8.0
 light.light_energy=1.1
 light.light_color=Color(1.0,0.82,0.54) if warm else Color(0.72,0.86,0.88)
 parent.add_child(light)
 light.position=position-Vector3.UP*0.25

static func jamb(parent: Node3D, position: Vector3, angle: float, text: String, width:=3.4) -> Node3D:
 var frame:=Node3D.new()
 parent.add_child(frame)
 frame.position=position
 frame.rotation.y=angle
 for side in [-1,1]:
  Art.block(frame,Vector3(side*(width*0.5+0.08),1.51,0),Vector3(0.18,3.04,0.38),STEEL)
  Art.block(frame,Vector3(side*(width*0.5+0.077),0.40,0.203),Vector3(0.12,0.40,0.025),AMBER)
 Art.block(frame,Vector3(0,3.09,0),Vector3(width+0.35,0.27,0.36),STEEL)
 if not text.is_empty():
  plaque(frame,text,Vector3(0,2.84,0.19),width-0.36)
 return frame

static func gate_marks(frame: Node3D) -> Node3D:
 var outline:=Node3D.new()
 outline.name="MandatoryExitOutline"
 frame.add_child(outline)
 for z in [-0.215,0.215]:
  for sign_value in [-1,1]:
   Art.marker(outline,Vector3(sign_value*1.68,1.51,z),Vector3(0.055,2.89,0.036),PISTACHIO)
  Art.marker(outline,Vector3(0,2.99,z),Vector3(3.36,0.045,0.028),PISTACHIO)
 outline.hide()
 return outline

static func lift(parent: Node3D, point: Vector3, sector_name: String, angle:=0.0) -> void:
 var cab:=jamb(parent,point,angle,sector_name,3.50)
 Art.block(cab,Vector3(0,0.031,0.70),Vector3(3.54,0.052,1.90),STEEL)
 for x in [-1.58,1.58]:
  line(cab,Vector3(x,0,0.13),Vector3(x,0,1.60),AMBER,0.053)
 lamp(cab,Vector3(0,3.39,-0.06),true)
