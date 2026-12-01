extends Node3D
# The rails are visual; the player capsule is swept against the surrounding world.
const OFFSET:=0.65
const TOP_CLEARANCE:=0.12
var height: float=2.4
func _ready() -> void:
 add_to_group("climb_ladder")
 for side in [-1,1]:
  rail(Vector3(0.48*side,height*0.5,0),Vector3(0.08,height,0.10))
 for i in range(floori(height/0.28)+1):
  rail(Vector3(0,0.14+float(i)*0.28,0),Vector3(1.0,0.055,0.10))
func rail(pos: Vector3,size: Vector3) -> void:
 var mesh:=MeshInstance3D.new()
 var shape:=BoxMesh.new()
 shape.size=size
 mesh.mesh=shape
 var mat:=StandardMaterial3D.new()
 mat.albedo_color=Color(0.66,0.55,0.26)
 mesh.material_override=mat
 add_child(mesh)
 mesh.position=pos
func can_attach(pos: Vector3) -> bool:
 var p:=to_local(pos)
 var bottom:=absf(p.y)<0.25 and p.z>=0.0 and p.z<=1.35
 var top:=absf(p.y-height)<0.25 and p.z>=-0.8 and p.z<=1.35
 return absf(p.x)<0.65 and (bottom or top)
func attachment(pos: Vector3) -> Vector3:
 var p:=to_local(pos)
 return to_global(Vector3(0,height+TOP_CLEARANCE if p.y>height*0.5 else 0.06,OFFSET))
func upper_exit() -> Vector3:
 return to_global(Vector3(0,height+TOP_CLEARANCE,-0.75))
