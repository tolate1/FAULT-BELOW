extends Node3D
var life: float=7.0
var radius: float=3.0
func _ready() -> void:
 add_to_group("smoke_cloud")
 var mesh:=MeshInstance3D.new()
 var shape:=SphereMesh.new()
 shape.radius=radius
 shape.height=radius*2.0
 mesh.mesh=shape
 var mat:=StandardMaterial3D.new()
 mat.albedo_color=Color(0.37,0.42,0.43,0.45)
 mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 mat.cull_mode=BaseMaterial3D.CULL_DISABLED
 mesh.material_override=mat
 add_child(mesh)
func blocks(a: Vector3,b: Vector3) -> bool:
 var ab:=b-a
 var t:=clampf((global_position-a).dot(ab)/maxf(0.00001,ab.length_squared()),0,1)
 return (a+ab*t).distance_to(global_position)<radius
func _physics_process(delta: float) -> void:
 life-=delta
 if life<=0:
  queue_free()
