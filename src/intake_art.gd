extends Node3D

const Art=preload("res://src/first_arena_art.gd")
const WALL=Color(0.36,0.40,0.38)
const STEEL=Color(0.23,0.30,0.29)
const DARK=Color(0.12,0.16,0.15)
const ZINC=Color(0.49,0.52,0.44)
const OXIDE=Color(0.46,0.30,0.21)
const STRIPE=Color(0.69,0.52,0.23)
const WHITE=Color(0.80,0.88,0.78)
const AMBER=Color(0.98,0.64,0.24)
const SCREEN_POSITION=Vector3(-2.72,0.98,-0.35)
const SCREEN_SIZE=Vector3(0.46,1.96,3.60)

func cylinder(parent: Node3D, at: Vector3, radius: float, length: float, color: Color) -> MeshInstance3D:
 var pipe:=CylinderMesh.new()
 pipe.top_radius=radius
 pipe.bottom_radius=radius
 pipe.height=length
 pipe.radial_segments=16
 var mesh:=MeshInstance3D.new()
 mesh.mesh=pipe
 mesh.material_override=Art.matte(color)
 parent.add_child(mesh)
 mesh.position=at
 return mesh

func fixture(parent: Node3D, at: Vector3, color: Color, reach: float, energy: float) -> void:
 Art.block(parent,at,Vector3(0.96,0.12,0.24),DARK)
 Art.marker(parent,at+Vector3.DOWN*0.065,Vector3(0.84,0.032,0.15),color)
 var light:=OmniLight3D.new()
 light.omni_range=reach
 light.light_energy=energy
 light.light_color=color
 parent.add_child(light)
 light.position=at+Vector3.DOWN*0.23

func portal(at: Vector3, toward: Vector3, corridor_length: float) -> void:
 # Clearance between the portal cheeks is the existing 3.4 m corridor.
 var frame:=Node3D.new()
 add_child(frame)
 frame.position=at
 frame.rotation.y=atan2(toward.x,toward.z)
 for x in [-1.76,1.76]:
  Art.block(frame,Vector3(x,1.26,0),Vector3(0.12,2.52,0.84),STEEL)
  Art.block(frame,Vector3(x,0.22,-0.45),Vector3(0.17,0.44,0.15),ZINC)
 Art.block(frame,Vector3(0,2.74,0),Vector3(3.63,0.46,0.98),STEEL)
 Art.block(frame,Vector3(0,2.72,-0.51),Vector3(3.50,0.17,0.04),ZINC)
 for x in [-1.40,1.40]:
  var rail:=cylinder(frame,Vector3(x,2.90,corridor_length*0.42),0.13,corridor_length,OXIDE)
  rail.rotation.x=PI*0.5
  for z in [0.0,corridor_length*0.78]:
   cylinder(frame,Vector3(x,2.90,z),0.17,0.12,DARK).rotation.x=PI*0.5
 fixture(frame,Vector3(0,2.48,0),WHITE,5.7,1.16)

func floor_track(from: Vector3, to: Vector3, color: Color, width: float) -> void:
 var along:=to-from
 var track:=Art.block(self,(from+to)*0.5+Vector3.UP*0.013,Vector3(width,0.009,along.length()),color)
 track.rotation.y=atan2(along.x,along.z)

func chamber(half: Vector2, height: float, incoming: Vector3) -> void:
 var entry:=incoming*((half.x if absf(incoming.x)>0.5 else half.y)-0.24)
 portal(entry,-incoming,1.1)
 # Wide bay and the low inspection walk share both ends of one grounded screen.
 floor_track(Vector3(-3.48,0,-2.7),Vector3(-3.48,0,3.3),ZINC,0.15)
 floor_track(Vector3(-2.40,0,-2.55),Vector3(-2.40,0,2.20),STRIPE,0.095)
 floor_track(Vector3(3.33,0,-half.y+1.0),Vector3(3.33,0,half.y-1.0),ZINC,0.115)
 Art.block(self,Vector3(-3.36,2.45,-0.35),Vector3(1.56,0.24,4.12),STEEL)
 for z in [-2.26,-0.35,1.56]:
  Art.block(self,Vector3(-3.37,2.47,z),Vector3(1.62,0.29,0.10),ZINC)
 fixture(self,Vector3(-3.39,2.30,1.51),WHITE,3.5,1.18)
 fixture(self,Vector3(-3.39,2.30,-2.21),WHITE,3.4,0.95)
 fixture(self,Vector3(2.8,3.26,0),WHITE,7.2,1.45)
 Art.block(self,Vector3(-2.72,3.27,-0.35),Vector3(1.10,0.10,3.10),DARK)
 # Three busbars climb from ceramic collars into the existing conduit level.
 for z in [-1.41,-0.52,0.37]:
  cylinder(self,Vector3(-2.65,(1.88+height-0.55)*0.5,z),0.107,height-2.43,OXIDE)
  for y in [2.06,2.20,2.34]:
   cylinder(self,Vector3(-2.65,y,z),0.19,0.075,DARK if y==2.06 else ZINC)
 for x in [-2.95,-2.49]:
  for z in [-1.52,-0.56,0.40]:
   Art.block(self,Vector3(x,1.15,z),Vector3(0.035,1.33,0.81),STEEL)
   Art.block(self,Vector3(x,1.71,z),Vector3(0.043,0.13,0.58),ZINC)
   for y in [0.61,0.72,0.83,0.94]:
    Art.block(self,Vector3(x+signf(x+2.72)*0.025,y,z),Vector3(0.037,0.029,0.55),DARK)
  Art.marker(self,Vector3(x,1.52,0.49),Vector3(0.041,0.065,0.068),AMBER)
 for z in [-2.16,1.46]:
  Art.block(self,Vector3(-2.72,0.94,z),Vector3(0.51,1.90,0.045),STEEL)
  for y in [0.28,0.48,0.68]:
   Art.block(self,Vector3(-2.72,y,z+signf(z)*0.025),Vector3(0.39,0.08,0.018),STRIPE)
