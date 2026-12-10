extends RefCounted
## Physical right-side fixtures. Existing station bodies keep their interaction IDs.
const Style=preload("res://h03_assets/legacy_v36/bunker_style.gd")
const TERMINAL_GLASS=preload("res://h03_assets/legacy_v36/bunker_terminal.gdshader")

static func mount(body: StaticBody3D, yaw: float, dimensions: Vector3) -> void:
 for child in body.get_children():
  if child is VisualInstance3D:
   child.hide()
 body.rotation.y=yaw
 body.set_meta("front_yaw",yaw)
 ((body.get_child(1) as CollisionShape3D).shape as BoxShape3D).size=dimensions

static func steel(parent: Node3D, pos: Vector3, size: Vector3, tint: Color) -> MeshInstance3D:
 var part:=Style.mesh(parent,pos,size,tint)
 Style.wear(part,tint,1,0.64)
 return part

static func agent(body: StaticBody3D, caption: String, yaw: float, shadows: bool) -> void:
 mount(body,yaw,Vector3(1.20,1.75,0.83))
 var booth:=Node3D.new()
 booth.name="AgentBooth"
 booth.scale.x=0.89
 body.add_child(booth)
 var housing:=Color("#454843")
 var trim:=Color("#56584f")
 var ink:=Color("#a8c8d6")
 # Tall flush alcove around the angled screen and recessed operator console.
 steel(booth,Vector3(0,0.74,-0.41),Vector3(1.50,2.77,0.16),housing.darkened(0.20))
 for side in [-1,1]:
  steel(booth,Vector3(side*0.68,0.70,-0.08),Vector3(0.13,2.78,0.62),trim)
  steel(booth,Vector3(side*0.60,0.70,0.132),Vector3(0.035,2.65,0.088),trim.lightened(0.16))
 steel(booth,Vector3(0,1.84,-0.03),Vector3(1.50,0.31,0.70),housing)
 Style.signage(booth,Vector3(0,1.84,0.331),caption,Style.PAPER,0,0.0052,true)
 steel(booth,Vector3(0,1.651,0.122),Vector3(0.76,0.06,0.15),Style.FRAME)
 Style.mesh(booth,Vector3(0,1.616,0.151),Vector3(0.68,0.022,0.068),Color("#ffe6bd"),true)
 Style.spot(booth,Vector3(0,1.58,0.262),Vector3(0,0.62,0.28),Color("#f8dcae"),0.82,56,shadows)
 steel(booth,Vector3(0,-0.25,0.02),Vector3(1.15,0.90,0.75),housing)
 for side in [-1,1]:
  steel(booth,Vector3(side*0.25,-0.22,0.406),Vector3(0.47,0.65,0.019),housing.lightened(0.08))
 Style.vent(booth,Vector3(0.35,-0.40,0.427),0,0.22,0.19)
 var screen:=Node3D.new()
 booth.add_child(screen)
 screen.position=Vector3(0,0.83,0.235)
 screen.rotation.x=-0.16
 Style.bevel_panel(screen,Vector3.ZERO,Vector3(0.99,0.71,0.20),0.047,0.027,trim)
 Style.cut_panel(screen,Vector3(0,0,0.110),Vector3(0.89,0.628,0.019),0.024,Color("#212a2d"))
 # Power casing and side exhausts remain visible from a passing view.
 for side in [-1,1]:
  Style.vent(screen,Vector3(side*0.500,-0.002,-0.003),PI*0.5*side,0.132,0.27,true)
 steel(booth,Vector3(0,0.66,-0.052),Vector3(0.55,0.45,0.238),housing)
 for side in [-1,1]:
  Style.pipe(booth,Vector3(side*0.225,0.53,0.046),0.40,0.016,Style.FRAME,false)
 var crt:=MeshInstance3D.new()
 var panel:=QuadMesh.new()
 panel.size=Vector2(0.79,0.53)
 crt.mesh=panel
 var glass:=ShaderMaterial.new()
 glass.shader=TERMINAL_GLASS
 crt.material_override=glass
 screen.add_child(crt)
 crt.position.z=0.132
 for x in [-0.423,0.423]:
  for y in [-0.283,0.283]:
   Style.bolt(screen,Vector3(x,y,0.127),0.009,0.008,Color("#73786c"))
 for i in range(3):
  Style.mesh(screen,Vector3(0.267+i*0.036,-0.292,0.123),Vector3(0.013,0.008,0.011),
    Color("#bdd19b") if i==0 else Color("#5d6655"),i==0)
 Style.mesh(screen,Vector3(-0.035,-0.016,0.138),Vector3(0.006,0.389,0.006),Color("#426475"),true)
 var head:=MeshInstance3D.new()
 var ring:=TorusMesh.new()
 ring.inner_radius=0.062
 ring.outer_radius=0.074
 ring.rings=18
 ring.ring_segments=6
 head.mesh=ring
 head.rotation.x=PI*0.5
 head.position=Vector3(-0.19,0.085,0.139)
 var line:=StandardMaterial3D.new()
 line.albedo_color=ink
 line.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 head.material_override=line
 screen.add_child(head)
 for side in [-1,1]:
  var shoulder:=Style.mesh(screen,Vector3(-0.19+side*0.077,-0.06,0.139),Vector3(0.013,0.171,0.009),ink,true)
  shoulder.rotation.z=-side*0.44
 Style.mesh(screen,Vector3(-0.19,-0.132,0.139),Vector3(0.212,0.013,0.008),ink,true)
 stat_strip(screen,"Health",0.104,Color("#9ec9ac"))
 stat_strip(screen,"Armor",-0.055,Color("#a8c8d6"))
 var readout:=Label3D.new()
 readout.name="AgentReadout"
 readout.position=Vector3(0.08,-0.204,0.142)
 readout.font_size=42
 readout.pixel_size=0.00112
 readout.modulate=ink
 readout.outline_size=0
 screen.add_child(readout)
 var deck:=Node3D.new()
 booth.add_child(deck)
 deck.position=Vector3(0,0.28,0.38)
 deck.rotation.x=0.27
 Style.bevel_panel(deck,Vector3.ZERO,Vector3(1.17,0.085,0.48),0.021,0.023,Color("#6c6d61"))
 steel(deck,Vector3(0.00,0.042,0.01),Vector3(1.04,0.015,0.32),Color("#444941"))
 for i in range(6):
  for row in range(2):
   var at:=Vector3(-0.41+i*0.116,0.059,0.071-row*0.110)
   var bed:=Style.bevel_panel(deck,at-Vector3(0,0.004,0),Vector3(0.100,0.088,0.014),0.010,0.006,Style.FRAME)
   bed.rotation.x=PI*0.5
   var key_tone:=Color("#6b7164") if row==1 and i%3==0 else Color("#50584e")
   var key:=Style.bevel_panel(deck,at+Vector3(0,0.010,0),Vector3(0.074,0.066,0.027),0.009,0.008,key_tone)
   key.rotation.x=PI*0.5
   if i%2==0:
    Style.mesh(deck,at+Vector3(0,0.024,0.009),Vector3(0.026,0.0035,0.0045),Color("#a1a48f"))
 var selector: Vector3=Vector3(0.40,0.052,0.031)
 var socket:=CylinderMesh.new()
 socket.height=0.029
 socket.top_radius=0.056
 socket.bottom_radius=0.062
 var socket_part:=MeshInstance3D.new()
 socket_part.mesh=socket
 deck.add_child(socket_part)
 socket_part.position=selector
 Style.wear(socket_part,Color("#373c32"),1)
 Style.mesh(deck,selector+Vector3(0,0.020,0),Vector3(0.054,0.015,0.056),Style.AMBER,true)

static func stat_strip(screen: Node3D, id: String, y: float, tint: Color) -> void:
 var stat:=Label3D.new()
 stat.name=id+"Value"
 stat.position=Vector3(0.17,y+0.032,0.143)
 stat.font_size=42
 stat.pixel_size=0.00106
 stat.modulate=tint
 stat.outline_size=0
 screen.add_child(stat)
 Style.mesh(screen,Vector3(0.17,y-0.027,0.139),Vector3(0.294,0.018,0.006),Color("#253b43"),true)
 var level:=Style.mesh(screen,Vector3(0.17,y-0.027,0.143),Vector3(0.294,0.018,0.004),tint.darkened(0.19),true)
 level.name=id+"Fill"

static func update_stat(screen: Node, id: String, abbreviation: String, value: int, maximum: int) -> void:
 var label:=screen.get_node(id+"Value") as Label3D
 label.text="%s %d"%[abbreviation,value]
 var level:=screen.get_node(id+"Fill") as MeshInstance3D
 var fraction:=clampf(float(value)/maximum,0.0,1.0)
 level.scale.x=maxf(fraction,0.001)
 level.position.x=0.023+0.147*fraction

static func agent_status(body: Node3D, caption: String, hp: int, armor: int) -> void:
 var readout:=body.find_child("AgentReadout",true,false) as Label3D
 if readout!=null:
  readout.text=caption
  var screen:=readout.get_parent()
  update_stat(screen,"Health","HP",hp,140)
  update_stat(screen,"Armor","ARM",armor,60)

static func rewards(body: StaticBody3D, caption: String, shadows: bool) -> void:
 mount(body,-PI*0.5,Vector3(1.64,2.58,0.69))
 (body.get_child(1) as CollisionShape3D).position.y=0.59
 var booth:=Node3D.new()
 booth.name="RewardsHatch"
 body.add_child(booth)
 var trim:=Color("#4f534b")
 var plaster:=Color("#5f625b")
 var dark:=Color("#2e3531")
 steel(booth,Vector3(0,-0.20,0),Vector3(1.70,0.98,0.70),trim)
 Style.cut_panel(booth,Vector3(0,-0.22,0.359),Vector3(1.60,0.79,0.027),0.043,trim.lightened(0.06))
 steel(booth,Vector3(0,-0.619,0.378),Vector3(1.70,0.11,0.037),dark)
 # Rolled edge, recessed face seam and flush fasteners on the real counter.
 Style.bevel_panel(booth,Vector3(0,0.30,0.035),Vector3(1.79,0.095,0.78),0.024,0.024,plaster,7)
 Style.cut_panel(booth,Vector3(0,0.291,0.427),Vector3(1.79,0.085,0.045),0.016,plaster.lightened(0.10))
 steel(booth,Vector3(0,0.227,0.394),Vector3(1.71,0.043,0.022),dark)
 steel(booth,Vector3(0,0.86,-0.36),Vector3(1.69,1.11,0.14),plaster.darkened(0.18))
 for side in [-1,1]:
  steel(booth,Vector3(side*0.80,0.89,-0.03),Vector3(0.13,1.18,0.69),trim)
  steel(booth,Vector3(side*0.725,0.87,0.25),Vector3(0.038,1.01,0.12),dark)
  Style.bevel_panel(booth,Vector3(side*0.834,-0.19,0.209),Vector3(0.070,0.80,0.42),0.016,0.014,trim)
  for y in [0.42,1.27]:
   Style.bevel_panel(booth,Vector3(side*0.806,y,0.326),Vector3(0.048,0.027,0.012),0.004,0.004,plaster)
  for y in [-0.48,0.08]:
   Style.mesh(booth,Vector3(side*0.69,y,0.38),Vector3(0.017,0.017,0.006),dark)
 steel(booth,Vector3(0,1.53,0.045),Vector3(1.75,0.25,0.56),Color("#3d433f"))
 Style.signage(booth,Vector3(-0.08,1.53,0.334),caption,Style.PAPER,0,0.00335,true)
 steel(booth,Vector3(0,1.387,0.19),Vector3(1.14,0.055,0.15),dark)
 Style.mesh(booth,Vector3(0,1.355,0.18),Vector3(1.04,0.018,0.059),Color("#fff0d4"),true)
 var wash:=Style.spot(booth,Vector3(0.14,1.32,0.23),Vector3(0.13,0.52,-0.03),Color("#ffe8c9"),0.83,71,shadows)
 wash.spot_angle_attenuation=1.85
 # Rear shelf stays behind the cases so space around the edge remains readable.
 steel(booth,Vector3(0.36,0.74,-0.22),Vector3(0.68,0.038,0.19),dark)
 supply_case(booth,Vector3(-0.40,0.441,0.08),Vector3(0.36,0.19,0.28),Color("#806d50"),0.12,"03")
 supply_case(booth,Vector3(0.19,0.514,0.085),Vector3(0.66,0.34,0.46),Color("#646c61"),-0.09,"01")
 supply_case(booth,Vector3(0.36,0.839,-0.18),Vector3(0.44,0.16,0.28),Color("#404e46"),0.01,"02")

static func supply_case(parent: Node3D, at: Vector3, size: Vector3, tint: Color, yaw: float, stencilled_code: String) -> void:
 var case_root:=Node3D.new()
 case_root.name="SupplyCase"+stencilled_code
 parent.add_child(case_root)
 case_root.position=at
 case_root.rotation.y=yaw
 var corner:=minf(size.x*0.08,size.y*0.17)
 var front:=size.z*0.51
 var latch_tone:=Color("#484b40")
 Style.bevel_panel(case_root,Vector3.ZERO,size,corner,0.016,tint,8)
 Style.bevel_panel(case_root,Vector3(0,size.y*0.466,0),Vector3(size.x+0.021,0.058,size.z+0.024),0.017,0.013,tint.darkened(0.035),8)
 steel(case_root,Vector3(0,size.y*0.28,front),Vector3(size.x*0.94,0.013,0.018),tint.darkened(0.28))
 steel(case_root,Vector3(0,-size.y*0.43,front),Vector3(size.x*0.90,0.026,0.018),tint.darkened(0.19))
 var grip:=Vector3(0,-size.y*0.055,front)
 Style.cut_panel(case_root,grip,Vector3(size.x*0.35,0.072,0.016),0.012,Style.FRAME)
 for side in [-1,1]:
  var end:=grip+Vector3(side*size.x*0.119,0,0.029)
  steel(case_root,end,Vector3(0.027,0.040,0.041),latch_tone)
  var latch:=Vector3(side*size.x*0.31,size.y*0.22,front)
  case_latch(case_root,latch,minf(1.0,size.y/0.28),latch_tone)
  var rail:=Style.bevel_panel(case_root,Vector3(side*size.x*0.47,0,size.z*0.29),Vector3(0.039,size.y*0.72,0.054),0.010,0.009,tint.darkened(0.21),8)
  rail.rotation.y=side*0.43
  steel(case_root,Vector3(side*size.x*0.45,-size.y*0.26,front),Vector3(0.04,size.y*0.20,0.022),tint.darkened(0.20))
 steel(case_root,grip+Vector3(0,0,0.052),Vector3(size.x*0.24,0.030,0.030),latch_tone)
 Style.signage(case_root,Vector3(size.x*0.28,-size.y*0.20,front+0.012),stencilled_code,Color("#b7b3a0"),0,0.00097)


# Small over-center hardware on the rewards props: separate base, raised
# hinge pin and return loop. It is not a new interactable or collider.
static func case_latch(parent: Node3D, at: Vector3, factor: float, tint: Color) -> void:
 var latch:=Node3D.new()
 latch.name="CaseClaspL" if at.x<0.0 else "CaseClaspR"
 parent.add_child(latch)
 latch.position=at
 latch.scale=Vector3.ONE*maxf(0.66,factor)
 Style.bevel_panel(latch,Vector3(0,-0.009,0.014),Vector3(0.075,0.116,0.018),0.011,0.006,tint)
 var rim:=Color("#676e62")
 for side in [-1,1]:
  Style.bolt(latch,Vector3(side*0.024,-0.044,0.026),0.0072,0.005,rim)
  Style.bolt(latch,Vector3(side*0.025,0.034,0.026),0.0062,0.005,rim)
  Style.bevel_panel(latch,Vector3(side*0.023,-0.006,0.039),Vector3(0.012,0.063,0.017),0.003,0.004,rim)
 Style.bevel_panel(latch,Vector3(0,-0.039,0.040),Vector3(0.048,0.013,0.017),0.003,0.004,rim)
 var hinge:=CylinderMesh.new()
 hinge.radial_segments=10
 hinge.top_radius=0.011
 hinge.bottom_radius=0.011
 hinge.height=0.064
 var pin:=MeshInstance3D.new()
 pin.mesh=hinge
 latch.add_child(pin)
 pin.position=Vector3(0,0.027,0.041)
 pin.rotation.z=PI*0.5
 Style.wear(pin,Color("#555b4f"),1,0.55)
