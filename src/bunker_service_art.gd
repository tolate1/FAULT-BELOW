extends RefCounted
## Local presentation of the existing archive and training access. No new
## interaction target, physics body, or station definition is registered.
const Style=preload("res://src/bunker_style.gd")

static func stand(body: StaticBody3D, title: String, kind: String, yaw: float, shadows: bool) -> void:
 for child: Node in body.get_children():
  if child is VisualInstance3D:
   child.hide()
 body.rotation.y=yaw
 body.set_meta("front_yaw",body.rotation.y)
 var collision:=body.get_child(1) as CollisionShape3D
 (collision.shape as BoxShape3D).size=Vector3(1.28,1.7,0.84)
 var prop:=Node3D.new()
 prop.name={"archive":"ArchiveStand","range":"RangeStand","location":"LocationStand"}[kind]
 body.add_child(prop)
 var ink:=Color("#dcbe83") if kind=="range" else (Color("#afd7d0") if kind=="archive" else Color("#bed3a2"))
 var coat:=Color("#606053") if kind=="range" else Color("#4f5c55")
 var rubber:=Color("#26312e")
 # Two legs under the pedestal make its base and actual floor contact visible.
 for x in [-0.446,0.446]:
  Style.bevel_panel(prop,Vector3(x,-0.647,0.002),Vector3(0.158,0.100,0.714),0.025,0.017,rubber)
 Style.bevel_panel(prop,Vector3(0,-0.241,0.003),Vector3(1.20,0.813,0.738),0.058,0.022,coat)
 Style.bevel_panel(prop,Vector3(0,-0.23,0.368),Vector3(1.04,0.665,0.038),0.042,0.014,coat.darkened(0.21))
 Style.bevel_panel(prop,Vector3(0,0.27,0.015),Vector3(1.247,0.393,0.79),0.064,0.035,coat)
 var deck:=Node3D.new()
 prop.add_child(deck)
 deck.position=Vector3(0,0.453,0.355)
 deck.rotation.x=0.38
 var keybed:=Style.bevel_panel(deck,Vector3(0,0.022,0),Vector3(0.791,0.125,0.022),0.013,0.008,rubber)
 keybed.rotation.x=PI*0.5
 for i in range(4):
  var key:=Style.bevel_panel(deck,Vector3(-0.25+i*0.123,0.040,0),Vector3(0.074,0.068,0.021),0.011,0.008,Color("#687369"))
  key.rotation.x=PI*0.5
 Style.mesh(deck,Vector3(0.293,0.039,0),Vector3(0.056,0.019,0.057),ink.darkened(0.18),true)
 var face:=Node3D.new()
 prop.add_child(face)
 face.position=Vector3(0,0.629,0.22)
 face.rotation.x=-0.16
 Style.bevel_panel(face,Vector3.ZERO,Vector3(1.120,0.547,0.141),0.039,0.019,rubber)
 Style.bevel_panel(face,Vector3(0,0,0.072),Vector3(0.936,0.402,0.017),0.019,0.006,Color("#263538"))
 Style.mesh(face,Vector3(0,0,0.084),Vector3(0.834,0.313,0.009),Color("#433e30") if kind=="range" else Color("#233d3f"),true)
 Style.signage(face,Vector3(0,0.052,0.095),title,ink,0,0.00155)
 Style.mesh(face,Vector3(0,-0.018,0.096),Vector3(0.676,0.006,0.006),ink.darkened(0.34),true)
 for i in range(3):
  Style.mesh(face,Vector3(-0.2+i*0.13,-0.074,0.095),Vector3(0.082,0.009,0.005),ink.darkened(0.24),true)
 for x in [-0.49,0.49]:
  for y in [-0.194,0.194]:
   Style.bolt(face,Vector3(x,y,0.071),0.012,0.010,Color("#7a7d6e"))
 Style.vent(prop,Vector3(0.28,-0.36,0.396),0,0.379,0.224,true)
 var service_plate:=Style.bevel_panel(prop,Vector3(-0.279,-0.34,0.398),Vector3(0.209,0.322,0.025),0.016,0.007,coat)
 service_plate.name="PedestalInspectionPlate"
 for x in [-0.345,-0.217]:
  for y in [-0.459,-0.221]:
   Style.bolt(prop,Vector3(x,y,0.418),0.009,0.009,Color("#6f796c"))
 # The slim station caption is readable above the terminal from the route.
 var header:=Style.bevel_panel(prop,Vector3(0,1.202,0.127),Vector3(1.38,0.211,0.085),0.017,0.013,rubber)
 header.name="StationNameplate"
 Style.signage(prop,Vector3(0,1.201,0.174),title,ink,0,0.00240)
 for x in [-0.49,0.49]:
  Style.pipe(prop,Vector3(x,1.017,-0.018),0.207,0.020,rubber,false)
 var pool:=Style.spot(prop,Vector3(0,1.046,0.506),Vector3(0,0.26,0.38),ink.lightened(0.38),0.55,53,shadows)
 pool.spot_range=2.5

static func route(parent: Node3D, archive: String, range_name: String, hub: String) -> void:
 var art:=Node3D.new()
 art.name="ServiceWayfinding"
 parent.add_child(art)
 # This is a suspended sign well past the entrance, above player headroom.
 var signpost:=Node3D.new()
 art.add_child(signpost)
 signpost.position=Vector3(5.37,2.93,1.72)
 signpost.rotation.y=-PI*0.5
 var beam_color:=Color("#49534d")
 var sign_face:=Style.bevel_panel(signpost,Vector3.ZERO,Vector3(1.57,0.462,0.116),0.035,0.016,beam_color)
 var matte:=StandardMaterial3D.new()
 matte.albedo_color=Color("#434d47")
 matte.roughness=0.95
 matte.metallic_specular=0.18
 sign_face.material_override=matte
 Style.signage(signpost,Vector3(0,0.111,0.069),"↖  "+archive,Color("#bee1d6"),0,0.0027)
 Style.signage(signpost,Vector3(0,-0.105,0.070),range_name+"  →",Color("#dec995"),0,0.0027)
 Style.signage(signpost,Vector3(0,0,-0.068),hub,Color("#d2d7c5"),PI,0.0037)
 Style.mesh(signpost,Vector3(0,0.002,0.068),Vector3(1.42,0.006,0.005),Color("#657269"))
 for x in [-0.615,0.615]:
  Style.pipe(signpost,Vector3(x,0.499,0),0.573,0.024,Color("#424a41"),false)
  Style.mesh(signpost,Vector3(x,0.784,0),Vector3(0.137,0.035,0.14),beam_color)
 # Floor direction changes mark the actual accessible path, never a shortcut
 # through the new room partitions. Existing main-corridor paint is untouched.
 Style.route_arrow(art,Vector3(4.10,0.020,1.61),-PI*0.5,0.67,Color("#9eb49c"))
 Style.route_arrow(art,Vector3(5.58,0.020,2.87),PI,0.74,Color("#ad985f"))
 Style.route_arrow(art,Vector3(6.39,0.020,5.51),-PI*0.5,0.73,Color("#ad985f"))


# Storage previously stood in the way without collision. It now sits on the
# far side of the service lane with a low, solid bench collider under it.
static func cargo(body: StaticBody3D) -> void:
 body.get_child(0).hide()
 body.name="ServiceStorage"
 var steel:=Color("#4c5550")
 Style.bevel_panel(body,Vector3(0,0.450,0),Vector3(1.48,0.09,0.80),0.023,0.016,Color("#64685f"),7)
 for x in [-0.63,0.63]:
  for z in [-0.315,0.315]:
   Style.bevel_panel(body,Vector3(x,-0.03,z),Vector3(0.095,0.94,0.086),0.014,0.013,steel)
 Style.bevel_panel(body,Vector3(0,-0.289,0),Vector3(1.31,0.067,0.626),0.014,0.009,steel)
 for x in [-0.57,0.57]:
  Style.bevel_panel(body,Vector3(x,0.24,0.338),Vector3(0.113,0.291,0.034),0.012,0.009,steel)
 var case_art=preload("res://src/bunker_right_art.gd")
 case_art.supply_case(body,Vector3(-0.385,0.630,-0.077),Vector3(0.44,0.265,0.38),Color("#585f54"),0.15,"04")
 case_art.supply_case(body,Vector3(0.215,0.674,0.079),Vector3(0.57,0.353,0.40),Color("#696652"),-0.11,"05")
