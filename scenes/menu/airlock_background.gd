extends Node3D

const VENTILATION = preload("res://assets/menu/audio/ventilation.wav")
const CUES = [
 preload("res://assets/menu/audio/pipes.wav"),
 preload("res://assets/menu/audio/fixture.wav"),
 preload("res://assets/menu/audio/door.wav"),
]
const DIP_DURATION := 0.24
const DUST_DELAY := 0.27

var reduced_motion := false
var view: SubViewport
var fixture: SpotLight3D
var fixture_energy: float
var camera: Camera3D
var backdrop: TextureRect
var dim: TextureRect
var dust: CPUParticles2D
var capture_pass := 0
var capture_pending := false
var cue_player: AudioStreamPlayer
var ventilation: AudioStreamPlayer
var random := RandomNumberGenerator.new()
var sequence: Array[int] = []
var next_cue := 0.0
var visual_time := 0.0
var visual_cue := -1

func _ready() -> void:
 if DisplayServer.get_name() == "headless":
  set_process(false)
  return
 camera = find_child("MenuCamera", true, false) as Camera3D
 camera.fov = rad_to_deg(2.0 * atan(tan(deg_to_rad(camera.fov) * 0.5) * 16.0 / 9.0))
 camera.keep_aspect = Camera3D.KEEP_WIDTH
 fixture = $ColdFixture
 fixture_energy = fixture.light_energy
 fixture.look_at_from_position(Vector3(0, 4.40, 2.92), Vector3(0, 1.88, 0.0))
 $DoorFill.look_at_from_position(Vector3(5.0, 4.3, 5.2), Vector3(3.92, 1.55, 0.0))
 $LeftFill.look_at_from_position(Vector3(-5.3, 4.3, 4.8), Vector3(-3.45, 1.42, 0))

 # Keep the authored 3D view and render it only when its contents change.
 # The HUD and text continue to render at the window's full resolution.
 var authored := get_children()
 view = SubViewport.new()
 view.world_3d = World3D.new()
 add_child(view)
 for child in authored:
  child.reparent(view, false)
 camera.make_current()
 backdrop = texture_layer()
 dim = texture_layer()
 dim.modulate.a = 0.0
 get_viewport().size_changed.connect(resize_view)
 resize_view()
 if not reduced_motion:
  setup_dust()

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
 next_cue = random.randf_range(7.0, 12.0)

func texture_layer() -> TextureRect:
 var layer := TextureRect.new()
 layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
 layer.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
 add_child(layer)
 layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 return layer

func resize_view() -> void:
 if DisplayServer.get_name() == "headless":
  return
 capture_pending = true
 capture_view.call_deferred()

func capture_view() -> void:
 if capture_pass != 0 or not capture_pending or not is_inside_tree():
  return
 capture_pending = false
 var target := get_viewport().get_visible_rect().size
 var scale := minf(1.0, minf(1280.0 / maxf(target.x, 1.0), 720.0 / maxf(target.y, 1.0)))
 var raster_size := Vector2i(target * scale).max(Vector2i(2, 2))
 if backdrop.texture != null and view.size == raster_size:
  return
 view.size = raster_size
 capture_pass = 1
 RenderingServer.frame_post_draw.connect(capture_view_rendered)
 view.render_target_update_mode = SubViewport.UPDATE_ONCE

func capture_view_rendered() -> void:
 if capture_pass == 1:
  backdrop.texture = ImageTexture.create_from_image(view.get_texture().get_image())
  if not reduced_motion:
   fixture.light_energy = fixture_energy * 0.84
   capture_pass = 2
   view.render_target_update_mode = SubViewport.UPDATE_ONCE
   return
 else:
  dim.texture = ImageTexture.create_from_image(view.get_texture().get_image())
  fixture.light_energy = fixture_energy
 capture_pass = 0
 RenderingServer.frame_post_draw.disconnect(capture_view_rendered)
 if capture_pending:
  capture_view.call_deferred()

func _exit_tree() -> void:
 if is_instance_valid(cue_player):
  cue_player.stop()
 if is_instance_valid(ventilation):
  ventilation.stop()
 if RenderingServer.frame_post_draw.is_connected(capture_view_rendered):
  RenderingServer.frame_post_draw.disconnect(capture_view_rendered)

func setup_dust() -> void:
 # The anchored specks are composited over the cached view of the cable tray.
 dust = CPUParticles2D.new()
 dust.emitting = false
 dust.one_shot = true
 dust.amount = 11
 dust.lifetime = 0.78
 dust.explosiveness = 0.78
 dust.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
 dust.emission_rect_extents = Vector2(19, 2)
 dust.direction = Vector2.DOWN
 dust.spread = 28
 dust.gravity = Vector2(0, 67)
 dust.initial_velocity_min = 10.0
 dust.initial_velocity_max = 24.0
 dust.color = Color(0.68, 0.63, 0.52, 0.58)
 var fade := Gradient.new()
 fade.set_color(0, Color.WHITE)
 fade.set_color(1, Color(1, 1, 1, 0))
 dust.color_ramp = fade
 var speck := Image.create(2, 2, false, Image.FORMAT_RGBA8)
 speck.fill(Color.WHITE)
 dust.texture = ImageTexture.create_from_image(speck)
 add_child(dust)

func play_cue(index: int) -> void:
 cue_player.stream = CUES[index]
 cue_player.play()
 if not reduced_motion and index != 0:
  visual_cue = index
  visual_time = 0.0

func _process(delta: float) -> void:
 next_cue -= delta
 if next_cue <= 0.0:
  if sequence.is_empty():
   sequence.assign([0, 0, 0, 1, 1, 2])
  play_cue(sequence.pop_at(random.randi_range(0, sequence.size() - 1)))
  next_cue = random.randf_range(11.0, 18.0)

 if visual_cue == -1:
  return
 var previous := visual_time
 visual_time += delta
 if visual_cue == 1:
  var fade := sin(PI * minf(visual_time / DIP_DURATION, 1.0))
  dim.modulate.a = fade * fade
  if visual_time >= DIP_DURATION:
   dim.modulate.a = 0.0
   visual_cue = -1
 elif visual_time >= DUST_DELAY:
  if previous < DUST_DELAY:
   var cable := camera.unproject_position(Vector3(3.55, 4.34, 1.75))
   var ratio := get_viewport().get_visible_rect().size / Vector2(view.size)
   dust.position = cable * ratio
   dust.restart()
   dust.emitting = true
  if visual_time >= DUST_DELAY + dust.lifetime + 0.12:
   visual_cue = -1
