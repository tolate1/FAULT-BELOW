extends RefCounted
## The moving interlock is authored directly in the left leaf in this revision.
static func attach_seal(airlock: Node3D) -> void:
	var frame := airlock.find_child("Airlock_Frame", true, false) as MeshInstance3D
	var left := airlock.find_child("Airlock_Left_door", true, false) as MeshInstance3D
	var right := airlock.find_child("Airlock_Right_door", true, false) as MeshInstance3D
	assert(frame != null and left != null and right != null, "Missing authored airlock components")
	assert(frame.mesh != null and left.mesh != null and right.mesh != null, "Unimported airlock meshes")
