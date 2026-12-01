extends Node3D
signal strike(amount: int)
const RADIUS=0.9
const WARNING=1.1
const PERIOD=1.4
var countdown: float=WARNING
var active: bool=false
var plate: MeshInstance3D
var label: Label3D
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
 label=Label3D.new()
 label.text="LIVE CIRCUIT"
 label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
 label.font_size=24
 label.pixel_size=0.004
 label.position.y=0.35
 add_child(label)
func occupies(pos: Vector3) -> bool:
 var offset:=pos-global_position
 return Vector2(offset.x,offset.z).length()<=RADIUS and offset.y<0.7 and offset.y> -0.15
func tick(delta: float,occupied: bool) -> void:
 if not occupied:
  countdown=WARNING
  active=false
  label.text="LIVE CIRCUIT"
  plate.material_override.albedo_color=Color(0.52,0.42,0.12)
  return
 countdown=maxf(0,countdown-maxf(0,delta))
 if countdown<=0:
  active=true
  countdown=PERIOD
  strike.emit(9)
 label.text="SHOCK %.1fs"%countdown if active else "MOVE / %.1fs"%countdown
 plate.material_override.albedo_color=Color(0.82,0.28,0.10) if active else Color(1.0,0.76,0.20)
