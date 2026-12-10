extends RefCounted

const JAMB_MATERIAL = preload("res://r27_vent_jamb/material.gd")
const CENTER := Vector3(-.311,2.26,-9.88)
const SIZE := Vector3(.096,2.12,.263)

static func mount(owner: Node3D, first: int, last: int) -> void:
	var target: MeshInstance3D
	for i in range(first,last):
		var current := owner.get_child(i) as MeshInstance3D
		if current==null or not current.mesh is BoxMesh or not current.position.is_equal_approx(CENTER): continue
		var box := current.mesh as BoxMesh
		var old := current.material_override as ShaderMaterial
		if not box.size.is_equal_approx(SIZE) or old==null or old.shader.resource_path!="res://materials/enamel.gdshader": continue
		if target!=null:
			push_error("R27 unexpected second jamb match")
			return
		target=current
	if target==null:
		push_error("R27 missing original right jamb")
		return
	JAMB_MATERIAL.mount(target)
