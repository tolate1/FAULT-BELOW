extends Node3D

const VENTILATION = preload("res://assets/menu/audio/ventilation.wav")
const CUES = [
 preload("res://assets/menu/audio/pipes.wav"),
 preload("res://assets/menu/audio/fixture.wav"),
 preload("res://assets/menu/audio/door.wav"),
]
const DIP_DURATION := 0.56
const DUST_DELAY := 0.27
const CAMERA_PERIOD := 9.2
const SCAN_PERIOD := 2.8
const AIRLOCK_SEAM_X := 3.94

var reduced_motion := false
var software_renderer := false
var view: SubViewport
var fixture: SpotLight3D
var bounce: OmniLight3D
var camera: Camera3D
var camera_rest: Vector3
var moving_leaf: MeshInstance3D
var scanner: MeshInstance3D
var scan_rest: Vector3
var indicator: StandardMaterial3D
var indicator_rest: Color
var indicator_body_rest: Color
var lamp_lens: StandardMaterial3D
var lens_rest: float
var fixture_energy: float
var bounce_energy: float
var dust: CPUParticles3D
var cue_player: AudioStreamPlayer
var ventilation: AudioStreamPlayer
var random := RandomNumberGenerator.new()
var sequence: Array[int] = []
var next_cue := 0.0
var opening_cue := 0
var camera_time := 0.0
var scan_time := 0.0
var visual_time := 0.0
var visual_cue := -1

func _ready() -> void:
 if DisplayServer.get_name() == "headless":
  set_process(false)
  return
 camera = find_child("MenuCamera", true, false) as Camera3D
 camera.fov = rad_to_deg(2.0 * atan(tan(deg_to_rad(camera.fov) * 0.5) * 16.0 / 9.0))
 camera.keep_aspect = Camera3D.KEEP_WIDTH
 camera_rest = camera.position
 fixture = $ColdFixture
 fixture_energy = fixture.light_energy
 bounce = $FixtureBounce
 bounce_energy = bounce.light_energy
 fixture.look_at_from_position(Vector3(0, 4.40, 2.92), Vector3(0, 1.88, 0.0))
 $DoorFill.look_at_from_position(Vector3(5.0, 4.3, 5.2), Vector3(3.92, 1.55, 0.0))
 $LeftFill.look_at_from_position(Vector3(-5.3, 4.3, 4.8), Vector3(-3.45, 1.42, 0))

 var authored := get_children()
 view = SubViewport.new()
 view.world_3d = World3D.new()
 view.positional_shadow_atlas_size = 1024
 add_child(view)
 for child in authored:
  child.reparent(view, false)
 camera.make_current()
 var adapter := RenderingServer.get_video_adapter_name().to_lower()
 software_renderer = "llvmpipe" in adapter or "softpipe" in adapter or "swiftshader" in adapter or "microsoft basic render" in adapter
 if software_renderer:
  fixture.shadow_enabled = false
  view.get_node("TerminalSpill").hide()
  view.get_node("OverrideSpill").hide()
 batch_airlock()
 if not reduced_motion:
  setup_scanner()
  setup_dust()

 # A live ViewportTexture is composited below the full-resolution menu UI.
 var backdrop := TextureRect.new()
 backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
 backdrop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
 backdrop.texture = view.get_texture()
 add_child(backdrop)
 backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 get_viewport().size_changed.connect(resize_view)
 resize_view()

 var loop := VENTILATION.duplicate() as AudioStreamWAV
 loop.loop_mode = AudioStreamWAV.LOOP_FORWARD
 loop.loop_end = int(loop.get_length() * loop.mix_rate)
 ventilation = AudioStreamPlayer.new()
 ventilation.bus = &"Effects"
 ventilation.stream = loop
 add_child(ventilation)
 ventilation.play()
 cue_player = AudioStreamPlayer.new()
 cue_player.bus = &"Effects"
 add_child(cue_player)
 next_cue = random.randf_range(5.5, 6.8)

func resize_view() -> void:
 var target := get_viewport().get_visible_rect().size
 var budget := Vector2(640, 360) if software_renderer else Vector2(960, 540)
 var scale := minf(1.0, minf(budget.x / maxf(target.x, 1.0), budget.y / maxf(target.y, 1.0)))
 view.size = Vector2i(target * scale).max(Vector2i(2, 2))
 view.render_target_update_mode = SubViewport.UPDATE_ONCE if reduced_motion else SubViewport.UPDATE_ALWAYS

func terminal_point(point: Vector3) -> Vector3:
 # Bring the cabinet forward along its sightline, preserving its centre-frame
 # projection. Its existing bulkhead bracket is extended back to the wall.
 return camera_rest.lerp(point, 0.88)

func batch_airlock() -> void:
 var static_surfaces := {}
 var leaf_surfaces := {}
 var parts := view.get_node("Airlock").find_children("*", "MeshInstance3D", true, false)
 for part: MeshInstance3D in parts:
  if part.mesh == null:
   continue
  var label := str(part.name).replace("_", " ").to_lower()
  if label == "amber override window":
   indicator = isolate_material(part)
   indicator_rest = indicator.emission
   indicator_body_rest = indicator.albedo_color
   continue
  if label == "cold fixture lens":
   lamp_lens = isolate_material(part)
   lens_rest = lamp_lens.emission_energy_multiplier
   continue
  var transform := part.global_transform
  if label.begins_with("crt ") or label == "terminalglow" or label.begins_with("key cap") or label in ["control shelf", "confirm key"]:
   transform.origin = terminal_point(transform.origin)
   transform.basis = transform.basis.scaled(Vector3.ONE * 0.88)
  elif label == "terminal bulkhead bracket":
   transform.origin.z += 0.65
   transform.basis = transform.basis.scaled(Vector3(1, 1, 5.35))
  var leaf_part := label.begins_with("pressure leaf") or label.begins_with("stamped recess lip") or label.begins_with("pressed inner steel") or label.begins_with("door caution") or label.begins_with("oxidized door base")
  var centre := transform * part.mesh.get_aabb().get_center()
  var surfaces := leaf_surfaces if leaf_part and centre.x < AIRLOCK_SEAM_X else static_surfaces
  append_mesh(part.mesh, transform, surfaces)
  part.queue_free()
 add_batched_mesh("AirlockScenery", static_surfaces)
 moving_leaf = add_batched_mesh("MovingPressureLeaf", leaf_surfaces)

func isolate_material(part: MeshInstance3D) -> StandardMaterial3D:
 var material := part.mesh.surface_get_material(0).duplicate() as StandardMaterial3D
 part.set_surface_override_material(0, material)
 return material

func append_mesh(mesh: Mesh, transform: Transform3D, surfaces: Dictionary) -> void:
 for index in range(mesh.get_surface_count()):
  var material := mesh.surface_get_material(index)
  if not surfaces.has(material):
   var tool := SurfaceTool.new()
   tool.begin(Mesh.PRIMITIVE_TRIANGLES)
   var surface := material
   if software_renderer and material is StandardMaterial3D:
    var simplified := material.duplicate() as StandardMaterial3D
    simplified.normal_enabled = false
    simplified.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
    # Keep the moving fixture's light per-pixel on the door and wall.
    if material.resource_name not in ["Charcoal cement", "Beige concrete", "Door steel", "Pressed plate"] and material.shading_mode != BaseMaterial3D.SHADING_MODE_UNSHADED:
     simplified.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
    surface = simplified
   tool.set_material(surface)
   surfaces[material] = tool
  surfaces[material].append_from(mesh, index, transform)

func add_batched_mesh(label: String, surfaces: Dictionary) -> MeshInstance3D:
 var combined := ArrayMesh.new()
 for tool: SurfaceTool in surfaces.values():
  tool.commit(combined)
 var instance := MeshInstance3D.new()
 instance.name = label
 instance.mesh = combined
 view.add_child(instance)
 return instance

func setup_scanner() -> void:
 scan_rest = terminal_point(Vector3(1.77, 2.13, 0.59))
 scanner = MeshInstance3D.new()
 scanner.name = "TerminalScan"
 scanner.position = scan_rest
 scanner.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 var bar := BoxMesh.new()
 bar.size = Vector3(0.46, 0.024, 0.011)
 var phosphor := StandardMaterial3D.new()
 phosphor.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
 phosphor.albedo_color = Color(1.0, 0.69, 0.16)
 bar.material = phosphor
 scanner.mesh = bar
 view.add_child(scanner)

func setup_dust() -> void:
 dust = CPUParticles3D.new()
 dust.name = "CableDust"
 dust.position = Vector3(3.55, 4.34, 1.75)
 dust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 dust.emitting = false
 dust.one_shot = true
 dust.amount = 21
 dust.lifetime = 0.95
 dust.explosiveness = 0.72
 dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
 dust.emission_box_extents = Vector3(0.32, 0.07, 0.12)
 dust.direction = Vector3.DOWN
 dust.spread = 27
 dust.gravity = Vector3(0, -1.85, 0)
 dust.initial_velocity_min = 0.19
 dust.initial_velocity_max = 0.58
 dust.scale_amount_min = 0.38
 dust.scale_amount_max = 1.2
 dust.color = Color(0.90, 0.82, 0.68, 0.90)
 var fade := Gradient.new()
 fade.set_color(0, Color.WHITE)
 fade.set_color(1, Color(1, 1, 1, 0))
 dust.color_ramp = fade
 var profile := Gradient.new()
 profile.set_color(0, Color.WHITE)
 profile.set_color(1, Color(1, 1, 1, 0))
 var dust_texture := GradientTexture2D.new()
 dust_texture.width = 16
 dust_texture.height = 16
 dust_texture.gradient = profile
 dust_texture.fill = GradientTexture2D.FILL_RADIAL
 dust_texture.fill_from = Vector2(0.5, 0.5)
 dust_texture.fill_to = Vector2(1.0, 0.5)
 var speck := QuadMesh.new()
 speck.size = Vector2(0.060, 0.060)
 var material := StandardMaterial3D.new()
 material.albedo_texture = dust_texture
 material.vertex_color_use_as_albedo = true
 material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
 material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
 material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
 speck.material = material
 dust.mesh = speck
 view.add_child(dust)

func _exit_tree() -> void:
 if is_instance_valid(cue_player):
  cue_player.stop()
 if is_instance_valid(ventilation):
  ventilation.stop()

func play_cue(index: int) -> void:
 cue_player.stream = CUES[index]
 cue_player.play()
 if not reduced_motion and index != 0:
  visual_cue = index
  visual_time = 0.0

func _process(delta: float) -> void:
 next_cue -= delta
 if next_cue <= 0.0:
  if opening_cue < 2:
   opening_cue += 1
   play_cue(opening_cue)
   next_cue = random.randf_range(9.5, 11.0) if opening_cue == 1 else random.randf_range(11.0, 18.0)
  else:
   if sequence.is_empty():
    sequence.assign([0, 0, 0, 1, 1, 2])
   play_cue(sequence.pop_at(random.randi_range(0, sequence.size() - 1)))
   next_cue = random.randf_range(11.0, 18.0)

 if reduced_motion:
  return
 camera_time = fposmod(camera_time + delta, CAMERA_PERIOD)
 scan_time = fposmod(scan_time + delta, SCAN_PERIOD)
 var sway := sin(TAU * camera_time / CAMERA_PERIOD)
 # Limit leftward travel so the override lamp stays inside the right edge.
 camera.position.x = camera_rest.x + 0.39 * sway + 0.18 * sway * sway
 scanner.position.y = scan_rest.y - 0.193 * cos(TAU * scan_time / SCAN_PERIOD)
 if visual_cue == -1:
  return
 var previous := visual_time
 visual_time += delta
 if visual_cue == 1:
  var dip := sin(PI * minf(visual_time / DIP_DURATION, 1.0))
  var gain := 1.0 - 0.47 * dip * dip
  fixture.light_energy = fixture_energy * gain
  bounce.light_energy = bounce_energy * gain
  lamp_lens.emission_energy_multiplier = lens_rest * gain
  if visual_time >= DIP_DURATION:
   visual_cue = -1
 else:
  var strike := clampf(visual_time / 0.65, 0.0, 1.0)
  var recoil := sin(PI * strike) * cos(TAU * strike) * (1.0 - strike)
  # The leaf can rebound laterally, but must stay in front of the dark recess.
  moving_leaf.position = Vector3(0.19 * recoil, 0.0, 0.38 * recoil * recoil)
  var alarm := 1.0 - smoothstep(0.66, 1.35, visual_time)
  indicator.emission = indicator_rest.lerp(Color(1.0, 0.065, 0.018), alarm)
  indicator.albedo_color = indicator_body_rest.lerp(Color(0.83, 0.08, 0.035), alarm)
  if previous < DUST_DELAY and visual_time >= DUST_DELAY:
   dust.restart()
   dust.emitting = true
  if visual_time >= 1.35:
   visual_cue = -1
