extends Node
## Restores the existing F beam on the damaged corridor's large receiver meshes.
## The native light stays active for imported props and all other rooms.

const PIT_SOURCE := "res://materials/pit_lite.gdshader"
const PIT_RECEIVER := preload("res://materials/lesson_flashlight_pit.gdshader")

var _lamp: SpotLight3D
var _receivers: Array[ShaderMaterial] = []
var _material_cache: Dictionary = {}
var _last_enabled := false
var _last_position := Vector3.INF
var _last_direction := Vector3.ZERO

func prepare(world: Node3D, player: Node3D) -> void:
	if is_instance_valid(_lamp):
		return
	_lamp = player.get("lamp") as SpotLight3D
	if _lamp == null:
		push_warning("TR02 flashlight receiver: player lamp unavailable")
		set_process(false)
		return
	for node in world.find_children("*", "MeshInstance3D", true, false):
		var view := node as MeshInstance3D
		if view.mesh == null:
			continue
		if _is_pit_material(view.material_override):
			view.material_override = _adapt(view.material_override as ShaderMaterial)
			continue
		for i in view.mesh.get_surface_count():
			var active := view.get_active_material(i)
			if _is_pit_material(active):
				view.set_surface_override_material(i, _adapt(active as ShaderMaterial))
	print("LESSON_FLASH_RECEIVERS ", _receivers.size())
	set_process(not _receivers.is_empty())
	advance()

func _is_pit_material(mat: Material) -> bool:
	return mat is ShaderMaterial and mat.shader != null and mat.shader.resource_path == PIT_SOURCE

func _adapt(source: ShaderMaterial) -> ShaderMaterial:
	var key := source.get_instance_id()
	if _material_cache.has(key):
		return _material_cache[key] as ShaderMaterial
	var adjusted := ShaderMaterial.new()
	adjusted.render_priority = source.render_priority
	adjusted.shader = PIT_RECEIVER
	for uniform_spec in source.shader.get_shader_uniform_list():
		var uniform_name := StringName(uniform_spec["name"])
		var value = source.get_shader_parameter(uniform_name)
		if value != null:
			adjusted.set_shader_parameter(uniform_name, value)
	_material_cache[key] = adjusted
	_receivers.append(adjusted)
	return adjusted

func _process(_dt: float) -> void:
	advance()

func advance() -> void:
	if not is_instance_valid(_lamp):
		return
	var origin := _lamp.global_position
	# Use the actual lamp rather than a separate input action. No illumination if F
	# is off, the player is before/after this corridor, or the light is hidden.
	var active := _lamp.is_visible_in_tree() and origin.z > -2.73 and origin.z < 3.53 and absf(origin.x) < 1.6
	if active != _last_enabled:
		for receiver in _receivers:
			receiver.set_shader_parameter("lesson_torch_enabled", active)
		_last_enabled = active
	if not active:
		return
	var heading := -_lamp.global_basis.z.normalized()
	if origin.is_equal_approx(_last_position) and heading.is_equal_approx(_last_direction):
		return
	_last_position = origin
	_last_direction = heading
	for receiver in _receivers:
		receiver.set_shader_parameter("lesson_torch_position", origin)
		receiver.set_shader_parameter("lesson_torch_forward", heading)
