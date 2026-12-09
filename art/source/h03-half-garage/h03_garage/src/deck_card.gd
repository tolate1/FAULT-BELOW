extends Node3D

@export var card_id: String = "vampirism"
const MASTER=preload("res://h03_garage/assets/H02-Master-Card.glb")
const SHAPE_PATH: String="res://h03_garage/assets/face-geometry.bytes"
const RELIEF_METRES: float=.00030

func _ready() -> void:
 var instance:=MASTER.instantiate() as Node3D
 instance.name="CardBody"
 add_child(instance)
 if card_id=="vampirism":
  # The approved master already has its exact hand-tuned bat relief.
  set_meta("relief_mm",.36)
  return
 var face:=instance.find_child("CardFace",true,false) as MeshInstance3D
 var f:=FileAccess.open(SHAPE_PATH,FileAccess.READ)
 var heights:=FileAccess.get_file_as_bytes("res://h03_garage/assets/heights/"+card_id+".bytes")
 var face_texture:=load("res://h03_garage/assets/front/"+card_id+".webp") as Texture2D
 if f==null or face_texture==null or face==null:
  push_error("Missing card art: "+card_id)
  return
 var n:=f.get_32()
 var n_indices:=f.get_32()
 if heights.size()!=n:
  push_error("Invalid card relief: "+card_id)
  return
 var v:=PackedVector3Array()
 var norms:=PackedVector3Array()
 var uv:=PackedVector2Array()
 var tri:=PackedInt32Array()
 var peak:=0
 for i in range(n):
  var x:=f.get_float()
  var y:=f.get_float()
  var z:=f.get_float()
  var sample:int=heights[i]
  peak=maxi(peak,sample)
  v.append(Vector3(x,y,z+float(sample)/255.0*RELIEF_METRES))
  norms.append(Vector3.ZERO)
 for i in range(n):
  uv.append(Vector2(f.get_float(),f.get_float()))
 for i in range(n_indices):
  tri.append(f.get_32())
 for i in range(0,n_indices,3):
  var a:=tri[i]
  var b:=tri[i+1]
  var c:=tri[i+2]
  var normal:Vector3=(v[c]-v[a]).cross(v[b]-v[a])
  norms[a]+=normal
  norms[b]+=normal
  norms[c]+=normal
 for i in range(n):
  norms[i]=norms[i].normalized()
 var arrays: Array=[]
 arrays.resize(Mesh.ARRAY_MAX)
 arrays[Mesh.ARRAY_VERTEX]=v
 arrays[Mesh.ARRAY_NORMAL]=norms
 arrays[Mesh.ARRAY_TEX_UV]=uv
 arrays[Mesh.ARRAY_INDEX]=tri
 var mesh:=ArrayMesh.new()
 mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
 var mat:=StandardMaterial3D.new()
 mat.albedo_texture=face_texture
 mat.roughness=.93
 mat.specular_mode=BaseMaterial3D.SPECULAR_DISABLED
 mesh.surface_set_material(0,mat)
 face.mesh=mesh
 set_meta("relief_mm",float(peak)/255.0*RELIEF_METRES*1000.0)
