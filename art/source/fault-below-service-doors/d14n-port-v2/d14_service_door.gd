extends Node3D
## Visual and collision module, origin at finished floor and jamb center.
## Opening is +90° about local Y (away from front +Z). The caller owns prompts and checks the swing area.
@export_range(0.0, 100.0, 1.0) var opening_degrees := 0.0:
	set(value):
		opening_degrees = clampf(value, 0.0, 100.0)
		if is_instance_valid(hinge):
			hinge.rotation_degrees.y = opening_degrees
@onready var hinge := find_child("LeafPivot", true, false) as Node3D

func _ready() -> void:
	assert(hinge != null)
	var leaf := AnimatableBody3D.new()
	leaf.name = "LeafCollision"
	leaf.sync_to_physics = false
	hinge.add_child(leaf)
	_box(leaf, Vector3(.952, 2.090, .063), Vector3(.491, 1.073, -.0735))
	var jamb := StaticBody3D.new()
	jamb.name = "FixedCollision"
	add_child(jamb)
	for side in [-1, 1]:
		_box(jamb, Vector3(.067, 2.155, .160), Vector3(.5405 * side, 1.0775, 0))
	_box(jamb, Vector3(1.148, .066, .160), Vector3(0, 2.185, 0))
	# Keep the visual threshold, not a blocking lip for player or NPC capsules.
	hinge.rotation_degrees.y = opening_degrees
	for node in find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		for i in mi.mesh.get_surface_count():
			var base := mi.get_active_material(i) as StandardMaterial3D
			if base != null:
				var m := base.duplicate() as StandardMaterial3D
				m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
				m.metallic_specular = 0.0
				m.metallic = 0.0
				m.roughness = 1.0
				m.normal_enabled = false
				mi.set_surface_override_material(i, m)

func _box(body: PhysicsBody3D, size: Vector3, pos: Vector3) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	var collider := CollisionShape3D.new()
	collider.shape = shape
	collider.position = pos
	body.add_child(collider)
