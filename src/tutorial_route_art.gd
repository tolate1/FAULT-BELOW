extends Node3D

const WallPanel=preload("res://assets/tutorial/supply/models/WallPanel.glb")
const CeilingFixture=preload("res://assets/tutorial/supply/models/CeilingFixture.glb")

func line_walls(panel_count: int) -> void:
 for side in [-1,1]:
  for i in range(panel_count):
   var panel:=WallPanel.instantiate() as Node3D
   add_child(panel)
   panel.position=Vector3(side*3.24,0,(i-(panel_count-1)*0.5)*2.45)
   panel.rotation.y=-side*PI/2

func light_bay(at: Vector3,tint: Color) -> void:
 var fixture:=CeilingFixture.instantiate() as Node3D
 add_child(fixture)
 fixture.position=Vector3(at.x,3.65,at.z)
 var lamp:=OmniLight3D.new()
 add_child(lamp)
 lamp.position=Vector3(at.x,3.24,at.z)
 lamp.light_color=tint
 lamp.light_energy=1.2
 lamp.omni_range=5.0

func part(at: Vector3,dimensions: Vector3,color: Color,glows: bool=false) -> MeshInstance3D:
 var surface:=StandardMaterial3D.new()
 surface.albedo_color=color
 surface.roughness=0.86
 if glows:
  surface.emission_enabled=true
  surface.emission=color
  surface.emission_energy_multiplier=0.48
 var box:=BoxMesh.new()
 box.size=dimensions
 box.material=surface
 var mesh:=MeshInstance3D.new()
 mesh.mesh=box
 add_child(mesh)
 mesh.position=at
 return mesh

func shooting_range() -> void:
 line_walls(4)
 light_bay(Vector3(0,0,2.1),Color(1.0,0.87,0.68))
 light_bay(Vector3(1.5,0,-2.5),Color(1.0,0.76,0.48))
 var rubber:=Color(0.13,0.16,0.17)
 var orange:=Color(0.92,0.45,0.17)
 # The backstop sits behind the original hit target and to the right of the aisle.
 var backstop:=part(Vector3(1.5,1.34,-3.15),Vector3(1.56,2.67,0.18),rubber)
 backstop.create_trimesh_collision()
 for side in [-1,1]:
  part(Vector3(1.5+side*0.73,1.34,-3.04),Vector3(0.08,2.6,0.04),orange,true)
 for i in range(5):
  part(Vector3(0,0.009,-1.62+i*0.68),Vector3(0.94,0.012,0.09),orange)

func research_entry() -> void:
 line_walls(2)
 light_bay(Vector3(1.25,0,-0.75),Color(0.62,0.8,1.0))
 var housing:=Color(0.12,0.19,0.25)
 var blue:=Color(0.27,0.66,0.96)
 # This screen sits behind the original research console.
 var cabinet:=part(Vector3(1.75,1.49,-3.07),Vector3(2.46,2.97,0.14),housing)
 cabinet.create_trimesh_collision()
 part(Vector3(1.75,2.0,-2.98),Vector3(2.18,1.43,0.06),blue)
 part(Vector3(1.75,2.0,-2.94),Vector3(2.02,1.27,0.04),housing)
 for i in range(1,5):
  part(Vector3(1.75,1.4+i*0.24,-2.91),Vector3(1.96,0.014,0.012),Color(0.23,0.39,0.49))
 for i in range(1,8):
  part(Vector3(0.79+i*0.24,2.0,-2.91),Vector3(0.014,1.21,0.012),Color(0.23,0.39,0.49))
 part(Vector3(1.65,2.10,-2.89),Vector3(1.20,0.20,0.024),blue,true)
 part(Vector3(2.29,2.10,-2.89),Vector3(0.35,0.09,0.024),blue,true)
 var grip:=part(Vector3(1.43,1.86,-2.89),Vector3(0.17,0.36,0.024),blue,true)
 grip.rotation.z=-0.24

func finish_research_console(console: Node3D) -> void:
 var face:=part(Vector3(0,0.30,0.408),Vector3(1.10,0.40,0.024),Color(0.11,0.20,0.25))
 face.reparent(console,false)
 var indicator:=part(Vector3(0,0.30,0.426),Vector3(0.88,0.044,0.014),Color(0.32,0.81,1.0),true)
 indicator.reparent(console,false)
