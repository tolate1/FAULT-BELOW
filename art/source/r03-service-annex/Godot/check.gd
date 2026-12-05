extends SceneTree
func _initialize() -> void:
 call_deferred("_run")
func _run() -> void:
 var pack := load("res://R03_Annex.tscn") as PackedScene
 if pack == null:
  push_error("scene import failed")
  quit(2)
  return
 var scene := pack.instantiate() as Node3D
 root.add_child(scene)
 await physics_frame
 await physics_frame
 var st := scene.get_world_3d().direct_space_state
 var shape := CapsuleShape3D.new()
 shape.height=1.78
 shape.radius=.32
 var q := PhysicsShapeQueryParameters3D.new()
 q.shape=shape
 q.collision_mask=1
 var steps := 0
 for i in range(0,123):
  var z := 8.10 - .102 * i
  q.transform = Transform3D(Basis.IDENTITY,Vector3(0,.907,z))
  if not st.intersect_shape(q,1).is_empty():
   push_error("Route has obstacle at z "+str(z))
   quit(3)
   return
  var ray := PhysicsRayQueryParameters3D.create(Vector3(0,.44,z),Vector3(0,-.45,z),1)
  if st.intersect_ray(ray).is_empty():
   push_error("Missing floor at z "+str(z))
   quit(4)
   return
  steps += 1
 for pos in [Vector3(1.78,.65,5.8),Vector3(-1.78,.65,5.8),Vector3(1.62,.65,-5.54),Vector3(-2.46,.69,-5.80),Vector3(3.02,.25,-5.53),Vector3(0,.75,-5.45)]:
  q.transform = Transform3D(Basis.IDENTITY,pos)
  if st.intersect_shape(q,1).is_empty():
   push_error("Missing expected obstacle: "+str(pos))
   quit(5)
   return
 var count := 0
 var ao_count := 0
 for mi in scene.find_children("*","MeshInstance3D",true,false):
  for index in mi.mesh.get_surface_count():
   var m := mi.mesh.surface_get_material(index) as StandardMaterial3D
   var ar :Array= mi.mesh.surface_get_arrays(index)
   if m==null or not m.normal_texture or ar[Mesh.ARRAY_TANGENT].is_empty() or ar[Mesh.ARRAY_TEX_UV].is_empty():
    push_error("Missing normal, tangent, or UV")
    quit(6)
    return
   if m.ao_texture:ao_count += 1
   count += 1
 if count != ao_count:
  push_error("Missing AO: "+str(ao_count)+"/"+str(count))
  quit(7)
  return
 print("PASS R03 Godot ",Engine.get_version_info().string,": ",steps," capsule + floor samples, 6 expected obstacle probes; ",count," material surfaces with normal, AO, UV and tangents")
 quit()
