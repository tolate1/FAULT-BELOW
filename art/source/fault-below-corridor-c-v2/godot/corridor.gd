extends Node3D
## Edit grid cells and fixture positions on the corridor node in preview.tscn.
## A tile has local axes +X right, -Z forward and a walkable surface at Y=0.

const STEP := 3.2
const HEIGHT := 3.0
const WALL_DEPTH := 0.16
const FLOOR_DEPTH := 0.20
const CEILING_DEPTH := 0.16
const ASSET_DIR := "res://assets/"
const MODULES := ["floor_a", "floor_b", "wall_a", "wall_b", "ceiling", "lamp"]

@export var cells: Array[Vector2i] = []
@export var lamps: Array[Vector2i] = []
@export var preview_lights := true
var missing_assets: Array[String] = []
var _scenes: Dictionary = {}
var _material_cache: Dictionary = {}

func _ready() -> void:
	for key: String in MODULES:
		var file := ASSET_DIR + key + ".glb"
		if ResourceLoader.exists(file):
			var scene := load(file) as PackedScene
			if scene != null:
				_scenes[key] = scene
				continue
		missing_assets.append(key)
	if not missing_assets.is_empty():
		push_warning("Some corridor meshes have not been imported; debug boxes only: %s" % str(missing_assets))
	var grid: Dictionary = {}
	for cell in cells:
		grid[cell] = true
	var light_slots: Dictionary = {}
	for cell in lamps:
		light_slots[cell] = true
	var offsets: Array[Vector2i] = [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]
	for cell: Vector2i in grid:
		var tile := Node3D.new()
		tile.name = "Tile_%d_%d" % [cell.x, cell.y]
		add_child(tile)
		tile.position = Vector3(cell.x * STEP, 0.0, cell.y * STEP)
		var pattern := posmod(cell.x + cell.y, 2)
		_place(tile, "floor_a" if pattern == 0 else "floor_b", Vector3.ZERO, 0.0, Vector3(STEP, FLOOR_DEPTH, STEP), Vector3(0, -FLOOR_DEPTH / 2.0, 0))
		_place(tile, "ceiling", Vector3(0, HEIGHT, 0), 0.0, Vector3(STEP, CEILING_DEPTH, STEP), Vector3(0, CEILING_DEPTH / 2.0, 0))
		for i in range(offsets.size()):
			var side := offsets[i]
			if grid.has(cell + side):
				continue
			var pos := Vector3(side.x, 0.0, side.y) * STEP / 2.0
			var yaw := -i * PI / 2.0
			var wall := _place(tile, "wall_a" if posmod(pattern + i, 2) == 0 else "wall_b",
				pos, yaw, Vector3(STEP, HEIGHT, WALL_DEPTH), Vector3(0, HEIGHT / 2.0, -WALL_DEPTH / 2.0))
			wall.name = "Wall_%d_%s" % [i, wall.name]
		if light_slots.has(cell):
			var fixture := _place(tile, "lamp", Vector3(0, HEIGHT, 0), 0.0, Vector3(0.82, 0.22, 0.24), Vector3(0, -0.11, 0), false)
			if preview_lights:
				var fixture_index := lamps.find(cell)
				_light(tile, fixture_index)
				_lens_brightness(fixture, fixture_index % 2 == 1)

func _place(tile: Node3D, key: String, pos: Vector3, yaw: float, size: Vector3, center: Vector3, solid := true) -> Node3D:
	var module := Node3D.new()
	module.name = key
	module.position = pos
	module.rotation.y = yaw
	module.set_meta("module_id", key)
	module.add_to_group("corridor_modules")
	tile.add_child(module)
	if _scenes.has(key):
		var visual := (_scenes[key] as PackedScene).instantiate()
		visual.name = "Visual"
		module.add_child(visual)
		_make_matte(visual)
	else:
		var visual := MeshInstance3D.new()
		visual.name = "Fallback"
		var box := BoxMesh.new()
		box.size = size
		visual.mesh = box
		visual.position = center
		var material := StandardMaterial3D.new()
		material.albedo_color = Color(0.29, 0.24, 0.25) if key.ends_with("a") else Color(0.22, 0.21, 0.24)
		material.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
		visual.material_override = material
		module.add_child(visual)
	if solid:
		var body := StaticBody3D.new()
		body.name = "Collision"
		var shape := CollisionShape3D.new()
		shape.name = "CollisionShape3D"
		var box := BoxShape3D.new()
		box.size = size
		shape.shape = box
		shape.position = center
		body.add_child(shape)
		module.add_child(body)
	return module

func _make_matte(node: Node) -> void:
	if node is MeshInstance3D and node.mesh != null:
		for i in range(node.mesh.get_surface_count()):
			var mat := node.get_active_material(i) as StandardMaterial3D
			if mat == null:
				continue
			if not _material_cache.has(mat):
				var copy := mat.duplicate() as StandardMaterial3D
				copy.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
				copy.metallic = 0.0
				copy.metallic_specular = 0.0
				copy.roughness = 1.0
				copy.normal_enabled = false
				_material_cache[mat] = copy
			node.set_surface_override_material(i, _material_cache[mat])
	for child in node.get_children():
		_make_matte(child)

func _light(tile: Node3D, fixture_index: int) -> void:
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

func _return_light(tile: Node3D, label: String, local_pos: Vector3, color: Color, energy: float, light_range: float) -> void:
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

func _lens_brightness(fixture: Node3D, is_turn: bool) -> void:
	for node in fixture.find_children("*", "MeshInstance3D", true, false):
		var mesh_instance := node as MeshInstance3D
		for i in range(mesh_instance.mesh.get_surface_count()):
			var mat := mesh_instance.get_active_material(i) as StandardMaterial3D
			if mat != null and mat.emission_enabled:
				var lens := mat.duplicate() as StandardMaterial3D
				lens.emission_energy_multiplier = 3.5 if is_turn else 2.8
				mesh_instance.set_surface_override_material(i, lens)
