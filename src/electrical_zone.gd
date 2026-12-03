extends Node3D
signal strike(amount: int)
const Art=preload("res://src/first_arena_art.gd")
const RADIUS=0.9
const WARNING=1.1
const PERIOD=1.4
var countdown: float=WARNING
var active: bool=false
var plate: MeshInstance3D
var label: Label3D
var recessed_grate: bool=false
var warning_lamp: StandardMaterial3D
func _ready() -> void:
 plate=MeshInstance3D.new()
 var shape:=CylinderMesh.new()
 shape.top_radius=RADIUS
 shape.bottom_radius=RADIUS
 shape.height=0.025
 shape.radial_segments=24
 plate.mesh=shape
 var mat:=StandardMaterial3D.new()
 mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 mat.albedo_color=Color(0.52,0.42,0.12)
 plate.material_override=mat
 add_child(plate)
 if recessed_grate:
  build_grate()
  return
 label=Label3D.new()
 label.text="LIVE CIRCUIT"
 label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
 label.font_size=24
 label.pixel_size=0.004
 label.position.y=0.35
 add_child(label)
func build_grate() -> void:
 var iron:=Color(0.15,0.21,0.20)
 var brass:=Color(0.72,0.51,0.23)
 for index in range(-5,6):
  var x:=float(index)*0.147
  var span:=2.0*sqrt(RADIUS*RADIUS-x*x)-0.08
  Art.block(self,Vector3(x,0.027,0),Vector3(0.094,0.028,span),iron)
 for z in [-0.69,0.69]:
  Art.block(self,Vector3(0,0.040,z),Vector3(1.13,0.025,0.059),brass)
 for sign_value in [-1,1]:
  var z:=float(sign_value)*0.92
  Art.block(self,Vector3(0,0.012,z),Vector3(0.90,0.021,0.14),brass)
  for x in [-0.26,0.0,0.26]:
   var stripe:=Art.block(self,Vector3(x,0.026,z),Vector3(0.09,0.009,0.15),iron)
   stripe.rotation.y=0.43
 var beacon:=Node3D.new()
 add_child(beacon)
 beacon.position=Vector3(0,0,-0.92)
 Art.block(beacon,Vector3(0,0.048,0),Vector3(0.29,0.095,0.12),iron)
 warning_lamp=Art.marker(beacon,Vector3(0,0.089,0),Vector3(0.22,0.033,0.073),Color(0.99,0.56,0.21))

func show_state(text: String, color: Color) -> void:
 plate.material_override.albedo_color=color
 if recessed_grate:
  warning_lamp.emission=Color(0.98,0.28,0.13) if active else Color(0.99,0.56,0.21)
  warning_lamp.emission_energy_multiplier=1.35 if countdown<WARNING or active else 0.68
 else:
  label.text=text

func occupies(pos: Vector3) -> bool:
 var offset:=pos-global_position
 return Vector2(offset.x,offset.z).length()<=RADIUS and offset.y<0.7 and offset.y> -0.15
func tick(delta: float,occupied: bool) -> void:
 if not occupied:
  countdown=WARNING
  active=false
  show_state("LIVE CIRCUIT",Color(0.52,0.42,0.12))
  return
 countdown=maxf(0,countdown-maxf(0,delta))
 if countdown<=0:
  active=true
  countdown=PERIOD
  strike.emit(9)
 show_state("SHOCK %.1fs"%countdown if active else "MOVE / %.1fs"%countdown,
  Color(0.82,0.28,0.10) if active else Color(1.0,0.76,0.20))
