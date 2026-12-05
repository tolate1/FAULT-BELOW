extends SceneTree
var fails := 0
func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		fails += 1

func ray(x: float, y: float) -> Dictionary:
	return root.world_3d.direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x,y,1.3),Vector3(x,y,-1.3)))

func capsule_motion() -> float:
	var body := CapsuleShape3D.new()
	body.radius = 0.32
	body.height = 1.8
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = body
	query.transform.origin = Vector3(0, 0.95, 1.30)
	query.motion = Vector3(0, 0, -2.60)
	return root.world_3d.direct_space_state.cast_motion(query)[0]

func _run() -> void:
	var door := (load("res://d14-service-door-v2/d14_service_door.tscn") as PackedScene).instantiate()
	root.add_child(door)
	await physics_frame
	await physics_frame
	check(door.hinge.name == &"LeafPivot" and absf(door.hinge.position.x + .492)<.002, "Imported hinge axis and pivot")
	var nodes := door.find_children("*","MeshInstance3D",true,false)
	check(nodes.size() == 2, "Two imported meshes: fixed frame and leaf")
	var surfaces := 0
	var textured := 0
	var valid := 0
	for n in nodes:
		for i in n.mesh.get_surface_count():
			var mat := n.get_active_material(i) as StandardMaterial3D
			surfaces += 1
			if mat.albedo_texture:
				textured += 1
			if not mat.normal_enabled and mat.specular_mode == BaseMaterial3D.SPECULAR_DISABLED:
				valid += 1
	check(valid == surfaces and textured >= 4, "Matte import, texture links and normals off")
	var closed := ray(0.0, 1.0)
	check(not closed.is_empty() and closed.collider.name == &"LeafCollision", "Closed leaf blocks passage")
	check(capsule_motion() < .9, "Closed leaf blocks standard player capsule")
	check(not ray(.53,1.0).is_empty() and not ray(0,2.184).is_empty(), "Jamb and head fixed")
	door.opening_degrees = 94.0
	await physics_frame
	await physics_frame
	check(ray(0.0,1.0).is_empty() and ray(.33,1.0).is_empty(), "Open leaf clears passage")
	check(capsule_motion() > .99, "Open doorway clears standard player capsule")
	check(not ray(.53,1.0).is_empty() and not ray(0,2.184).is_empty(), "Frame stays fixed")
	door.opening_degrees = 0
	await physics_frame
	await physics_frame
	check(not ray(0.0,1.0).is_empty(), "Closed again restores collider")
	print("Failures: ",fails)
	for n in nodes:
		for i in n.mesh.get_surface_count():
			n.set_surface_override_material(i, null)
	door.queue_free()
	await process_frame
	await process_frame
	quit(fails)
