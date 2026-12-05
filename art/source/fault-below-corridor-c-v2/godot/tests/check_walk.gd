extends SceneTree

var failures := 0
var player: CharacterBody3D
var largest_floor_error := 0.0
var touched_wall := false

func _initialize() -> void:
	call_deferred("_run")

func _require(condition: bool, label: String) -> void:
	if condition:
		print("PASS: ", label)
	else:
		push_error("FAIL: " + label)
		failures += 1

func _wait_ticks(count: int) -> void:
	for i in range(count):
		await physics_frame
		largest_floor_error = maxf(largest_floor_error, absf(player.position.y - 0.016))

func _walk(action: StringName, frames: int) -> void:
	Input.action_press(action)
	await _wait_ticks(frames)
	touched_wall = player.is_on_wall()
	Input.action_release(action)
	await _wait_ticks(2)

func _run() -> void:
	var scene := (load("res://preview.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	var corridor: Node3D = scene.get_node("Corridor")
	player = scene.get_node("Player")
	player.look_enabled = false
	var modules := get_nodes_in_group("corridor_modules")
	var lamps := get_nodes_in_group("corridor_light_pools")
	var counts := {}
	var solids := 0
	var fallback_count := 0
	for module in modules:
		var id: String = module.get_meta("module_id")
		counts[id] = counts.get(id, 0) + 1
		if module.has_node("Collision/CollisionShape3D"):
			solids += 1
		if module.has_node("Fallback"):
			fallback_count += 1
	_require(modules.size() == 24 and solids == 22, "5 floor + 5 ceiling + 12 boundary wall collisions, plus 2 non-solid lamps")
	_require(counts.keys().size() == 6, "All six module IDs used")
	_require(lamps.size() == 2 and lamps[0].visible and lamps[1].visible and lamps[0].light_energy > 0.0 and lamps[1].light_energy > 0.0, "Two live ceiling light pools")
	_require(lamps[0] is SpotLight3D and lamps[1] is SpotLight3D and lamps[0].light_color != lamps[1].light_color and absf(lamps[0].global_transform.basis.z.dot(Vector3.UP)) > 0.99, "Two distinct downlights")
	_require(scene.find_children("FixtureSpill", "OmniLight3D", true, false).size() == 2 and scene.find_children("WallReturn", "OmniLight3D", true, false).size() == 2, "Two local ceiling spills and two wall returns")
	if not OS.get_cmdline_user_args().has("--allow-fallback"):
		_require(corridor.missing_assets.is_empty() and fallback_count == 0, "Six GLBs imported, no fallback instances")
		var valid_materials := 0
		for node in scene.find_children("*", "MeshInstance3D", true, false):
			for i in node.mesh.get_surface_count():
				var material := node.get_active_material(i) as StandardMaterial3D
				if material != null and material.specular_mode == BaseMaterial3D.SPECULAR_DISABLED and not material.normal_enabled and material.metallic == 0.0:
					valid_materials += 1
		_require(valid_materials >= modules.size(), "Imported materials matte and no Normal Map")
	await _wait_ticks(15)
	_require(player.is_on_floor(), "Player settles onto tile 1")
	largest_floor_error = 0.0
	await _walk("move_forward", 130)
	_require(player.position.z < -6.25 and player.position.z > -6.65 and absf(player.position.x) < 0.05, "WASD crosses first two floor seams into the bend")
	player.apply_mouse_motion(Vector2(PI / (2.0 * player.mouse_radians_per_pixel), 12.0))
	_require(player.basis.z.dot(Vector3.LEFT) > 0.999 and player.head.rotation.x < -0.02, "Mouse yaw turns the character and pitch tilts the eyes")
	await _walk("move_forward", 116)
	_require(player.position.x > 6.35 and player.position.x < 6.75 and absf(player.position.z + 6.44) < 0.10, "Turns through L and crosses two more floor seams")
	await _walk("move_forward", 75)
	_require(player.position.x > 7.55 and player.position.x < 7.72 and touched_wall, "End module stops movement at expected capsule clearance")
	await _walk("move_left", 70)
	_require(player.position.z > -7.73 and player.position.z < -7.53 and touched_wall, "Lateral wall stops strafe at expected clearance")
	_require(player.is_on_floor() and largest_floor_error < 0.035, "No floor drop or step-up along seams (max error %.4f m)" % largest_floor_error)
	print("Result: ", failures, " failures")
	quit(0 if failures == 0 else 1)
