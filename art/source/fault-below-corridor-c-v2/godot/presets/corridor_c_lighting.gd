extends RefCounted
## Corridor C v2, from the approved demo; no game-scene dependencies.
## At each fixture, pass the grid cell node and its slot index.
## 0 = straight section (muted green), 1 = bend (cool cyan).
const HEIGHT := 3.0

static func add_lights(tile: Node3D, fixture_index: int) -> void:
	var is_turn := fixture_index % 2 == 1
	var tint := Color(0.62, 0.91, 1.0) if is_turn else Color(0.86, 0.95, 0.77)
	var key := SpotLight3D.new()
	key.name = "LightPool"
	key.position = Vector3(0.04, HEIGHT - 0.245, 0.03)
	key.rotation.x = -PI / 2.0
	key.light_color = tint
	key.light_energy = 3.15 if is_turn else 2.60
	key.spot_range = 5.2 if is_turn else 4.35
	key.spot_attenuation = 1.45
	key.spot_angle = 72.0
	key.spot_angle_attenuation = 0.85
	key.shadow_enabled = true
	key.add_to_group("corridor_light_pools")
	tile.add_child(key)
	_return_light(tile, "FixtureSpill", Vector3(0.09, HEIGHT - 0.30, 0.0), tint, 0.53, 2.4)
	var wall_side := Vector3(0.53, 1.22, 1.32) if is_turn else Vector3(1.34, 1.22, -0.41)
	var return_tint := Color(0.51, 0.68, 0.67) if is_turn else Color(0.62, 0.65, 0.49)
	_return_light(tile, "WallReturn", wall_side, return_tint, 0.56 if is_turn else 0.34, 2.8)

static func _return_light(tile: Node3D, label: String, local_pos: Vector3, color: Color, energy: float, light_range: float) -> void:
	var light := OmniLight3D.new()
	light.name = label
	light.position = local_pos
	light.light_color = color
	light.light_energy = energy
	light.omni_range = light_range
	light.omni_attenuation = 2.25
	light.shadow_enabled = true
	light.omni_shadow_mode = OmniLight3D.SHADOW_DUAL_PARABOLOID
	tile.add_child(light)

static func apply_lens(fixture: Node3D, is_turn: bool) -> void:
	for node in fixture.find_children("*", "MeshInstance3D", true, false):
		var mesh_instance := node as MeshInstance3D
		for i in range(mesh_instance.mesh.get_surface_count()):
			var mat := mesh_instance.get_active_material(i) as StandardMaterial3D
			if mat != null and mat.emission_enabled:
				var lens := mat.duplicate() as StandardMaterial3D
				lens.emission_energy_multiplier = 3.5 if is_turn else 2.8
				mesh_instance.set_surface_override_material(i, lens)
