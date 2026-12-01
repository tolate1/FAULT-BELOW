extends StaticBody3D
const Fortune = preload("res://src/fortune.gd")
const COLORS = [Color(0.25,0.55,0.8),Color(0.65,0.15,0.19),Color(0.7,0.55,0.19),Color(0.2,0.6,0.3),Color(0.3,0.33,0.35),Color(0.65,0.32,0.8),Color(0.2,0.6,0.65),Color(0.56,0.62,0.59)]
var rotor: Node3D
var label: Label3D
var wheel_mesh: MeshInstance3D
var from_angle: float=0.0
var to_angle: float=0.0
var display_weights: Array[float]=[]
var separators: MeshInstance3D
var sector_labels: Node3D
const SHORT_NAMES=["RARE","CURSE","80 CR","25 HP","EMPTY","200","CLEANSE","CARD"]
func block(parent: Node3D,pos: Vector3,size: Vector3,color: Color) -> void:
 var m := MeshInstance3D.new()
 var cube := BoxMesh.new()
 cube.size=size
 m.mesh=cube
 var mat := StandardMaterial3D.new()
 mat.albedo_color=color
 m.material_override=mat
 parent.add_child(m)
 m.position=pos
func _ready() -> void:
 var shape := BoxShape3D.new()
 shape.size=Vector3(2.6,3.2,0.7)
 var collision := CollisionShape3D.new()
 collision.shape=shape
 collision.position.y=1.6
 add_child(collision)
 var steel := Color(0.26,0.31,0.32)
 for x in [-1.25,1.25]:
  block(self,Vector3(x,1.6,0),Vector3(0.13,3.2,0.6),steel)
 for y in [0.12,3.05]:
  block(self,Vector3(0,y,0),Vector3(2.6,0.2,0.6),steel)
 for x in [-0.8,-0.4,0.0,0.4,0.8]:
  block(self,Vector3(x,2.83,0.25),Vector3(0.045,0.35,0.05),steel)
 rotor=Node3D.new()
 add_child(rotor)
 rotor.position=Vector3(0,1.6,0.31)
 wheel_mesh=MeshInstance3D.new()
 rotor.add_child(wheel_mesh)
 separators=MeshInstance3D.new()
 rotor.add_child(separators)
 sector_labels=Node3D.new()
 rotor.add_child(sector_labels)
 # Pointer at 12 o'clock, fixed in world space.
 block(self,Vector3(0,2.69,0.4),Vector3(0.12,0.3,0.12),Color(1,0.9,0.45))
 label=Label3D.new()
 label.position.y=3.45
 label.font_size=30
 label.pixel_size=0.004
 label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
 add_child(label)
func rebuild(model: Fortune) -> void:
 display_weights.assign(model.weights)
 for child in sector_labels.get_children():
  sector_labels.remove_child(child)
  child.queue_free()
 var mesh := ImmediateMesh.new()
 var mat := StandardMaterial3D.new()
 mat.vertex_color_use_as_albedo=true
 mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 mat.cull_mode=BaseMaterial3D.CULL_DISABLED
 mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES,mat)
 var total := model.total_weight()
 var angle := 0.0
 for i in range(display_weights.size()):
  var width := TAU*display_weights[i]/total
  var steps := maxi(2,ceili(width*24.0))
  var color: Color=Color(0.38,0.42,0.43) if model.hidden else COLORS[i]
  for j in range(steps):
   var a := angle+width*j/steps
   var b := angle+width*(j+1)/steps
   mesh.surface_set_color(color)
   mesh.surface_add_vertex(Vector3.ZERO)
   mesh.surface_set_color(color)
   mesh.surface_add_vertex(Vector3(sin(a)*1.02,cos(a)*1.02,0))
   mesh.surface_set_color(color)
   mesh.surface_add_vertex(Vector3(sin(b)*1.02,cos(b)*1.02,0))
  angle+=width
 mesh.surface_end()
 wheel_mesh.mesh=mesh
 var borders:=ImmediateMesh.new()
 var border_material:=StandardMaterial3D.new()
 border_material.albedo_color=Color(0.10,0.15,0.16)
 border_material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 border_material.cull_mode=BaseMaterial3D.CULL_DISABLED
 borders.surface_begin(Mesh.PRIMITIVE_TRIANGLES,border_material)
 angle=0.0
 for i in range(display_weights.size()):
  var width:=TAU*display_weights[i]/total
  var left:=Vector3(sin(angle-0.007)*1.02,cos(angle-0.007)*1.02,0.012)
  var right:=Vector3(sin(angle+0.007)*1.02,cos(angle+0.007)*1.02,0.012)
  borders.surface_add_vertex(Vector3(0,0,0.012))
  borders.surface_add_vertex(left)
  borders.surface_add_vertex(right)
  var mid:=angle+width*0.5
  if width>=0.25:
   var sign:=Label3D.new()
   sign.text="?" if model.hidden else SHORT_NAMES[i]
   sign.font_size=22
   sign.pixel_size=0.003
   sign.outline_size=4
   sign.position=Vector3(sin(mid)*0.68,cos(mid)*0.68,0.024)
   sign.rotation.z=-mid
   sector_labels.add_child(sign)
  angle+=width
 borders.surface_end()
 separators.mesh=borders
func start_animation(model: Fortune) -> void:
 rebuild(model)
 from_angle=rotor.rotation.z
 # Positive Z rotation moves the clockwise sector center to top.
 to_angle=from_angle+TAU*4.0+fposmod(model.center_angle(model.pending)-from_angle,TAU)
func update(model: Fortune) -> void:
 if model.pending>=0:
  var progress := 1.0-model.remaining/Fortune.DURATION
  rotor.rotation.z=lerpf(from_angle,to_angle,1.0-pow(1.0-progress,3.0))
  label.text="SPINNING"
 else:
  label.text="%s WHEEL / %d of %d\n%s" % ["HIDDEN" if model.hidden else "FORTUNE",model.spins,Fortune.MAX_SPINS,model.last]
func finish_animation() -> void:
 rotor.rotation.z=to_angle
