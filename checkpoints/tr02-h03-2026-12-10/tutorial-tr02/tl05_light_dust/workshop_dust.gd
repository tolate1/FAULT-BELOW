extends Node3D
## Workshop: strictly convex clear air pocket. No world fog, extra lights,
## physical objects, per-particle ray queries or particles attached to player.
@export var enabled := true
const AIR := AABB(Vector3(-.53,1.88,-13.54),Vector3(1.34,1.66,2.89))
var lamp:SpotLight3D
var batch:MultiMeshInstance3D
var field:ShaderMaterial

static func mount(host:Node3D, source:SpotLight3D, shader:Shader) -> Node3D:
 var fx := new()
 fx.name="WorkshopBeamDust"
 fx.lamp=source
 host.add_child(fx)
 fx.build(shader)
 return fx

func build(shader:Shader) -> void:
 var quad:=QuadMesh.new()
 quad.size=Vector2(2.,2.)
 field=ShaderMaterial.new()
 field.shader=shader
 var mesh:=MultiMesh.new()
 mesh.transform_format=MultiMesh.TRANSFORM_3D
 mesh.use_custom_data=true
 mesh.mesh=quad
 mesh.instance_count=48
 mesh.custom_aabb=AIR
 var rng:=RandomNumberGenerator.new()
 rng.seed=708148
 for i in mesh.instance_count:
  var uvw:=Vector3(rng.randf(),rng.randf(),rng.randf())
  var center:=AIR.position+Vector3.ONE*.045+uvw*(AIR.size-Vector3.ONE*.090)
  mesh.set_instance_transform(i,Transform3D(Basis.IDENTITY,center))
  mesh.set_instance_custom_data(i,Color(rng.randf(),rng.randf(),rng.randf(),rng.randf()))
 batch=MultiMeshInstance3D.new()
 batch.multimesh=mesh
 batch.material_override=field
 batch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 batch.visible=false
 add_child(batch)
 advance()

func _process(_dt:float) -> void:
 advance()

func advance() -> void:
 if not is_instance_valid(lamp) or batch==null:return
 var pos:=lamp.global_position
 batch.visible=enabled and lamp.is_visible_in_tree() and lamp.light_energy>0. and AIR.has_point(pos)
 if not batch.visible:return
 field.set_shader_parameter("lamp_position",pos)
 field.set_shader_parameter("lamp_forward",-lamp.global_basis.z.normalized())
