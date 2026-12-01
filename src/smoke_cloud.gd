extends Node3D
var life: float=7.0
var radius: float=3.0
var initial_life: float
var clouds: Array[MeshInstance3D]=[]
var material: StandardMaterial3D
func _ready() -> void:
 add_to_group("smoke_cloud")
 initial_life=life
 material=StandardMaterial3D.new()
 material.albedo_color=Color(0.32,0.38,0.39,0.26)
 material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 material.cull_mode=BaseMaterial3D.CULL_DISABLED
 # Layered graybox volumes break up the single hard sphere silhouette.
 for offset in [Vector3.ZERO,Vector3(-1,0.3,0.5),Vector3(1,0.4,-0.5),Vector3(0,0.8,0.8),Vector3(0,0.3,-1)]:
  var mesh:=MeshInstance3D.new()
  var shape:=SphereMesh.new()
  shape.radius=radius*0.68
  shape.height=shape.radius*2.0
  mesh.mesh=shape
  mesh.material_override=material
  mesh.position=offset*radius/3.0
  add_child(mesh)
  clouds.append(mesh)
func blocks(a: Vector3,b: Vector3) -> bool:
 if life<=0:
  return false
 var ab:=b-a
 var t:=clampf((global_position-a).dot(ab)/maxf(0.00001,ab.length_squared()),0,1)
 return (a+ab*t).distance_to(global_position)<radius
func _physics_process(delta: float) -> void:
 life-=delta
 var age:=initial_life-life
 var alpha:=0.26*clampf(minf(age/0.35,life/0.65),0,1)
 material.albedo_color.a=alpha
 if life<=0:
  queue_free()
