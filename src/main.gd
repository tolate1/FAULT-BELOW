extends Node
const Player = preload("res://src/player.gd")
const Progression = preload("res://src/progression.gd")
var profile = Progression.new()
var world: Node3D
var player: CharacterBody3D
var ui: CanvasLayer
var prompt: Label
var paused_panel: VBoxContainer
var stations: Array[Node3D] = []
var status: String = ""
var in_run: bool = false
func _ready() -> void:
 for pair in [["left",KEY_A],["right",KEY_D],["forward",KEY_W],["back",KEY_S],["sprint",KEY_SHIFT],["jump",KEY_SPACE],["interact",KEY_E]]:
  var action: String = pair[0]
  InputMap.add_action(action)
  var event := InputEventKey.new()
  event.physical_keycode = pair[1]
  InputMap.action_add_event(action,event)
 show_menu()
func clear_scene() -> void:
 if is_instance_valid(world):
  remove_child(world)
  world.queue_free()
 if is_instance_valid(ui):
  remove_child(ui)
  ui.queue_free()
 world = null
 player = null
 prompt = null
 paused_panel = null
 stations.clear()
func make_ui() -> VBoxContainer:
 ui = CanvasLayer.new()
 add_child(ui)
 var panel := VBoxContainer.new()
 panel.position = Vector2(32,32)
 ui.add_child(panel)
 return panel
func button(panel: VBoxContainer, title: String, callback: Callable) -> void:
 var b := Button.new()
 b.text = title
 b.custom_minimum_size = Vector2(240,42)
 b.pressed.connect(callback)
 panel.add_child(b)
func show_menu() -> void:
 clear_scene()
 Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
 var panel := make_ui()
 var title := Label.new()
 title.text = "FAULT BELOW | Foundation 0.1.0"
 title.add_theme_font_size_override("font_size",32)
 panel.add_child(title)
 button(panel,"Enter hub",func(): build_world(false))
 button(panel,"Quit",func(): get_tree().quit())
func box_at(pos: Vector3, size: Vector3, color: Color) -> StaticBody3D:
 var body := StaticBody3D.new()
 world.add_child(body)
 body.position = pos
 var mesh := MeshInstance3D.new()
 var cube := BoxMesh.new()
 cube.size = size
 mesh.mesh = cube
 var mat := StandardMaterial3D.new()
 mat.albedo_color = color
 mesh.material_override = mat
 body.add_child(mesh)
 var collision := CollisionShape3D.new()
 var shape := BoxShape3D.new()
 shape.size = size
 collision.shape = shape
 body.add_child(collision)
 return body
func station(pos: Vector3, title: String, stage: int) -> void:
 var body := box_at(pos,Vector3(1.3,1.1,0.8),Color(0.25,0.45,0.42))
 body.set_meta("stage",stage)
 var label := Label3D.new()
 label.text = title
 label.position.y = 1.1
 label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
 label.font_size = 48
 label.pixel_size = 0.008
 body.add_child(label)
 stations.append(body)
func build_world(run: bool) -> void:
 clear_scene()
 in_run = run
 status = ""
 world = Node3D.new()
 add_child(world)
 var env := WorldEnvironment.new()
 var e := Environment.new()
 e.background_mode = Environment.BG_COLOR
 e.background_color = Color(0.15,0.18,0.19)
 e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
 e.ambient_light_color = Color(0.85,0.9,0.85)
 e.ambient_light_energy = 0.7
 env.environment = e
 world.add_child(env)
 var light := DirectionalLight3D.new()
 light.rotation_degrees = Vector3(-55,-35,0)
 light.shadow_enabled = true
 world.add_child(light)
 var grey := Color(0.36,0.40,0.39)
 box_at(Vector3(0,-0.25,0),Vector3(20,0.5,20),grey)
 box_at(Vector3(0,2,-10),Vector3(20,4,0.5),grey)
 box_at(Vector3(0,2,10),Vector3(20,4,0.5),grey)
 box_at(Vector3(-10,2,0),Vector3(0.5,4,20),grey)
 box_at(Vector3(10,2,0),Vector3(0.5,4,20),grey)
 if run:
  station(Vector3(0,0.55,-6),"Return to hub",-2)
 else:
  for i in range(4):
   station(Vector3(-6+i*4,0.55,-6),"Research %d" % (i+1),i)
  station(Vector3(0,0.55,5),"Test sector",-1)
 player = Player.new()
 world.add_child(player)
 player.position = Vector3(0,0.1,0)
 var panel := make_ui()
 var heading := Label.new()
 heading.text = "TEST SECTOR — no combat yet" if run else "HUB — research prototypes"
 panel.add_child(heading)
 prompt = Label.new()
 panel.add_child(prompt)
 var crosshair := Label.new()
 crosshair.text = "+"
 crosshair.set_anchors_preset(Control.PRESET_CENTER)
 crosshair.position = get_viewport().get_visible_rect().size / 2.0 - Vector2(5,10)
 ui.add_child(crosshair)
 Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
func target() -> Node3D:
 if not is_instance_valid(player):
  return null
 var cam: Camera3D = player.camera
 var origin := cam.global_position
 var query := PhysicsRayQueryParameters3D.create(origin, origin - cam.global_transform.basis.z * 2.5)
 query.exclude = [player.get_rid()]
 var hit := player.get_world_3d().direct_space_state.intersect_ray(query)
 if not hit.is_empty() and hit.collider in stations:
  return hit.collider
 return null
func _physics_process(_delta: float) -> void:
 if not is_instance_valid(player) or not player.active:
  return
 var item := target()
 prompt.text = "WASD / Space / Shift / E / Esc\nXP: %d | %s" % [profile.xp,status]
 if item == null:
  return
 var stage: int = item.get_meta("stage")
 if stage >= 0:
  prompt.text += "\nE: Research %d — %d/%d — %d XP" % [stage+1,profile.level(stage),Progression.STAGES[stage].size(),Progression.COSTS[stage]]
 else:
  prompt.text += "\nE: Enter" if stage == -1 else "\nE: Return"
 if Input.is_action_just_pressed("interact"):
  if stage == -1:
   call_deferred("build_world",true)
  elif stage == -2:
   call_deferred("build_world",false)
  else:
   status = "Unlocked" if profile.purchase(stage) else "Unavailable or insufficient XP"
func _unhandled_input(event: InputEvent) -> void:
 if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE and is_instance_valid(player):
  show_menu.call_deferred()
