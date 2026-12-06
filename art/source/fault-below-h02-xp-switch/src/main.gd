extends Node
const Player = preload("res://src/player.gd")
const BunkerStyle=preload("res://src/bunker_style.gd")
const BunkerEntranceArt=preload("res://src/bunker_entrance_art.gd")
const RangeArt=preload("res://src/bunker_range_art.gd")
const ResearchServices=preload("res://src/research_service_art.gd")
const ResearchArt=preload("res://src/research_entry_art.gd")
const PracticeHud=preload("res://src/practice_hud.gd")
const BunkerServiceArt=preload("res://src/bunker_service_art.gd")
const BunkerRightArt=preload("res://src/bunker_right_art.gd")
const WorkshopAssets=preload("res://src/workshop_assets.gd")
const ModelLibrary=preload("res://src/model_library/catalog.gd")
const TitleTerminal=preload("res://src/title_terminal.gd")
const UiLocale=preload("res://src/ui_locale.gd")
var ui_language: String="en"
var ui_translation: Translation
const Ladder=preload("res://src/climb_ladder.gd")
const TrainingPlatform=preload("res://src/training_platform.gd")
var practice_ladder: Ladder
var practice_platform: TrainingPlatform
const Progression = preload("res://src/progression.gd")
const Store = preload("res://src/profile_store.gd")
const Checkpoint=preload("res://src/checkpoint.gd")
const History=preload("res://src/run_history.gd")
const Discoveries=preload("res://src/discoveries.gd")
var archive_from_hub: bool=false
const SectorSnapshot=preload("res://src/sector_snapshot.gd")
const Weapon = preload("res://src/weapon.gd")
const Enemy = preload("res://src/enemy.gd")
const BossRules=preload("res://src/boss_rules.gd")
const BossEncounter=preload("res://src/boss_encounter.gd")
var boss_encounter: BossEncounter
var boss_version: int=2
const Modules=preload("res://src/room_modules.gd")
const Exploration=preload("res://src/exploration.gd")
const Footprint=preload("res://src/room_footprint.gd")
const CURRENT_GEOMETRY_VERSION: int=Footprint.VERSION
var geometry_version: int=CURRENT_GEOMETRY_VERSION
var new_run_geometry_version: int=CURRENT_GEOMETRY_VERSION
var secret_panel: StaticBody3D
var secret_terminal: Node3D
var exploration_ladder: Ladder
var exploration_steps: Array[StaticBody3D]=[]
var exploration_vent: Array[StaticBody3D]=[]
var practice_steps: Array[StaticBody3D]=[]
var exploration: Exploration
var vault_gate: StaticBody3D
var key_terminal: Node3D
var vault_terminal: Node3D
const ElectricalZone=preload("res://src/electrical_zone.gd")
var electrical_zones: Array[ElectricalZone]=[]
const RunConfig=preload("res://src/run_config.gd")
var difficulty: String="standard"
var briefing_from_hub: bool=false
var last_world_checkpoint_saved: bool=false
const Run = preload("res://src/run_state.gd")
const Shop = preload("res://src/shop.gd")
const Pedestal = preload("res://src/pedestal.gd")
const Effects = preload("res://src/effects.gd")
const Economy=preload("res://src/economy_rules.gd")
const Fortune = preload("res://src/fortune.gd")
const Wheel = preload("res://src/wheel.gd")
const Layout = preload("res://src/floor_layout.gd")
const WorldEvent=preload("res://src/world_event.gd")
var world_events: Dictionary={}
var event_bodies: Dictionary={}
var event_enemies: Dictionary={}
var event_markers: Dictionary={}
var event_catalog: int=2
const FloorMap = preload("res://src/floor_map.gd")
const Cache=preload("res://src/reward_cache.gd")
const Loot=preload("res://src/cache_loot.gd")
var confirmation_item: Node3D
const Classes=preload("res://src/classes.gd")
const Stats=preload("res://src/combat_stats.gd")
const Ability=preload("res://src/ability_state.gd")
const Device=preload("res://src/combat_device.gd")
const Devices=preload("res://src/device_catalog.gd")
const Grenade=preload("res://src/grenade.gd")
const AbilityHud=preload("res://src/ability_hud.gd")
const HitReticle=preload("res://src/hit_reticle.gd")
const WeaponView=preload("res://src/weapon_view.gd")
const Navigation=preload("res://src/room_navigation.gd")
const Encounters=preload("res://src/encounters.gd")
const Grenades=preload("res://src/grenade_catalog.gd")
const Pulse=preload("res://src/pulse_projectile.gd")
const Catalog=preload("res://src/card_catalog.gd")
const CardEvents=preload("res://src/card_events.gd")
const Challenges=preload("res://src/challenges.gd")
var shot_chain: int=0
const Choice=preload("res://src/card_choice.gd")
const Services=preload("res://src/service_station.gd")
var services: Services
var service_bodies: Dictionary={}
var confirmation_stage: int=0
var confirmation_terms: String=""
var confirmation_left: float=0.0
var card_choice: Choice
var choice_pedestals: Array[Pedestal]=[]
var regen_delay: float=5.0
var regen_clock: float=0.0
var card_events: CardEvents=CardEvents.new()
var build_overlay: Control
var grenade_options: Array[String]=["frag"]
var navigation_rooms: Dictionary={}
var grenade_kind: String="frag"
var weapon_view: WeaponView
var paused: bool=false
var hub_station_overlay: ColorRect
var station_hud_hidden: Array[Control]=[]
var pause_overlay: Control
var pause_settings_panel: Control
var fire_blocked: bool=false
var dry_timer: float=0.0
var ability_hud: AbilityHud
var max_armor: int=25
var feedback_left: float=0.0
var feedback_label: Label
var tutorial_banner: Label
var ability: Ability=Ability.new()
var class_index: int=0
var stats: Dictionary={}
var shield: int=0
var max_hp: int=100
var caches: Dictionary={}
var shots_fired: int=0
var shots_hit: int=0
const SECTORS := 3
const SECTOR_NAMES = ["Research complex","Maintenance tunnels","Dead forest"]
var sector: int=0
var completed_sectors: int=0
var run_seed: int=0
var results_shown: bool=false
var layout: Layout
var floor_map: FloorMap
var visited: Dictionary={}
var cleared: Dictionary={}
var room_enemies: Dictionary={}
var current_room: int=-1
var boss_gate: StaticBody3D
var exit_gate: StaticBody3D
var supply_used: bool=false
var fortune: Fortune
var wheel: Wheel
var cleanse_index: int = 0
var run_state: Run
var shop: Shop
var bonus_shops: Dictionary={}
var bonus_pedestals: Dictionary={}
var bonus_fortunes: Dictionary={}
var bonus_wheels: Dictionary={}
var pedestals: Array[Pedestal] = []
var shot_rng := RandomNumberGenerator.new()
var profile: Progression = Progression.new()
var store: Store = Store.new()
var can_save: bool = true
const SETTINGS_PATH="user://controls.cfg"
var settings_path: String=SETTINGS_PATH
var first_launch_complete: bool=false
const DEFAULT_KEYS={"left":KEY_A,"right":KEY_D,"forward":KEY_W,"back":KEY_S,"sprint":KEY_SHIFT,"jump":KEY_SPACE,"crouch":KEY_CTRL,"interact":KEY_E,"reload":KEY_R,"cycle":KEY_T,"ability":KEY_Q,"grenade":KEY_G,"grenade_cycle":KEY_H,"deploy":KEY_J,"map":KEY_M,"build":KEY_TAB,"flashlight":KEY_F,"fire":-MOUSE_BUTTON_LEFT,"aim":-MOUSE_BUTTON_RIGHT}
const MOUSE_LABELS={-MOUSE_BUTTON_LEFT:"LMB",-MOUSE_BUTTON_RIGHT:"RMB",-MOUSE_BUTTON_MIDDLE:"MMB",-MOUSE_BUTTON_XBUTTON1:"Mouse 4",-MOUSE_BUTTON_XBUTTON2:"Mouse 5"}
var control_keys: Dictionary=DEFAULT_KEYS.duplicate()
var pending_keys: Dictionary={}
var binding_capture: String=""
var binding_buttons: Dictionary={}
var binding_feedback: Label
func binding_label(code: int) -> String:
 return str(MOUSE_LABELS.get(code,"")) if code<0 else OS.get_keycode_string(code)
func valid_binding_code(code: Variant) -> bool:
 if not code is int or code==0 or code==KEY_ESCAPE:
  return false
 return MOUSE_LABELS.has(code) if code<0 else not OS.get_keycode_string(code).is_empty()
func valid_bindings(candidate: Variant) -> bool:
 if not candidate is Dictionary or candidate.size()!=DEFAULT_KEYS.size():
  return false
 var used: Dictionary={}
 for action in DEFAULT_KEYS:
  var key: Variant=candidate.get(action,0)
  if not valid_binding_code(key) or used.has(key):
   return false
  used[key]=true
 return true
func migrate_bindings(candidate: Variant) -> Dictionary:
 if not candidate is Dictionary:
  return DEFAULT_KEYS.duplicate()
 var migrated: Dictionary=candidate.duplicate()
 # v0.5a configurations contained 17 keyboard-only entries.
 if migrated.size()==DEFAULT_KEYS.size()-2 and not migrated.has("fire") and not migrated.has("aim"):
  migrated["fire"]=-MOUSE_BUTTON_LEFT
  migrated["aim"]=-MOUSE_BUTTON_RIGHT
 return migrated if valid_bindings(migrated) else DEFAULT_KEYS.duplicate()
func install_bindings() -> void:
 for action in control_keys:
  if not InputMap.has_action(action):
   InputMap.add_action(action)
  Input.action_release(action)
  InputMap.action_erase_events(action)
  var code: int=control_keys[action]
  if code<0:
   var click:=InputEventMouseButton.new()
   click.button_index=-code
   InputMap.action_add_event(action,click)
  else:
   var event:=InputEventKey.new()
   event.physical_keycode=code
   InputMap.action_add_event(action,event)
func refresh_binding_labels() -> void:
 for action in binding_buttons:
  if is_instance_valid(binding_buttons[action]):
   binding_buttons[action].text=loc(str(action).capitalize())+": "+(loc("Press key / mouse...") if binding_capture==action else binding_label(pending_keys[action]))
func capture_binding(event: InputEvent) -> bool:
 if binding_capture.is_empty() or not is_instance_valid(binding_feedback):
  return false
 var code:=0
 if event is InputEventKey and event.pressed and not event.echo:
  code=event.physical_keycode if event.physical_keycode!=0 else event.keycode
 elif event is InputEventMouseButton and event.pressed:
  code=-event.button_index
 else:
  return false
 if code==KEY_ESCAPE:
  binding_capture=""
  binding_feedback.text="Binding cancelled."
 elif not valid_binding_code(code):
  binding_feedback.text="Unsupported key or mouse button."
 else:
  var conflict: String=""
  for action in pending_keys:
   if pending_keys[action]==code and action!=binding_capture:
    conflict=action
    break
  if not conflict.is_empty():
   binding_feedback.text=loc("Already assigned to %s. Choose another.")%loc(conflict.capitalize())
  else:
   pending_keys[binding_capture]=code
   binding_capture=""
   binding_feedback.text="Binding changed. Apply to save."
 refresh_binding_labels()
 return true
func show_bindings() -> void:
 var panel:=settings_panel("KEY BINDINGS")
 pending_keys=control_keys.duplicate()
 var grid:=GridContainer.new()
 grid.columns=maxi(1,mini(3,int((get_viewport().get_visible_rect().size.x-64)/250)))
 panel.add_child(grid)
 for action in DEFAULT_KEYS:
  var b:=Button.new()
  b.custom_minimum_size=Vector2(230,40)
  grid.add_child(b)
  binding_buttons[action]=b
  b.pressed.connect(func():
   binding_capture=action
   binding_feedback.text="Press a key or mouse button; Esc cancels."
   refresh_binding_labels())
 binding_feedback=Label.new()
 panel.add_child(binding_feedback)
 binding_feedback.text="Keyboard and mouse buttons supported. Esc is reserved."
 refresh_binding_labels()
 var reset_button:=button(panel,"Restore default keys",func():
  pending_keys=DEFAULT_KEYS.duplicate()
  binding_capture=""
  refresh_binding_labels())
 reset_button.name="ResetBindings"
 var apply_button:=button(panel,"Apply bindings",func():
  if not valid_bindings(pending_keys):
   binding_feedback.text="Invalid or conflicting keys."
   return
  var previous:=control_keys
  control_keys=pending_keys.duplicate()
  if save_controls():
   install_bindings()
   binding_feedback.text="Bindings saved."
  else:
   control_keys=previous
   binding_feedback.text="Save failed; previous bindings retained.")
 apply_button.name="ApplyBindings"
 button(panel,"Back",show_controls)
var control_fov: float=75.0
var control_sensitivity: float=1.0
var control_invert: bool=false
var control_toggle_crouch: bool=false
var control_toggle_aim: bool=false
var control_toggle_sprint: bool=false
var master_volume: float=1.0
var display_fullscreen: bool=false
var display_window_size: Vector2i=Vector2i.ZERO
var display_vsync: bool=true
var display_fps: int=0
var finish_display_preview: Callable
var graphics_shadows: bool=true
var graphics_fog: bool=true
var graphics_brightness: float=1.0
var reduced_motion: bool=false
var hud_scale: float=1.0
var reduced_flashes: bool=false
const FPS_OPTIONS=[0,30,60,120,144,240]
const WINDOW_SIZE_OPTIONS=[
 Vector2i.ZERO, Vector2i(960,540), Vector2i(1024,768), Vector2i(1280,720),
 Vector2i(1366,768), Vector2i(1600,900), Vector2i(1920,1080),
 Vector2i(2560,1080), Vector2i(2560,1440), Vector2i(3440,1440), Vector2i(3840,2160),
]
const DISPLAY_PREVIEW_SECONDS:=15
func apply_av_settings() -> void:
 AudioServer.set_bus_volume_db(0,linear_to_db(maxf(master_volume,0.0001)))
 AudioServer.set_bus_mute(0,master_volume<=0.0)
 Engine.max_fps=display_fps
 if DisplayServer.get_name()!="headless":
  DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if display_vsync else DisplayServer.VSYNC_DISABLED)
func apply_window_settings(fullscreen: bool, requested_size: Vector2i, resize: bool=true) -> void:
 if DisplayServer.get_name()=="headless":
  return
 if fullscreen:
  DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
  return
 var screen:=DisplayServer.window_get_current_screen()
 DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
 if not resize:
  return
 var usable:=DisplayServer.screen_get_usable_rect(screen)
 var decorations:=DisplayServer.window_get_size_with_decorations()-DisplayServer.window_get_size()
 var available:=(usable.size-decorations).max(Vector2i.ONE)
 var target:=requested_size
 if target==Vector2i.ZERO:
  target=Vector2i(ProjectSettings.get_setting("display/window/size/viewport_width"),ProjectSettings.get_setting("display/window/size/viewport_height"))
 var scale:=minf(1.0,minf(float(available.x)/target.x,float(available.y)/target.y))
 var fitted:=Vector2i(Vector2(target)*scale).max(Vector2i.ONE)
 DisplayServer.window_set_size(fitted)
 DisplayServer.window_set_position(usable.position+(usable.size-fitted)/2)
func commit_av_settings(volume: float, fullscreen: bool, window_size: Vector2i, vsync: bool, fps: int) -> bool:
 var previous: Array=[master_volume,display_fullscreen,display_window_size,display_vsync,display_fps]
 master_volume=volume
 display_fullscreen=fullscreen
 display_window_size=window_size
 display_vsync=vsync
 display_fps=fps
 if save_controls():
  apply_av_settings()
  return true
 master_volume=previous[0]
 display_fullscreen=previous[1]
 display_window_size=previous[2]
 display_vsync=previous[3]
 display_fps=previous[4]
 return false
func show_av_settings() -> void:
 var panel:=settings_panel("AUDIO / DISPLAY")
 var form:=VBoxContainer.new()
 panel.add_child(form)
 var volume_label:=Label.new()
 form.add_child(volume_label)
 var volume:=HSlider.new()
 volume.name="MasterVolume"
 volume.min_value=0
 volume.max_value=100
 volume.step=1
 volume.value=master_volume*100
 form.add_child(volume)
 volume_label.text=loc("Master volume: %d%%")%int(volume.value)
 volume.value_changed.connect(func(value: float): volume_label.text=loc("Master volume: %d%%")%int(value))
 var fullscreen:=CheckButton.new()
 fullscreen.name="DisplayFullscreen"
 fullscreen.text="Fullscreen"
 fullscreen.button_pressed=display_fullscreen
 form.add_child(fullscreen)
 dossier_line(form,"Window size (windowed mode)",16)
 var resolution:=OptionButton.new()
 resolution.name="DisplayResolution"
 for size: Vector2i in WINDOW_SIZE_OPTIONS:
  resolution.add_item("Automatic" if size==Vector2i.ZERO else "%d × %d"%[size.x,size.y])
 resolution.select(WINDOW_SIZE_OPTIONS.find(display_window_size))
 resolution.disabled=display_fullscreen
 form.add_child(resolution)
 fullscreen.toggled.connect(func(enabled: bool): resolution.disabled=enabled)
 var vsync:=CheckButton.new()
 vsync.name="DisplayVsync"
 vsync.text="Vertical sync"
 vsync.button_pressed=display_vsync
 form.add_child(vsync)
 var fps_label:=Label.new()
 fps_label.text="Frame rate limit"
 form.add_child(fps_label)
 var fps:=OptionButton.new()
 fps.name="DisplayFps"
 for value in FPS_OPTIONS:
  fps.add_item("Unlimited" if value==0 else "%d FPS"%value)
 fps.select(maxi(0,FPS_OPTIONS.find(display_fps)))
 form.add_child(fps)
 var feedback:=Label.new()
 feedback.name="DisplayFeedback"
 feedback.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 form.add_child(feedback)
 var confirmation:=VBoxContainer.new()
 confirmation.hide()
 panel.add_child(confirmation)
 var notice:=dossier_line(confirmation,loc("Keep this display mode? The previous mode will return in %d seconds.")%DISPLAY_PREVIEW_SECONDS,20)
 notice.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 var keep:=Button.new()
 keep.name="KeepDisplayMode"
 keep.text="Keep changes"
 keep.custom_minimum_size.y=42
 confirmation.add_child(keep)
 var timer:=Timer.new()
 timer.name="DisplayPreviewTimer"
 timer.one_shot=true
 confirmation.add_child(timer)
 var revert:=button(confirmation,"Revert",func(): finish_display_preview.call(false))
 keep.pressed.connect(func(): finish_display_preview.call(true))
 timer.timeout.connect(func(): finish_display_preview.call(false))
 button(form,"Restore defaults",func():
  volume.value=100
  fullscreen.button_pressed=false
  resolution.select(0)
  vsync.button_pressed=true
  fps.select(0))
 var restore_saved_form:=func():
  volume.value=master_volume*100
  fullscreen.button_pressed=display_fullscreen
  resolution.select(WINDOW_SIZE_OPTIONS.find(display_window_size))
  vsync.button_pressed=display_vsync
  fps.select(FPS_OPTIONS.find(display_fps))
 var apply:=button(form,"Apply and save",func():
  var window_size: Vector2i=WINDOW_SIZE_OPTIONS[resolution.selected]
  var mode_changed:=fullscreen.button_pressed!=display_fullscreen or window_size!=display_window_size
  if not mode_changed:
   var saved:=commit_av_settings(volume.value/100.0,fullscreen.button_pressed,window_size,vsync.button_pressed,FPS_OPTIONS[fps.selected])
   if not saved: restore_saved_form.call()
   feedback.text="Settings saved." if saved else "Save failed. Previous settings restored."
   return
  var pending_volume:=volume.value/100.0
  var pending_fullscreen:=fullscreen.button_pressed
  var pending_vsync:=vsync.button_pressed
  var pending_fps: int=FPS_OPTIONS[fps.selected]
  var restore_window:=preview_window_settings(pending_fullscreen,window_size)
  finish_display_preview=func(confirmed: bool):
   timer.stop()
   finish_display_preview=Callable()
   var saved:=confirmed and commit_av_settings(pending_volume,pending_fullscreen,window_size,pending_vsync,pending_fps)
   if not saved:
    restore_window.call()
    restore_saved_form.call()
   confirmation.hide()
   form.show()
   if resolution.disabled:
    fullscreen.grab_focus()
   else:
    resolution.grab_focus()
   feedback.text="Settings saved." if saved else ("Save failed. Previous settings restored." if confirmed else "Previous display mode restored.")
  form.hide()
  confirmation.show()
  revert.grab_focus()
  timer.start(DISPLAY_PREVIEW_SECONDS))
 apply.name="ApplyDisplay"
 button(form,"Back",show_controls)
func preview_window_settings(fullscreen: bool, window_size: Vector2i) -> Callable:
 if DisplayServer.get_name()=="headless":
  return func(): pass
 var previous_mode:=DisplayServer.window_get_mode()
 var previous_size:=DisplayServer.window_get_size()
 var previous_position:=DisplayServer.window_get_position()
 apply_window_settings(fullscreen,window_size)
 return func():
  DisplayServer.window_set_mode(previous_mode)
  if previous_mode==DisplayServer.WINDOW_MODE_WINDOWED:
   DisplayServer.window_set_size(previous_size)
   DisplayServer.window_set_position(previous_position)
func apply_hud_layout() -> void:
 if not is_instance_valid(crosshair):
  return
 var viewport_size:=get_viewport().get_visible_rect().size
 var factor:=AbilityHud.effective_scale(hud_scale,viewport_size)
 if is_instance_valid(practice_hud): practice_hud.layout(viewport_size,factor)
 crosshair.size=Vector2.ONE*40.0*factor
 crosshair.position=(viewport_size-crosshair.size)*0.5
 crosshair.queue_redraw()
 if is_instance_valid(ability_hud):
  ability_hud.hud_scale=hud_scale
  ability_hud.queue_redraw()
 var heading_right:=viewport_size.x-24.0*factor
 if is_instance_valid(floor_map):
  var map_size: Vector2=floor_map.panel_size()
  var map_factor:=minf(factor,(viewport_size.y-128.0*factor)/map_size.y)
  map_factor=minf(map_factor,(viewport_size.x-32.0*factor)/map_size.x)
  floor_map.size=map_size
  floor_map.scale=Vector2.ONE*map_factor
  if floor_map.expanded:
   floor_map.scale=Vector2.ONE*minf(map_factor,(viewport_size.y-224.0*factor)/map_size.y)
   map_factor=floor_map.scale.x
   floor_map.position=(viewport_size-map_size*map_factor)*0.5
  else:
   floor_map.position=Vector2(viewport_size.x-16.0*factor-map_size.x*map_factor,16.0*factor)
  heading_right=floor_map.position.x-16.0*factor
  crosshair.visible=not floor_map.expanded
  floor_map.queue_redraw()
 if is_instance_valid(heading):
  heading.add_theme_font_size_override("font_size",maxi(10,roundi(16*factor)))
  heading.position=Vector2.ONE*24.0*factor
  heading.size=Vector2(maxf(1.0,heading_right-heading.position.x),0)
 if is_instance_valid(prompt):
  prompt.add_theme_font_size_override("font_size",maxi(10,roundi(17*factor)))
  prompt.size=Vector2(minf(460.0*factor,viewport_size.x-48.0*factor),0)
  prompt.position=Vector2((viewport_size.x-prompt.size.x)*0.5,viewport_size.y*0.55)
 if is_instance_valid(feedback_label):
  feedback_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
  feedback_label.add_theme_font_size_override("font_size",maxi(10,roundi(20*factor)))
  feedback_label.size=Vector2(minf(320.0*factor,viewport_size.x-48.0*factor),0)
  feedback_label.position=Vector2((viewport_size.x-feedback_label.size.x)*0.5,viewport_size.y*0.18)
 if is_instance_valid(tutorial_banner):
  tutorial_banner.add_theme_font_size_override("font_size",maxi(11,roundi(17*factor)))
  tutorial_banner.size=Vector2(minf(420.0*factor,viewport_size.x*0.49),0)
  tutorial_banner.position=Vector2((viewport_size.x-tutorial_banner.size.x)*0.5,viewport_size.y-114.0*factor)

func apply_graphics_settings() -> void:
 apply_hud_layout()
 if is_instance_valid(weapon_view): weapon_view.set_reduced_flashes(reduced_flashes)
 if is_instance_valid(crosshair): crosshair.set_feedback(hit_timer>0.0,reduced_flashes)
 if not is_instance_valid(world):
  return
 for node in world.get_children():
  if node is WorldEnvironment:
   node.environment.fog_enabled=in_run and geometry_version>=3 and sector==3 and graphics_fog
   node.environment.ambient_light_energy=(0.7 if in_run else (RangeArt.AMBIENT if practice_mode else 0.40))*graphics_brightness
  elif node is DirectionalLight3D:
   node.shadow_enabled=graphics_shadows
 for accent in world.find_children("*","SpotLight3D",true,false):
  (accent as SpotLight3D).shadow_enabled=graphics_shadows
 if is_instance_valid(player):
  player.flashlight.shadow_enabled=graphics_shadows
  if reduced_motion:
   player.recoil_offset=0.0
   player.camera.rotation.x=player.pitch
const GRAPHICS_PRESET_NAMES=["Safe (shadows and fog off)","Balanced (shadows and fog on)","Custom"]
func graphics_preset_index(shadows: bool,fog: bool) -> int:
 return 0 if not shadows and not fog else (1 if shadows and fog else 2)
func graphics_preset_selector(panel: VBoxContainer,selected: int,allow_custom: bool) -> OptionButton:
 dossier_line(panel,"Graphics preset",16)
 var selector:=OptionButton.new()
 selector.name="GraphicsPreset"
 for i in range(3 if allow_custom else 2):
  selector.add_item(GRAPHICS_PRESET_NAMES[i])
 selector.select(selected)
 panel.add_child(selector)
 return selector
func show_graphics_settings() -> void:
 var panel:=settings_panel("GRAPHICS / ACCESSIBILITY")
 var preset:=graphics_preset_selector(panel,graphics_preset_index(graphics_shadows,graphics_fog),true)

 var shadows:=CheckButton.new()
 shadows.name="GraphicsShadows"
 shadows.text="Dynamic shadows"
 shadows.button_pressed=graphics_shadows
 panel.add_child(shadows)
 var fog:=CheckButton.new()
 fog.name="GraphicsFog"
 fog.text="Forest fog"
 fog.button_pressed=graphics_fog
 panel.add_child(fog)
 preset.item_selected.connect(func(index: int):
  if index<2:
   shadows.set_pressed_no_signal(index==1)
   fog.set_pressed_no_signal(index==1))
 shadows.toggled.connect(func(_enabled: bool): preset.select(graphics_preset_index(shadows.button_pressed,fog.button_pressed)))
 fog.toggled.connect(func(_enabled: bool): preset.select(graphics_preset_index(shadows.button_pressed,fog.button_pressed)))
 var bright_label:=dossier_line(panel,loc("Ambient brightness: %d%%")%int(graphics_brightness*100),16)
 var brightness:=HSlider.new()
 brightness.name="GraphicsBrightness"
 brightness.min_value=65
 brightness.max_value=150
 brightness.step=5
 brightness.value=graphics_brightness*100
 panel.add_child(brightness)
 brightness.value_changed.connect(func(value: float): bright_label.text=loc("Ambient brightness: %d%%")%int(value))
 var motion:=CheckButton.new()
 motion.name="ReducedMotion"
 motion.text="Reduce camera and weapon recoil motion"
 motion.button_pressed=reduced_motion
 panel.add_child(motion)
 var scale_label:=dossier_line(panel,loc("HUD scale: %d%%")%roundi(hud_scale*100),16)
 var hud_slider:=HSlider.new()
 hud_slider.name="HudScale"
 hud_slider.min_value=75
 hud_slider.max_value=150
 hud_slider.step=5
 hud_slider.value=hud_scale*100
 panel.add_child(hud_slider)
 hud_slider.value_changed.connect(func(value: float): scale_label.text=loc("HUD scale: %d%%")%roundi(value))
 var flashes:=CheckButton.new()
 flashes.name="ReducedFlashes"
 flashes.text="Reduce muzzle and hit-marker flashes"
 flashes.button_pressed=reduced_flashes
 panel.add_child(flashes)
 var feedback:=Label.new()
 panel.add_child(feedback)
 button(panel,"Restore defaults",func():
  shadows.set_pressed_no_signal(true)
  fog.set_pressed_no_signal(true)
  preset.select(1)
  brightness.value=100
  motion.button_pressed=false
  hud_slider.value=100
  flashes.button_pressed=false)
 var apply:=button(panel,"Apply and save",func():
  var previous: Array=[graphics_shadows,graphics_fog,reduced_motion,graphics_brightness,hud_scale,reduced_flashes]
  graphics_shadows=shadows.button_pressed
  graphics_fog=fog.button_pressed
  graphics_brightness=brightness.value/100.0
  reduced_motion=motion.button_pressed
  hud_scale=hud_slider.value/100.0
  reduced_flashes=flashes.button_pressed
  if save_controls():
   apply_graphics_settings()
   feedback.text="Settings saved."
  else:
   graphics_shadows=previous[0]
   graphics_fog=previous[1]
   reduced_motion=previous[2]
   graphics_brightness=previous[3]
   hud_scale=previous[4]
   reduced_flashes=previous[5]
   shadows.set_pressed_no_signal(graphics_shadows)
   fog.set_pressed_no_signal(graphics_fog)
   preset.select(graphics_preset_index(graphics_shadows,graphics_fog))
   brightness.value=graphics_brightness*100
   motion.set_pressed_no_signal(reduced_motion)
   hud_slider.value=hud_scale*100
   flashes.set_pressed_no_signal(reduced_flashes)
   feedback.text="Save failed; previous settings retained.")
 apply.name="ApplyGraphics"
 button(panel,"Back",show_controls)
func load_controls() -> void:
 var cfg:=ConfigFile.new()
 if cfg.load(settings_path)!=OK:
  return
 ui_language=UiLocale.normalize(cfg.get_value("interface","language","en"))
 apply_language(ui_language)
 var first: Variant=cfg.get_value("onboarding","complete",true)
 if first is bool: first_launch_complete=first
 var fov: Variant=cfg.get_value("controls","fov",75.0)
 var sensitivity: Variant=cfg.get_value("controls","sensitivity",1.0)
 var invert: Variant=cfg.get_value("controls","invert_y",false)
 if (fov is float or fov is int) and is_finite(float(fov)):
  control_fov=clampf(float(fov),60.0,110.0)
 if (sensitivity is float or sensitivity is int) and is_finite(float(sensitivity)):
  control_sensitivity=clampf(float(sensitivity),0.25,3.0)
 if invert is bool:
  control_invert=invert
 var crouch_mode: Variant=cfg.get_value("controls","toggle_crouch",false)
 var aim_mode: Variant=cfg.get_value("controls","toggle_aim",false)
 var sprint_mode: Variant=cfg.get_value("controls","toggle_sprint",false)
 if crouch_mode is bool: control_toggle_crouch=crouch_mode
 if aim_mode is bool: control_toggle_aim=aim_mode
 if sprint_mode is bool: control_toggle_sprint=sprint_mode
 var keys: Variant=cfg.get_value("controls","keys",DEFAULT_KEYS)
 control_keys=migrate_bindings(keys)
 var volume: Variant=cfg.get_value("audio","master",1.0)
 if (volume is int or volume is float) and is_finite(float(volume)):
  master_volume=clampf(float(volume),0.0,1.0)
 var fullscreen: Variant=cfg.get_value("display","fullscreen",false)
 var window_size: Variant=cfg.get_value("display","window_size",Vector2i.ZERO)
 var vsync: Variant=cfg.get_value("display","vsync",true)
 var fps: Variant=cfg.get_value("display","fps",0)
 if fullscreen is bool: display_fullscreen=fullscreen
 display_window_size=window_size if window_size is Vector2i and window_size in WINDOW_SIZE_OPTIONS else Vector2i.ZERO
 if vsync is bool: display_vsync=vsync
 if fps is int and fps in FPS_OPTIONS: display_fps=fps
 var shadows: Variant=cfg.get_value("display","shadows",true)
 var fog: Variant=cfg.get_value("display","fog",true)
 var motion: Variant=cfg.get_value("accessibility","reduced_motion",false)
 var scale_value: Variant=cfg.get_value("accessibility","hud_scale",1.0)
 hud_scale=clampf(float(scale_value),0.75,1.5) if (scale_value is int or scale_value is float) and is_finite(float(scale_value)) else 1.0
 var flash_value: Variant=cfg.get_value("accessibility","reduced_flashes",false)
 reduced_flashes=flash_value if flash_value is bool else false
 var brightness: Variant=cfg.get_value("display","ambient_brightness",1.0)
 if (brightness is float or brightness is int) and is_finite(float(brightness)):
  graphics_brightness=clampf(float(brightness),0.65,1.5)
 if shadows is bool: graphics_shadows=shadows
 if fog is bool: graphics_fog=fog
 if motion is bool: reduced_motion=motion
func save_controls() -> bool:
 var cfg:=ConfigFile.new()
 cfg.set_value("controls","fov",control_fov)
 cfg.set_value("controls","sensitivity",control_sensitivity)
 cfg.set_value("controls","invert_y",control_invert)
 cfg.set_value("controls","toggle_crouch",control_toggle_crouch)
 cfg.set_value("controls","toggle_aim",control_toggle_aim)
 cfg.set_value("controls","toggle_sprint",control_toggle_sprint)
 cfg.set_value("controls","keys",control_keys)
 cfg.set_value("audio","master",master_volume)
 cfg.set_value("display","fullscreen",display_fullscreen)
 cfg.set_value("display","window_size",display_window_size)
 cfg.set_value("display","vsync",display_vsync)
 cfg.set_value("display","fps",display_fps)
 cfg.set_value("display","shadows",graphics_shadows)
 cfg.set_value("display","fog",graphics_fog)
 cfg.set_value("accessibility","reduced_motion",reduced_motion)
 cfg.set_value("accessibility","hud_scale",hud_scale)
 cfg.set_value("accessibility","reduced_flashes",reduced_flashes)
 cfg.set_value("display","ambient_brightness",graphics_brightness)
 cfg.set_value("onboarding","complete",first_launch_complete)
 cfg.set_value("interface","language",ui_language)
 var temp:=settings_path+".tmp"
 if cfg.save(temp)!=OK:
  return false
 return DirAccess.rename_absolute(ProjectSettings.globalize_path(temp),ProjectSettings.globalize_path(settings_path))==OK
func apply_controls() -> void:
 if is_instance_valid(player):
  player.base_fov=control_fov
  player.mouse_sensitivity=control_sensitivity
  player.invert_mouse_y=control_invert
  if player.toggle_crouch!=control_toggle_crouch: player.crouch_latched=false
  if player.toggle_aim!=control_toggle_aim: player.aim_latched=false
  if player.toggle_sprint!=control_toggle_sprint: player.sprint_latched=false
  player.toggle_crouch=control_toggle_crouch
  player.toggle_aim=control_toggle_aim
  player.toggle_sprint=control_toggle_sprint
var world: Node3D
var player: Player
var ui: CanvasLayer
var prompt: Label
var heading: Label
var crosshair: HitReticle
var stations: Array[Node3D] = []
var status: String = ""
var in_run: bool = false
var practice_mode: bool=false
var practice_return: Dictionary={}
var practice_hud: PracticeHud
var tutorial_active: bool=false
var tutorial_step: int=0
var tutorial_origin: Vector3=Vector3.ZERO
var tutorial_reloads: int=0
var tutorial_run: Run
var tutorial_shop: Shop
var tutorial_pedestals: Array[Pedestal]=[]
var tutorial_research_done: bool=false
var tutorial_airlock: StaticBody3D
var tutorial_airlock_open: bool=false
const TUTORIAL_AIRLOCK:=Vector3(6.9,1.3,8.4)
const TUTORIAL_TOTAL:=10
var practice_ids: Array[String]=[]
var practice_targets: Array[Enemy]=[]
var practice_damage: int=0
var practice_elapsed: float=0.0
var course_step: int=0
var course_time: float=0.0
var course_best: float=0.0
const COURSE_X: float=6.8
const COURSE_NAMES=["Start line","Jump hurdle","Crouch tunnel","Climb ramp","Finish","Complete"]
var ended: bool = false
var weapon: Weapon = Weapon.new()
var hp: int = 100
var armor: int = 25
var kills: int = 0
var remaining: int = 0
var elapsed: float = 0.0
var hit_timer: float = 0.0
var gates: Dictionary = {}
var card_gates: Dictionary={}
var bonus_caches: Dictionary={}
var rule_caches: Dictionary={}
var rule_cache_enabled: bool=false
var extra_cache: Cache
var starter_offer: String=""
var starter_pedestal: Pedestal
var card_gate_labels: Dictionary={}
var card_gate_tweens: Dictionary={}
func _ready() -> void:
 can_save = store.load_profile(profile)
 ui_translation=UiLocale.make_translation()
 TranslationServer.add_translation(ui_translation)
 apply_language(ui_language)
 load_controls()
 apply_av_settings()
 apply_window_settings(display_fullscreen,display_window_size,display_window_size!=Vector2i.ZERO)
 install_bindings()
 get_viewport().size_changed.connect(apply_hud_layout)
 if first_launch_complete:
  show_menu()
 else:
  show_first_launch()
func _exit_tree() -> void:
 if ui_translation!=null:
  TranslationServer.remove_translation(ui_translation)
func clear_scene() -> void:
 cancel_h02_xp()
 h02_pending_visual=null
 workshop_xp.clear_receipt()
 h02_mouse_started=false
 if finish_display_preview.is_valid():
  finish_display_preview.call(false)
 binding_capture=""
 binding_buttons.clear()
 binding_feedback=null
 practice_mode=false
 practice_return={}
 practice_hud=null
 tutorial_active=false
 tutorial_step=0
 tutorial_reloads=0
 tutorial_run=null
 tutorial_shop=null
 tutorial_pedestals.clear()
 tutorial_research_done=false
 tutorial_airlock=null
 tutorial_airlock_open=false
 practice_ids.clear()
 practice_targets.clear()
 practice_ladder=null
 practice_platform=null
 practice_damage=0
 practice_elapsed=0.0
 course_step=0
 course_time=0.0
 course_best=0.0
 paused=false
 hub_station_overlay=null
 station_hud_hidden.clear()
 pause_overlay=null
 pause_settings_panel=null
 build_overlay=null
 weapon_view=null
 fire_blocked=false
 dry_timer=0.0
 if is_instance_valid(world):
  remove_child(world)
  world.queue_free()
 if is_instance_valid(ui):
  remove_child(ui)
  ui.queue_free()
 world = null
 player = null
 prompt = null
 crosshair = null
 heading = null
 ability_hud=null
 tutorial_banner=null
 feedback_label=null
 stations.clear()
 for tween in card_gate_tweens.values():
  if tween.is_valid():
   tween.kill()
 card_gate_tweens.clear()
 card_gates.clear()
 bonus_caches.clear()
 rule_caches.clear()
 rule_cache_enabled=false
 extra_cache=null
 starter_offer=""
 starter_pedestal=null
 card_gate_labels.clear()
 gates.clear()
 pedestals.clear()
 choice_pedestals.clear()
 card_choice=null
 services=null
 service_bodies.clear()
 clear_confirmation()
 regen_delay=5.0
 regen_clock=0.0
 shop = null
 bonus_shops.clear()
 bonus_pedestals.clear()
 bonus_fortunes.clear()
 bonus_wheels.clear()
 fortune = null
 wheel = null
 run_state = null
 layout=null
 floor_map=null
 boss_gate=null
 exit_gate=null
 boss_encounter=null
 exploration=null
 exploration_ladder=null
 exploration_steps.clear()
 exploration_vent.clear()
 practice_steps.clear()
 secret_panel=null
 secret_terminal=null
 vault_gate=null
 key_terminal=null
 vault_terminal=null
 electrical_zones.clear()
 visited.clear()
 cleared.clear()
 room_enemies.clear()
 navigation_rooms.clear()
 world_events.clear()
 event_bodies.clear()
 event_enemies.clear()
 event_markers.clear()
 caches.clear()
 current_room=-1
 supply_used=false
func make_ui() -> VBoxContainer:
 ui = CanvasLayer.new()
 add_child(ui)
 var panel := VBoxContainer.new()
 panel.theme=BunkerStyle.theme()
 panel.position = Vector2(32,32)
 ui.add_child(panel)
 return panel
func screen_backdrop(panel: VBoxContainer) -> void:
 var backdrop:=ColorRect.new()
 backdrop.color=BunkerStyle.PANEL
 backdrop.size=get_viewport().get_visible_rect().size
 backdrop.mouse_filter=Control.MOUSE_FILTER_IGNORE
 ui.add_child(backdrop)
 ui.move_child(backdrop,0)
 panel.position=Vector2(get_viewport().get_visible_rect().size.x*0.5-220,get_viewport().get_visible_rect().size.y*0.17)
 panel.custom_minimum_size.x=440
 panel.add_theme_constant_override("separation",10)
func button(panel: VBoxContainer,title: String,callback: Callable) -> Button:
 var b := Button.new()
 b.text = loc(title)
 b.custom_minimum_size = Vector2(260,42)
 b.pressed.connect(callback)
 panel.add_child(b)
 return b
func menu_scroll_panel(width: float=440.0) -> VBoxContainer:
 ui=CanvasLayer.new()
 add_child(ui)
 var background:=ColorRect.new()
 background.color=BunkerStyle.PANEL
 background.theme=BunkerStyle.theme()
 ui.add_child(background)
 background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 var scroll:=ScrollContainer.new()
 background.add_child(scroll)
 scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 scroll.offset_left=16
 scroll.offset_right=-16
 scroll.offset_top=20
 scroll.offset_bottom=-20
 scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
 var centered:=CenterContainer.new()
 centered.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 scroll.add_child(centered)
 var panel:=VBoxContainer.new()
 panel.custom_minimum_size.x=minf(width,get_viewport().get_visible_rect().size.x-52)
 panel.add_theme_constant_override("separation",8)
 centered.add_child(panel)
 return panel
func apply_language(locale: String) -> void:
 TranslationServer.set_locale(UiLocale.normalize(locale))
 if tutorial_active and tutorial_shop!=null:
  update_tutorial_shop()
func loc(source: String) -> String:
 return UiLocale.message(TranslationServer.get_locale(),source)
func language_selector(panel: VBoxContainer,selected_language: String) -> OptionButton:
 var selector:=OptionButton.new()
 selector.name="LanguageChoice"
 for name_value in UiLocale.NAMES:
  selector.add_item(name_value)
 selector.select(maxi(0,UiLocale.IDS.find(selected_language)))
 dossier_line(panel,"Language",16)
 panel.add_child(selector)
 return selector
func change_language(locale: String) -> bool:
 if locale not in UiLocale.IDS:
  return false
 var previous:=ui_language
 ui_language=locale
 if save_controls():
  apply_language(ui_language)
  return true
 ui_language=previous
 apply_language(previous)
 return false
func show_language_settings() -> void:
 var panel:=settings_panel("LANGUAGE")
 var selector:=language_selector(panel,ui_language)
 dossier_line(panel,"Language applies to menus, settings and training. Expedition content is still being translated.",16)
 var feedback:=dossier_line(panel,"",16)
 feedback.name="LanguageFeedback"
 var apply:=button(panel,"Apply and save",func():
  var chosen: String=UiLocale.IDS[selector.selected]
  if change_language(chosen):
   feedback.text="Settings saved."
  else:
   selector.select(UiLocale.IDS.find(ui_language))
   feedback.text="Save failed; previous settings retained.")
 apply.name="ApplyLanguage"
 button(panel,"Back",show_controls)
func show_first_launch() -> void:
 clear_scene()
 in_run=false
 ended=false
 Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
 var panel:=menu_scroll_panel()
 dossier_line(panel,"WELCOME TO FAULT BELOW",28)
 var language:=language_selector(panel,ui_language)
 var preset:=graphics_preset_selector(panel,0,false)
 dossier_line(panel,"Choose the safe preset for lower graphics load. You can change it later.",15)
 dossier_line(panel,"Solo is offline. Use the guided range to learn the controls without spending resources or changing your expedition.",16)
 var volume_label:=dossier_line(panel,loc("Master volume: %d%%")%int(master_volume*100),16)
 var volume:=HSlider.new()
 volume.name="FirstVolume"
 volume.min_value=0
 volume.max_value=100
 volume.step=1
 volume.value=master_volume*100
 panel.add_child(volume)
 volume.value_changed.connect(func(value: float): volume_label.text=loc("Master volume: %d%%")%int(value))
 var bright_label:=dossier_line(panel,loc("Ambient brightness: %d%%")%int(graphics_brightness*100),16)
 var brightness:=HSlider.new()
 brightness.name="FirstBrightness"
 brightness.min_value=65
 brightness.max_value=150
 brightness.step=5
 brightness.value=graphics_brightness*100
 panel.add_child(brightness)
 brightness.value_changed.connect(func(value: float): bright_label.text=loc("Ambient brightness: %d%%")%int(value))
 var notice:=dossier_line(panel,"Safe display defaults: windowed, VSync on, FOV 75°.",15)
 var finish:=func(training: bool):
  var old: Array=[master_volume,graphics_brightness,first_launch_complete,ui_language,graphics_shadows,graphics_fog]
  graphics_shadows=preset.selected==1
  graphics_fog=preset.selected==1
  ui_language=UiLocale.IDS[language.selected]
  master_volume=volume.value/100.0
  graphics_brightness=brightness.value/100.0
  first_launch_complete=true
  if not save_controls():
   master_volume=old[0]
   graphics_brightness=old[1]
   first_launch_complete=old[2]
   ui_language=old[3]
   graphics_shadows=old[4]
   graphics_fog=old[5]
   apply_language(ui_language)
   language.select(UiLocale.IDS.find(ui_language))
   volume_label.text=loc("Master volume: %d%%")%int(volume.value)
   bright_label.text=loc("Ambient brightness: %d%%")%int(brightness.value)
   notice.text="Could not save preferences. Retry, or continue without saving."
   return
  apply_language(ui_language)
  apply_av_settings()
  if training: open_tutorial()
  else: show_menu()
 button(panel,"Save and start guided training",func(): finish.call(true)).name="FirstTraining"
 button(panel,"Save and skip training",func(): finish.call(false)).name="FirstSkip"
 language.item_selected.connect(func(index: int):
  apply_language(UiLocale.IDS[index])
  volume_label.text=loc("Master volume: %d%%")%int(volume.value)
  bright_label.text=loc("Ambient brightness: %d%%")%int(brightness.value))
 button(panel,"Continue without saving",func():
  apply_language(ui_language)
  show_menu())
func build_title_backdrop() -> void:
 # Render the same bunker as the playable hub, without a player, HUD or run state.
 world=Node3D.new()
 world.name="TitleBunker"
 world.process_mode=Node.PROCESS_MODE_DISABLED
 add_child(world)
 var env:=WorldEnvironment.new()
 var lighting:=Environment.new()
 lighting.background_mode=Environment.BG_COLOR
 lighting.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.environment=lighting
 world.add_child(env)
 var fill:=DirectionalLight3D.new()
 fill.rotation_degrees=Vector3(-55,-35,0)
 world.add_child(fill)
 build_bunker_hub(lighting,fill)
 var camera:=Camera3D.new()
 camera.name="TitleCamera"
 camera.fov=57
 camera.position=Vector3(0.04,1.61,3.42)
 # Keep the expedition door and floor markings clear of the terminal.
 var frame:=func():
  var width:=get_viewport().get_visible_rect().size.x
  camera.rotation_degrees=Vector3(-2.2,lerpf(12.0,4.0,clampf((width-800.0)/480.0,0.0,1.0)),0)
 world.add_child(camera)
 frame.call()
 get_viewport().size_changed.connect(frame)
 camera.tree_exiting.connect(func(): get_viewport().size_changed.disconnect(frame))
 camera.make_current()

func show_menu(message: String="") -> void:
 clear_scene()
 in_run=false
 ended=false
 Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
 build_title_backdrop()
 ui=CanvasLayer.new()
 add_child(ui)
 var panel:=TitleTerminal.panel(ui)
 TitleTerminal.label(panel,loc("COMMAND TERMINAL   /   01"),12,BunkerStyle.GREEN)
 TitleTerminal.label(panel,"FAULT BELOW",31)
 TitleTerminal.rule(panel)
 TitleTerminal.label(panel,loc("XP: %d | Blueprints: %d")%[profile.xp,profile.unlocked.size()],14,TitleTerminal.Muted,true)
 TitleTerminal.section(panel,loc("DEPLOYMENT"))
 if not can_save:
  TitleTerminal.label(panel,store.error,14,BunkerStyle.AMBER,true)
 if not message.is_empty():
  TitleTerminal.label(panel,message,14,BunkerStyle.AMBER,true)
 var first: Button
 if not profile.checkpoint.is_empty():
  var valid:=Checkpoint.valid(profile.checkpoint)
  var saved:=loc("Checkpoint: sector %d / %d | Seed %d")%[profile.checkpoint.sector,SECTORS,profile.checkpoint.seed] if valid else loc("Checkpoint invalid — cannot resume.")
  var summary:=TitleTerminal.label(panel,saved,14,BunkerStyle.AMBER,true)
  summary.name="CheckpointSummary"
  if valid:
   summary.tooltip_text=loc("Safe-room snapshot; resumes saved room and transactions.") if profile.checkpoint.has("world") else loc("Resumes at sector entrance; later actions are lost.")
  if valid and can_save:
   first=TitleTerminal.action(panel,"ResumeExpedition",loc("Continue expedition"),resume_checkpoint,true)
  var replace:=TitleTerminal.action(panel,"ReplaceExpedition",loc("New expedition..."),func(): show_briefing(false,true),first==null and can_save)
  replace.disabled=not can_save
  if first==null and not replace.disabled:
   first=replace
  TitleTerminal.action(panel,"EnterHub",loc("Enter hub"),func(): build_world(false)).tooltip_text=loc("Prepare in the hub without changing your checkpoint.")
  var discard:=TitleTerminal.action(panel,"DiscardCheckpoint",loc("Discard checkpoint..."),func(): pass)
  discard.disabled=not can_save
  var confirmation:=VBoxContainer.new()
  confirmation.hide()
  panel.add_child(confirmation)
  TitleTerminal.action(confirmation,"ConfirmDiscard",loc("Confirm discard (no XP)"),func():
   if discard_checkpoint():
    show_menu.call_deferred()
   else:
    summary.text=loc("SAVE FAILED"))
  var cancel:=TitleTerminal.action(confirmation,"CancelDiscard",loc("Keep checkpoint"),func():
   confirmation.hide()
   discard.show()
   discard.grab_focus())
  discard.pressed.connect(func():
   discard.hide()
   confirmation.show()
   cancel.grab_focus())
 else:
  first=TitleTerminal.action(panel,"EnterHub",loc("Enter hub"),func(): build_world(false),true)
  TitleTerminal.action(panel,"NewExpedition",loc("New expedition"),func(): show_briefing(false))
 TitleTerminal.rule(panel)
 TitleTerminal.section(panel,loc("PREPARATION & RECORDS"))
 var links:=TitleTerminal.grid(panel)
 var training:=TitleTerminal.action(links,"OpenTraining",loc("Training range"),open_practice)
 TitleTerminal.action(links,"OpenGuided",loc("Guided training"),open_tutorial)
 TitleTerminal.action(links,"OpenArchive",loc("Field archive"),open_menu_archive)
 TitleTerminal.action(links,"OpenChallenges",loc("Challenges"),show_challenges)
 TitleTerminal.action(links,"OpenRecords",loc("Expedition records"),show_history)
 TitleTerminal.action(links,"OpenSettings",loc("Settings"),show_controls)
 TitleTerminal.action(links,"OpenModelLibrary",loc("Model library"),show_model_library)
 TitleTerminal.rule(panel)
 var footer:=HBoxContainer.new()
 footer.add_theme_constant_override("separation",20)
 panel.add_child(footer)
 var build:=TitleTerminal.label(footer,"0.5g   /   "+loc("OFFLINE"),12,TitleTerminal.Muted)
 build.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 build.size_flags_vertical=Control.SIZE_SHRINK_CENTER
 var quit:=TitleTerminal.action(footer,"QuitGame",loc("Quit"),func(): get_tree().quit())
 quit.size_flags_horizontal=Control.SIZE_SHRINK_END
 (first if first!=null else training).grab_focus()

func show_model_library() -> void:
 var panel:=settings_panel(loc("MODEL LIBRARY"))
 dossier_line(panel,loc("Reusable game meshes. Preview R-03 without changing your expedition."),15)
 for id in ModelLibrary.ITEMS:
  var entry: Dictionary=ModelLibrary.ITEMS[id]
  var label: String=entry.ru if ui_language=="ru" else entry.name
  dossier_line(panel,"%s  /  %s" % [str(entry.group).to_upper(),label],15)
 button(panel,"Inspect R-03",func():
  var err:=get_tree().change_scene_to_file(ModelLibrary.PREVIEW)
  if err!=OK: show_menu(loc("R-03 preview could not be opened."))).name="InspectR03"
 button(panel,"Back",show_menu)

func show_controls() -> void:
 var panel:=settings_panel("CONTROLS")
 var fov_label:=Label.new()
 panel.add_child(fov_label)
 var fov_slider:=HSlider.new()
 fov_slider.name="ControlFOV"
 fov_slider.min_value=60
 fov_slider.max_value=110
 fov_slider.step=1
 fov_slider.value=control_fov
 panel.add_child(fov_slider)
 var sensitivity_label:=Label.new()
 panel.add_child(sensitivity_label)
 var sensitivity_slider:=HSlider.new()
 sensitivity_slider.name="ControlSensitivity"
 sensitivity_slider.min_value=0.25
 sensitivity_slider.max_value=3.0
 sensitivity_slider.step=0.05
 sensitivity_slider.value=control_sensitivity
 panel.add_child(sensitivity_slider)
 var invert_check:=CheckButton.new()
 invert_check.name="ControlInvert"
 invert_check.text="Invert vertical mouse"
 invert_check.button_pressed=control_invert
 panel.add_child(invert_check)
 var crouch_check:=CheckButton.new()
 crouch_check.name="ToggleCrouch"
 crouch_check.text="Toggle crouch (off = hold)"
 crouch_check.button_pressed=control_toggle_crouch
 panel.add_child(crouch_check)
 var aim_check:=CheckButton.new()
 aim_check.name="ToggleAim"
 aim_check.text="Toggle aiming (off = hold)"
 aim_check.button_pressed=control_toggle_aim
 panel.add_child(aim_check)
 var sprint_check:=CheckButton.new()
 sprint_check.name="ToggleSprint"
 sprint_check.text="Toggle sprint (off = hold)"
 sprint_check.button_pressed=control_toggle_sprint
 panel.add_child(sprint_check)
 var feedback:=Label.new()
 panel.add_child(feedback)
 var refresh:=func():
  fov_label.text=loc("Vertical FOV: %d degrees")%int(fov_slider.value)
  sensitivity_label.text=loc("Mouse sensitivity: %.2fx")%sensitivity_slider.value
 refresh.call()
 fov_slider.value_changed.connect(func(_value: float): refresh.call())
 sensitivity_slider.value_changed.connect(func(_value: float): refresh.call())
 var reset_button:=button(panel,"Restore defaults",func():
  fov_slider.value=75
  sensitivity_slider.value=1
  invert_check.button_pressed=false
  crouch_check.button_pressed=false
  aim_check.button_pressed=false
  sprint_check.button_pressed=false)
 reset_button.name="ResetControls"
 var apply_button:=button(panel,"Apply and save",func():
  var old_fov:=control_fov
  var old_sensitivity:=control_sensitivity
  var old_invert:=control_invert
  var old_modes: Array=[control_toggle_crouch,control_toggle_aim,control_toggle_sprint]
  control_fov=fov_slider.value
  control_sensitivity=sensitivity_slider.value
  control_invert=invert_check.button_pressed
  control_toggle_crouch=crouch_check.button_pressed
  control_toggle_aim=aim_check.button_pressed
  control_toggle_sprint=sprint_check.button_pressed
  if save_controls():
   apply_controls()
   feedback.text="Settings saved."
  else:
   control_fov=old_fov
   control_sensitivity=old_sensitivity
   control_invert=old_invert
   control_toggle_crouch=old_modes[0]
   control_toggle_aim=old_modes[1]
   control_toggle_sprint=old_modes[2]
   feedback.text="Save failed; previous settings retained.")
 apply_button.name="ApplyControls"
 button(panel,"Key bindings",show_bindings)
 button(panel,"Audio / display",show_av_settings)
 button(panel,"Graphics / accessibility",show_graphics_settings)
 button(panel,"Language",show_language_settings)
 button(panel,"Back",settings_back)
func close_pause_settings() -> void:
 if finish_display_preview.is_valid():
  finish_display_preview.call(false)
 binding_capture=""
 binding_buttons.clear()
 binding_feedback=null
 if is_instance_valid(pause_settings_panel):
  pause_settings_panel.hide()
  pause_settings_panel.queue_free()
 pause_settings_panel=null
 if is_instance_valid(pause_overlay):
  pause_overlay.show()
func settings_panel(title_text: String) -> VBoxContainer:
 if not paused or not is_instance_valid(pause_overlay):
  clear_scene()
  in_run=false
  ended=false
  Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
  var menu_panel:=menu_scroll_panel(880.0)
  dossier_line(menu_panel,title_text,28)
  return menu_panel
 close_pause_settings()
 pause_overlay.hide()
 var backdrop:=ColorRect.new()
 backdrop.color=Color(0.055,0.085,0.09)
 ui.add_child(backdrop)
 backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 pause_settings_panel=backdrop
 var scroll:=ScrollContainer.new()
 backdrop.add_child(scroll)
 scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 scroll.offset_left=24
 scroll.offset_top=24
 scroll.offset_right=-24
 scroll.offset_bottom=-24
 var panel:=VBoxContainer.new()
 panel.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 scroll.add_child(panel)
 dossier_line(panel,title_text,28)
 return panel
func settings_back() -> void:
 if paused:
  close_pause_settings()
 else:
  show_menu()
func records_panel(title_text: String) -> VBoxContainer:
 clear_scene()
 in_run=false
 ended=false
 Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
 var panel:=make_ui()
 screen_backdrop(panel)
 var viewport:=get_viewport().get_visible_rect().size
 var width:=minf(880,viewport.x-48)
 panel.position=Vector2((viewport.x-width)*0.5,32)
 panel.custom_minimum_size.x=width
 dossier_line(panel,title_text,28,Color(0.82,0.91,0.90))
 return panel
# Station menus stay in the bunker. Rebuilding the world on Back used to
# reset the player's pose, browsed class, and flashlight even without a purchase.
func hub_station_panel(width: float) -> VBoxContainer:
 if not is_instance_valid(world) or not is_instance_valid(player) or not is_instance_valid(ui) or in_run or practice_mode or paused or ended:
  return null
 if is_instance_valid(hub_station_overlay):
  ui.remove_child(hub_station_overlay)
  hub_station_overlay.queue_free()
 else:
  clear_confirmation()
  for child: Node in ui.get_children():
   if child is Control and child.visible:
    station_hud_hidden.append(child)
    child.hide()
  player.active=false
  player.velocity=Vector3.ZERO
 Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
 var overlay:=ColorRect.new()
 overlay.name="HubStationOverlay"
 overlay.color=Color(0.028,0.043,0.045,0.71)
 overlay.theme=BunkerStyle.theme()
 ui.add_child(overlay)
 overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 hub_station_overlay=overlay
 var scroll:=ScrollContainer.new()
 overlay.add_child(scroll)
 scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 scroll.offset_left=16
 scroll.offset_right=-16
 scroll.offset_top=14
 scroll.offset_bottom=-14
 scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
 var centered:=CenterContainer.new()
 centered.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 centered.size_flags_vertical=Control.SIZE_EXPAND_FILL
 scroll.add_child(centered)
 var plate:=PanelContainer.new()
 plate.add_theme_stylebox_override("panel",BunkerStyle.surface(Color("#172224"),Color("#59706b"),16))
 centered.add_child(plate)
 var panel:=VBoxContainer.new()
 panel.name="HubStationPanel"
 panel.add_theme_constant_override("separation",8)
 plate.add_child(panel)
 var resize:=func(): panel.custom_minimum_size.x=minf(width,maxf(260.0,scroll.size.x-56.0))
 scroll.resized.connect(resize)
 resize.call()
 return panel

func close_hub_station_panel() -> void:
 if not is_instance_valid(hub_station_overlay):
  return
 ui.remove_child(hub_station_overlay)
 hub_station_overlay.queue_free()
 hub_station_overlay=null
 for control: Control in station_hud_hidden:
  if is_instance_valid(control):
   control.show()
 station_hud_hidden.clear()
 briefing_from_hub=false
 archive_from_hub=false
 player.active=true
 fire_blocked=true
 Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
 apply_hud_layout()

func show_briefing(from_hub: bool=false,replace_existing: bool=false) -> void:
 briefing_from_hub=from_hub
 var replacing:=replace_existing and not profile.checkpoint.is_empty()
 var panel:=hub_station_panel(660) if from_hub else null
 if panel==null:
  clear_scene()
  in_run=false
  ended=false
  Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
  panel=menu_scroll_panel(660)
 BunkerStyle.frame(panel,loc("AIRLOCK 01"))
 dossier_line(panel,"EXPEDITION BRIEFING",29)
 dossier_line(panel,"Choose class, risk level and seed. Permanent research determines available loot.",17)
 if from_hub and not profile.checkpoint.is_empty() and Checkpoint.valid(profile.checkpoint) and can_save:
  var resume:=button(panel,"Continue expedition",resume_checkpoint)
  resume.name="ResumeFromAirlock"
  resume.theme_type_variation="BunkerPrimary"
  dossier_line(panel,loc("Checkpoint: sector %d / %d | Seed %d")%[profile.checkpoint.sector,SECTORS,profile.checkpoint.seed],15)
 dossier_line(panel,"CLASS",13,BunkerStyle.GREEN)
 var class_select:=OptionButton.new()
 class_select.name="ClassChoice"
 var available: Array[String]=[]
 for id in Classes.IDS:
  if profile.class_available(id):
   available.append(id)
   class_select.add_item(loc(str(Classes.spec(id)[0])))
 class_select.select(maxi(0,available.find(profile.selected_class)))
 panel.add_child(class_select)
 var class_details:=dossier_line(panel,"",16)
 var update_class:=func():
  var spec: Array=Classes.spec(available[class_select.selected])
  class_details.text=loc("%d HP / %d armor / %.1f m/s / %.1fs cooldown\n%s\n%s")%[spec[1],spec[2],spec[3],spec[4],loc(str(spec[6])),loc(str(spec[7]))]
 class_select.item_selected.connect(func(_index: int): update_class.call())
 update_class.call()
 dossier_line(panel,"RISK LEVEL",13,BunkerStyle.GREEN)
 var risk:=OptionButton.new()
 risk.name="DifficultyChoice"
 for title in RunConfig.NAMES: risk.add_item(loc(title))
 risk.select(0)
 panel.add_child(risk)
 var details:=dossier_line(panel,loc(RunConfig.DETAILS[0]),16)
 risk.item_selected.connect(func(index: int): details.text=loc(RunConfig.DETAILS[index]))
 dossier_line(panel,"MAP SEED",13,BunkerStyle.GREEN)
 var seed_field:=LineEdit.new()
 seed_field.name="SeedInput"
 seed_field.placeholder_text=loc("Random seed (blank), or 0–4294967295")
 seed_field.max_length=10
 panel.add_child(seed_field)
 var notice:=dossier_line(panel,("Your saved expedition will be replaced only after a new checkpoint is successfully saved." if replacing else "To replace or discard this checkpoint, use the main menu.") if not profile.checkpoint.is_empty() else (store.error if not can_save else ""),15,Color(0.94,0.65,0.43))
 var confirmation: CheckButton
 if replacing:
  confirmation=CheckButton.new()
  confirmation.name="ConfirmReplacement"
  confirmation.text=loc("I understand that the previous expedition will be lost.")
  panel.add_child(confirmation)

 var start:=Button.new()
 start.name="StartExpedition"
 start.theme_type_variation="BunkerPrimary"
 start.text=loc("Replace checkpoint and begin") if replacing else loc("Begin descent")
 start.custom_minimum_size.y=44
 start.disabled=not can_save or not profile.checkpoint.is_empty()
 panel.add_child(start)
 if replacing:
  confirmation.toggled.connect(func(checked: bool): start.disabled=not checked or not can_save)
 start.pressed.connect(func():
  var parsed:=RunConfig.parse_seed(seed_field.text)
  if parsed==-2:
   notice.text=loc("Invalid seed: enter a decimal number from 0 to 4294967295.")
   return
  var id: String=available[class_select.selected]
  if not start_configured(id,RunConfig.IDS[risk.selected],parsed,replacing and confirmation.button_pressed):
   notice.text=loc("Cannot start: invalid configuration, existing checkpoint or save failure."))
 button(panel,"Back",func():
  if is_instance_valid(hub_station_overlay): close_hub_station_panel()
  elif from_hub: build_world(false)
  else: show_menu())
func start_configured(id: String,risk: String,seed_value: int,replace_confirmed: bool=false) -> bool:
 if in_run or not can_save or (not profile.checkpoint.is_empty() and not replace_confirmed) or not RunConfig.valid(risk) or not profile.class_available(id) or seed_value< -1 or seed_value>4294967295:
  return false
 var old_class:=profile.selected_class
 var old_checkpoint:=profile.checkpoint.duplicate(true)
 profile.selected_class=id
 build_world(true,seed_value,false,{},risk)
 if not in_run or not last_world_checkpoint_saved:
  profile.selected_class=old_class
  profile.checkpoint=old_checkpoint
  show_menu("Unable to save new expedition. Previous progress retained.")
  return false
 return true
func open_menu_archive() -> void:
 archive_from_hub=false
 show_archive()
func open_hub_archive() -> void:
 archive_from_hub=true
 show_archive()
func exit_archive() -> void:
 if is_instance_valid(hub_station_overlay):
  close_hub_station_panel()
 elif archive_from_hub:
  build_world(false)
 else:
  show_menu()
func archive_entries(category: String) -> Array[Dictionary]:
 var entries: Array[Dictionary]=[]
 var known: Dictionary=profile.discoveries.get(category,{})
 match category:
  "weapons":
   for id in Weapon.DATA:
    var w: Array=Weapon.DATA[id]
    entries.append({"known":id in profile.unlocked or known.has(id),"title":loc(w[0]),"detail":loc("%d × %d damage / %d RPM / %d magazine / %s ammo")%[w[1],w[7],w[2],w[3],loc(Weapon.AMMO_TYPES[id])]})
  "cards":
   for id in Catalog.DATA:
    var d: Array=Catalog.DATA[id]
    entries.append({"known":known.has(id),"title":loc(d[0]),"detail":loc("%s | %s | Max %d")%[loc(Catalog.RARITIES[d[3]]),loc(d[1]),d[4]]})
  "curses":
   for id in Effects.CURSE_IDS:
    entries.append({"known":known.has(id),"title":loc(Effects.CURSES[id][0]),"detail":loc(Effects.CURSES[id][1])})
  "enemies":
   for id in Enemy.TYPES:
    var d: Array=Enemy.TYPES[id]
    entries.append({"known":known.has(id),"title":loc(id.capitalize()),"detail":loc("Base HP %d / Attack %d / Speed %.1f / %s")%[d[0],d[2],d[1],loc("Defeated") if profile.discoveries.get("defeated",{}).has(id) else loc("Encountered")]})
  "bosses":
   for i in range(Discoveries.BOSSES.size()):
    var id: String=Discoveries.BOSSES[i]
    entries.append({"known":known.has(id),"title":loc(BossRules.NAMES[i]),"detail":(loc("Defeated") if profile.discoveries.get("bosses_defeated",{}).has(id) else loc("Encountered"))+" | "+loc(BossRules.DESCRIPTIONS[i])})
  "classes":
   for id in Classes.IDS:
    var d: Array=Classes.spec(id)
    entries.append({"known":profile.class_available(id),"title":loc(d[0]),"detail":loc("HP %d / Armor %d / Speed %.1f | %s | %s")%[d[1],d[2],d[3],loc(str(d[6])),loc(str(d[7]))]})
  "biomes":
   for i in range(Discoveries.BIOMES.size()):
    entries.append({"known":known.has(Discoveries.BIOMES[i]),"title":loc(SECTOR_NAMES[i]),"detail":loc("Visited sector %d")%(i+1)})
  "grenades":
   for i in range(Grenades.IDS.size()):
    var d: Array=Grenades.spec(Grenades.IDS[i])
    entries.append({"known":i<profile.grenade_level,"title":loc(d[0]),"detail":loc(d[1])})
  "devices":
   for i in range(Devices.IDS.size()):
    var id: String=Devices.IDS[i]
    var d: Array=Devices.spec(id)
    entries.append({"known":profile.grenade_level>=Devices.UNLOCK_LEVELS[i],"title":loc(d[0]),"detail":loc("%d CR / %.0f s / %s / J deploy")%[d[1],d[2],loc(Devices.description(id))]})
 return entries
func show_archive(category: String="weapons") -> void:
 var panel:=hub_station_panel(770) if archive_from_hub else null
 if panel==null:
  panel=records_panel("FIELD ARCHIVE")
 else:
  BunkerStyle.frame(panel,loc("FIELD ARCHIVE"))
 var tabs:=HFlowContainer.new()
 panel.add_child(tabs)
 for id in ["weapons","cards","curses","classes","enemies","bosses","biomes","grenades","devices"]:
  var tab:=Button.new()
  tab.text=loc(id.capitalize())
  tab.disabled=id==category
  tab.pressed.connect(show_archive.bind(id))
  tabs.add_child(tab)
 var entries:=archive_entries(category)
 var count:=0
 for entry in entries:
  if entry.known: count+=1
 dossier_line(panel,loc("%s / %d of %d discovered")%[loc(category.capitalize()).to_upper(),count,entries.size()],18)
 var scroll:=ScrollContainer.new()
 scroll.custom_minimum_size.y=minf(420,get_viewport().get_visible_rect().size.y*0.52)
 scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
 panel.add_child(scroll)
 var rows:=VBoxContainer.new()
 rows.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 scroll.add_child(rows)
 for entry in entries:
  dossier_line(rows,str(entry.title) if entry.known else "Unknown entry",18,Color(0.82,0.91,0.90) if entry.known else Color(0.50,0.56,0.56))
  if entry.known: dossier_line(rows,str(entry.detail),15)
  rows.add_child(HSeparator.new())
 button(panel,"Back",exit_archive)
func show_history() -> void:
 var panel:=records_panel("EXPEDITION RECORDS")
 var totals:=History.totals(profile.history)
 dossier_line(panel,loc("LAST %d RUNS  /  %d WINS  /  %d XP EARNED")%[totals.runs,totals.wins,totals.xp],19,Color(0.62,0.81,0.79))
 dossier_line(panel,loc("Eliminations %d   |   Accuracy %s   |   Time %s")%[totals.kills,History.accuracy(totals.shots,totals.hits),History.duration(totals.time)],17)
 var favorite_class:=History.favorite(totals.classes)
 var favorite_weapon:=History.favorite(totals.weapons)
 dossier_line(panel,loc("Damage dealt %d   |   Damage received %d")%[totals.dealt,totals.received],17)
 dossier_line(panel,loc("Most played: %s   |   Most fired: %s")%[loc(Classes.spec(favorite_class)[0]) if not favorite_class.is_empty() else "—",Weapon.DATA[favorite_weapon][0] if not favorite_weapon.is_empty() else "—"],16)
 if totals.partial>0:
  dossier_line(panel,"Some legacy checkpoints contain only partial damage/room telemetry.",15,Color(0.92,0.72,0.45))
 var scroll:=ScrollContainer.new()
 scroll.custom_minimum_size=Vector2(panel.custom_minimum_size.x,minf(350,get_viewport().get_visible_rect().size.y*0.45))
 panel.add_child(scroll)
 var rows:=VBoxContainer.new()
 rows.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 scroll.add_child(rows)
 if profile.history.is_empty():
  dossier_line(rows,"No completed expeditions recorded yet.",18)
 for i in range(profile.history.size()):
  var record: Dictionary=profile.history[i]
  var b:=Button.new()
  b.text=loc("%s   |   %s   |   %d/3 sectors   |   %s   |   +%d XP")%[loc(History.reason_name(record.reason)),loc(Classes.spec(record["class"])[0]),record.sectors,History.duration(record.time),record.xp]
  b.custom_minimum_size.y=44
  b.alignment=HORIZONTAL_ALIGNMENT_LEFT
  b.pressed.connect(show_record.bind(i))
  rows.add_child(b)
 button(panel,"Back",show_menu)
func show_record(index: int) -> void:
 if index<0 or index>=profile.history.size():
  return
 var r: Dictionary=profile.history[index]
 var panel:=records_panel(loc(History.reason_name(r.reason)).to_upper())
 dossier_line(panel,loc("SEED %d  /  GENERATOR %d  /  +%d XP")%[r.seed,r.generator,r.xp],16,Color(0.62,0.81,0.79))
 dossier_line(panel,loc("%s  |  %s  |  Sector %d/3  |  %s")%[loc(Classes.spec(r["class"])[0]),Weapon.DATA[r.weapon][0],r.sector,History.duration(r.time)],19)
 dossier_line(panel,loc("Difficulty: ") + loc(RunConfig.name_for(r.get("difficulty","standard"))),16)
 dossier_line(panel,loc("%d sectors completed  /  %d eliminations  /  %s accuracy (%d/%d)")%[r.sectors,r.kills,History.accuracy(r.shots,r.hits),r.hits,r.shots],17)
 dossier_line(panel,loc("Dealt %d  /  Received %d  /  Rooms visited %d  /  Rooms cleared %d  /  Bosses %d")%[r.metrics.totals.dealt,r.metrics.totals.received,r.metrics.totals.visited,r.metrics.totals.cleared,r.metrics.totals.bosses],16)
 if not r.metrics.complete:
  dossier_line(panel,"Partial telemetry: restored from a legacy checkpoint.",15,Color(0.92,0.72,0.45))
 panel.add_child(HSeparator.new())
 dossier_line(panel,"FINAL BUILD",19,Color(0.62,0.81,0.79))
 var scroll:=ScrollContainer.new()
 scroll.custom_minimum_size=Vector2(panel.custom_minimum_size.x,minf(280,get_viewport().get_visible_rect().size.y*0.38))
 panel.add_child(scroll)
 var rows:=VBoxContainer.new()
 rows.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 scroll.add_child(rows)
 for id in r.cards:
  dossier_line(rows,"%s ×%d — %s"%[Catalog.DATA[id][0],r.cards[id],Catalog.DATA[id][1]],16)
 for id in r.curses:
  dossier_line(rows,"%s ×%d — %s"%[Effects.CURSES[id][0],r.curses[id],Effects.CURSES[id][1]],16,Color(0.95,0.56,0.48))
 if r.cards.is_empty() and r.curses.is_empty():
  dossier_line(rows,"No modifiers collected.",16)
 rows.add_child(HSeparator.new())
 dossier_line(rows,"NEW DISCOVERIES",18,Color(0.62,0.81,0.79))
 var additions: Dictionary=r.get("discoveries",{})
 if additions.is_empty(): dossier_line(rows,"No new discoveries recorded.",15)
 for kind in additions:
  for id in additions[kind]:
   var title: String=str(id).replace("_"," ").capitalize()
   if kind=="weapons": title=Weapon.DATA[id][0]
   elif kind=="cards": title=Catalog.DATA[id][0]
   elif kind=="curses": title=Effects.CURSES[id][0]
   elif kind in ["bosses","bosses_defeated"]: title=BossRules.NAMES[Discoveries.BOSSES.find(id)]
   dossier_line(rows,str(kind).replace("_"," ").capitalize()+" / "+title,15)
 button(panel,"Back to records",show_history)
func claim_challenge(id: String) -> bool:
 if in_run or not can_save:
  return false
 var old_xp:=profile.xp
 var old_claims: Array[String]=profile.challenge_claims.duplicate()
 if not profile.claim_challenge(id):
  return false
 if not store.save_profile(profile):
  profile.xp=old_xp
  profile.challenge_claims.assign(old_claims)
  return false
 return true
func show_challenges(from_hub: bool=false) -> void:
 var panel:=hub_station_panel(670) if from_hub else null
 if panel==null:
  clear_scene()
  in_run=false
  ended=false
  Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
  panel=menu_scroll_panel(670)
 BunkerStyle.frame(panel,loc("REWARDS"))
 var title:=Label.new()
 title.text=loc("FIELD CHALLENGES  /  XP %d")%profile.xp
 title.add_theme_font_size_override("font_size",26)
 panel.add_child(title)
 var scroll:=ScrollContainer.new()
 scroll.custom_minimum_size.y=minf(420.0,get_viewport().get_visible_rect().size.y*0.53)
 scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
 panel.add_child(scroll)
 var rows:=VBoxContainer.new()
 rows.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 rows.add_theme_constant_override("separation",5)
 scroll.add_child(rows)
 for id in Challenges.DATA:
  var data: Array=Challenges.DATA[id]
  var count:=int(profile.challenge_progress.get(id,0))
  if Challenges.SECRET_REWARDS.has(id) and count<int(data[1]):
   continue
  var row:=HBoxContainer.new()
  rows.add_child(row)
  var label:=Label.new()
  label.size_flags_horizontal=Control.SIZE_EXPAND_FILL
  label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
  label.text=loc("%s   %d/%d")%[loc(str(data[0])),count,data[1]]
  if Challenges.SECRET_REWARDS.has(id):
   label.text+="\n"+loc("Secret discovery: ")+loc(str(Classes.spec(Challenges.SECRET_REWARDS[id])[0]))
  row.add_child(label)
  var claim:=Button.new()
  claim.name="ClaimChallenge_"+id
  claim.text=loc("CLAIM %d XP")%data[2] if not id in profile.challenge_claims else loc("CLAIMED")
  if Challenges.SECRET_REWARDS.has(id) and not id in profile.challenge_claims:
   claim.text+=loc(" + CLASS")
  claim.disabled=not can_save or id in profile.challenge_claims or count<int(data[1])
  row.add_child(claim)
  claim.pressed.connect(func():
   if claim_challenge(id):
    show_challenges.call_deferred(from_hub)
   else:
    claim.text=loc("SAVE FAILED"))
 button(panel,"Back",func():
  if is_instance_valid(hub_station_overlay): close_hub_station_panel()
  elif from_hub: build_world(false)
  else: show_menu())
func box_at(pos: Vector3,size: Vector3,color: Color) -> StaticBody3D:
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
func station(pos: Vector3,title: String,stage: int) -> void:
 var body := box_at(pos,Vector3(1.3,1.4,0.8),Color(0.25,0.45,0.42))
 body.set_meta("stage",stage)
 var label := Label3D.new()
 label.text = title
 label.position.y = 1.05
 label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
 label.font_size = 36
 label.pixel_size = 0.0045
 body.add_child(label)
 stations.append(body)
func discard_checkpoint() -> bool:
 if in_run or not can_save:
  return false
 var old:=profile.checkpoint.duplicate(true)
 profile.checkpoint={}
 if not store.save_profile(profile):
  profile.checkpoint=old
  return false
 return true
func resume_checkpoint() -> void:
 if in_run or not can_save or profile.checkpoint.is_empty() or not Checkpoint.valid(profile.checkpoint):
  return
 build_world(true,-1,false,profile.checkpoint.duplicate(true))
func save_sector_checkpoint() -> bool:
 if not in_run or ended or not can_save or visited.size()!=1 or remaining!=6 or current_room!=0:
  return false
 var old:=profile.checkpoint
 profile.checkpoint=Checkpoint.capture(self)
 if not store.save_profile(profile):
  profile.checkpoint=old
  return false
 return true
func safe_save_reason() -> String:
 if not in_run or ended or not can_save or not is_instance_valid(player) or layout==null:
  return "Save unavailable"
 var room:=layout.room_at(player.global_position)
 if room<0 or room in [1,2,3] or not visited.has(room) or (room==4 and not cleared.has(3)):
  return "Enter a safe room"
 if is_instance_valid(player.ladder) or not player.is_on_floor() or player.crouched or player.global_position.y>0.25:
  return "Stand on the floor"
 for id in [1,2,3]:
  if visited.has(id) and not cleared.has(id):
   return "Finish active combat first"
  if cleared.has(id) and not caches.has(id):
   return "Wait for reward generation"
 for event in world_events.values():
  if event.state=="active": return "Finish active room event first"
 if ability.active_left>0 or shield>0 or has_live_grenade() or has_live_pulse():
  return "Wait for active ability or projectile"
 for node in world.get_children():
  if node is Device and not node.is_queued_for_deletion():
   return "Wait for active device"
  if node is Enemy and not node.dead:
   return "Finish active combat first"
 return ""
func save_safe_checkpoint() -> bool:
 var reason:=safe_save_reason()
 if not reason.is_empty():
  status=reason
  return false
 var snapshot:=Checkpoint.capture(self)
 snapshot.version=Checkpoint.SAFE_VERSION
 snapshot["world"]=SectorSnapshot.capture(self)
 if not Checkpoint.valid(snapshot):
  status="Snapshot validation failed"
  return false
 var old:=profile.checkpoint
 profile.checkpoint=snapshot
 if not store.save_profile(profile):
  profile.checkpoint=old
  status="Save failed; previous checkpoint retained"
  return false
 status="Safe-room checkpoint saved"
 return true
func save_and_exit() -> void:
 if save_safe_checkpoint():
  show_menu.call_deferred()
 else:
  if is_instance_valid(pause_overlay):
   var message:=pause_overlay.find_child("SaveFeedback",true,false) as Label
   if is_instance_valid(message):
    message.text=localized_status(status)
    message.show()
func restore_sector_checkpoint(d: Dictionary) -> void:
 run_state=Checkpoint.decode_run(d)
 sector=d.sector
 completed_sectors=d.completed
 run_seed=d.seed
 elapsed=d.elapsed
 kills=d.kills
 shots_fired=d.shots
 shots_hit=d.hits
 ability=Ability.new(d["class"])
 ability.cooldown=d.ability_cooldown
 ability.grenade_capacity=2+Catalog.count(run_state.cards,"reserve")
 ability.grenades=d.grenades
 grenade_kind=d.grenade
 grenade_options.assign(d.grenade_options)
 stats=Stats.snapshot(ability.class_id,run_state,false)
 max_hp=int(stats.max_hp)
 max_armor=int(stats.max_armor)
 hp=d.hp
 armor=d.armor
 shield=0
 weapon=Weapon.new()
 weapon.id=d.weapon
 weapon.capacity_multiplier=float(stats.magazine)
 weapon.magazine=d.magazine
 weapon.reserve=d.reserve
 weapon.cooldown=d.cooldown
 weapon.reload_left=d.reload_left
 weapon.clear_left=d.clear_left
 weapon.equip_left=d.equip_left
 weapon.jammed=d.jammed
func build_world(run: bool, requested_seed: int = -1, continuing: bool=false, restored: Dictionary={},requested_difficulty: String="standard",training: bool=false) -> void:
 if training and (run or continuing or not restored.is_empty()):
  return
 last_world_checkpoint_saved=false
 var resuming:=run and not restored.is_empty()
 if not RunConfig.valid(requested_difficulty) or (resuming and (continuing or not Checkpoint.valid(restored))):
  return
 var keep := run and continuing and in_run and ended and run_state!=null and sector<SECTORS and completed_sectors==sector
 if continuing and not keep:
  return
 var previous_run: Run=run_state if keep else null
 var event_count: int=int(restored.get("event_count",0)) if resuming else (layout.event_count if keep else 2)
 var catalog_version: int=int(restored.get("event_catalog",1)) if resuming else (event_catalog if keep else 2)
 var encounter_version: int=int(restored.get("boss_version",1)) if resuming else (boss_version if keep else 2)
 var chosen_geometry: int=int(restored.get("geometry_version",1)) if resuming else (geometry_version if keep else clampi(new_run_geometry_version,1,CURRENT_GEOMETRY_VERSION))
 var chosen_difficulty: String=restored.get("difficulty","standard") if resuming else (difficulty if keep else requested_difficulty)
 clear_scene()
 difficulty=chosen_difficulty
 geometry_version=chosen_geometry
 event_catalog=catalog_version
 boss_version=encounter_version
 in_run=run
 practice_mode=training
 ended=false
 results_shown=false
 status=""
 remaining=0
 hit_timer=0.0
 if keep:
  sector+=1
  run_state=previous_run
  ability.leave_sector()
  shield=0
 else:
  sector=1 if run else 0
  completed_sectors=0
  run_seed=(randi() if requested_seed<0 else requested_seed) if run else 0
  elapsed=0.0
  kills=0
  shots_fired=0
  shots_hit=0
  stats={}
  feedback_left=0.0
  ability=Ability.new(profile.selected_class if profile.class_available(profile.selected_class) else "operator")
  var base: Array=Classes.spec(ability.class_id)
  max_hp=int(base[1])
  hp=max_hp
  armor=int(base[2])
  max_armor=armor
  shield=0
  weapon=Weapon.new()
  grenade_kind="frag"
  grenade_options.clear()
  for i in range(profile.grenade_level):
   grenade_options.append(Grenades.IDS[i])
 world = Node3D.new()
 add_child(world)
 var env := WorldEnvironment.new()
 var e := Environment.new()
 e.background_mode = Environment.BG_COLOR
 e.background_color = Color(0.15,0.18,0.19)
 e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
 e.ambient_light_color = Color(0.85,0.9,0.85)
 e.ambient_light_energy = 0.7*graphics_brightness
 if run and geometry_version>=3 and sector==3:
  e.background_color=Color(0.20,0.25,0.22)
  e.ambient_light_color=Color(0.72,0.82,0.72)
  e.fog_enabled=graphics_fog
  e.fog_light_color=Color(0.36,0.43,0.38)
  e.fog_density=0.018
 env.environment = e
 world.add_child(env)
 var light := DirectionalLight3D.new()
 light.rotation_degrees = Vector3(-55,-35,0)
 light.shadow_enabled = graphics_shadows
 world.add_child(light)
 player=Player.new()
 world.add_child(player)
 apply_controls()
 player.camera.fov=control_fov
 player.flashlight.shadow_enabled=graphics_shadows
 player.position=Vector3(0,0.1,3)
 if run:
  if resuming:
   restore_sector_checkpoint(restored)
  elif not keep:
   run_state=Run.new()
   run_state.allowed.assign(profile.unlocked)
   run_state.allowed_cards=profile.card_pool()
   run_state.location_level=profile.location_level
   run_state.portable_unlocked=profile.grenade_level>=3
   run_state.portable_tier=Devices.tier_for(profile.grenade_level)
   run_state.credits=profile.starting_credits()
   run_state.events.publish("weapon_equipped",{"weapon":"p9"})
   if difficulty=="anomaly": Effects.add_curse(run_state,RunConfig.starting_curse(run_seed))
  rule_cache_enabled=bool(restored.get("rule_cache_enabled",false)) if resuming else Catalog.count(run_state.cards,"hoarder")>0
  var seed_value := run_seed+(sector-1)*100003
  shot_rng.seed=seed_value
  card_events=CardEvents.new(seed_value+719)
  var world_save: Dictionary=restored.get("world",{}) if resuming else {}
  layout=Layout.new(seed_value,int(world_save.get("extra_shops",Catalog.count(run_state.cards,"shopaholic"))),int(world_save.get("extra_wheels",Catalog.count(run_state.cards,"gambler"))),event_count,geometry_version,sector)
  if not resuming:
   run_state.events.publish("sector_generated",{"sector":sector,"seed":seed_value,"rooms":layout.rooms.size()})
  build_floor()
  shop=Shop.new(run_state,seed_value,sector)
  var shop_center := layout.center(5)
  for i in range(shop.offers.size()):
   var pedestal := Pedestal.new()
   world.add_child(pedestal)
   var offset:=Vector3(-4.5+i*3.0,0,-4.0)
   if i>=4:
    var positions: Array[Vector3]=[Vector3(-2.2,0,2.1),Vector3(2.2,0,2.1),Vector3(2.2,0,-2.1)]
    if run_state.location_level>=1:
     positions.push_front(Vector3(0,0,4))
    offset=positions[i-4]
   pedestal.position=shop_center+offset
   pedestal.set_meta("stage",-10-i)
   stations.append(pedestal)
   pedestals.append(pedestal)
  station(shop_center+Vector3(4,0.7,4.0),"Reroll" if run_state.location_level>=3 else "Reroll / locked",-3)
  refresh_shop()
  fortune=Fortune.new(run_state,seed_value+103)
  wheel=Wheel.new()
  world.add_child(wheel)
  wheel.position=layout.center(6)+Vector3(3,0,-3.0)
  wheel.set_meta("stage",-4)
  stations.append(wheel)
  wheel.rebuild(fortune)
  wheel.update(fortune)
  for id in range(9,layout.rooms.size()):
   if layout.rooms[id].kind=="event":
    build_event_room(id,seed_value,world_events.size())
   elif layout.rooms[id].kind=="explore":
    build_exploration(id)
   else:
    build_bonus_room(id,seed_value)
  station(layout.center(7)+Vector3(3,0.7,-3.0),"Cleanser",-5)
  station(layout.center(8)+Vector3(3,0.7,-3.0),"Supply cache",-6)
  if run_state.location_level>=4:
   extra_cache=Cache.new()
   extra_cache.room_id=8
   extra_cache.cache_id="%d:8:extra"%sector
   extra_cache.reward="ammo"
   world.add_child(extra_cache)
   extra_cache.position=layout.center(8)+Vector3(0,0,-3)
   extra_cache.set_meta("stage",-24)
   stations.append(extra_cache)
  if sector==1 and run_state.location_level>=6 and not run_state.starter_claimed:
   var candidates: Array[String]=[]
   for id in run_state.allowed:
    if id!="p9" and Weapon.DATA.has(id):
     candidates.append(id)
   if not candidates.is_empty():
    var starter_rng:=RandomNumberGenerator.new()
    starter_rng.seed=seed_value+505
    starter_offer=candidates[starter_rng.randi_range(0,candidates.size()-1)]
    starter_pedestal=Pedestal.new()
    world.add_child(starter_pedestal)
    starter_pedestal.position=layout.center(0)+Vector3(3,0,-3)
    starter_pedestal.set_meta("stage",-25)
    stations.append(starter_pedestal)
    starter_pedestal.present(str(Weapon.DATA[starter_offer][0])+"\nFREE STARTER","weapon")
  card_choice=Choice.new(run_state,seed_value+317)
  var choice_center:=layout.center(8)
  for i in range(3):
   var stand:=Pedestal.new()
   world.add_child(stand)
   stand.position=choice_center+Vector3([-4.5,-2.0,2.0][i],0,3.5)
   stand.set_meta("stage",-20-i)
   stations.append(stand)
   choice_pedestals.append(stand)
  station(choice_center+Vector3(-3,0.7,-3),"Decline card group",-23)
  services=Services.new(run_state,card_choice,seed_value+809)
  var lab:=layout.center(7)
  add_service("analyze",choice_center+Vector3(-4.5,0.7,-1.7))
  add_service("recycle",lab+Vector3(-4,0.7,-3))
  add_service("duplicate",lab+Vector3(0,0.7,-3))
  add_service("transform",lab+Vector3(-4,0.7,3))
  add_service("medical",lab+Vector3(0,0.7,3))
  add_service("armory",shop_center+Vector3(-4.5,0.7,2))
  add_service("altar",lab+Vector3(4,0.7,3))
  add_service("ammo",shop_center+Vector3(-4.5,0.7,-1.2))
  add_service("armor",shop_center+Vector3(4.5,0.7,-1.2))
  add_service("grenades",shop_center+Vector3(4.5,0.7,1.2))
  station(layout.center(4)+Vector3(3,0.7,-3.0),"Next sector" if sector<SECTORS else "Evacuation",-2)
  if sector==1 and geometry_version>=7: skin_research_stations()
  cleanse_index=0
  room_enemies={1:2,2:3,3:1}
  remaining=6
  visited[0]=true
  current_room=0
  if not world_save.is_empty():
   SectorSnapshot.restore(self,world_save)
  apply_effects()
  status=loc("Sector %d / %d: %s")%[sector,SECTORS,loc(SECTOR_NAMES[sector-1])]
  if resuming:
   status+=" | CHECKPOINT RESTORED"
  elif save_sector_checkpoint():
   last_world_checkpoint_saved=true
   status+=" | CHECKPOINT SAVED"
  else:
   status+=" | CHECKPOINT SAVE FAILED"
 elif practice_mode:
  e.background_color=Color("#121716")
  e.ambient_light_color=Color("#d5d9cd")
  e.ambient_light_energy=RangeArt.AMBIENT*graphics_brightness
  light.light_energy=0.12
  build_practice_room()
 elif use_h02_hub:
  HubH02.build(self,e,light)
 else:
  build_bunker_hub(e,light)
 make_ui()
 heading = Label.new()
 heading.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 heading.mouse_filter=Control.MOUSE_FILTER_IGNORE
 heading.add_theme_constant_override("outline_size",4)
 ui.add_child(heading)
 prompt = Label.new()
 prompt.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 prompt.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 prompt.add_theme_font_size_override("font_size",17)
 prompt.add_theme_constant_override("outline_size",6)
 prompt.add_theme_color_override("font_outline_color",Color(0.035,0.055,0.06))
 prompt.add_theme_stylebox_override("normal",BunkerStyle.surface(Color(0.07,0.10,0.10,0.91),Color("#65735d")))
 prompt.hide()
 prompt.mouse_filter=Control.MOUSE_FILTER_IGNORE
 prompt.hide()
 ui.add_child(prompt)
 crosshair=HitReticle.new()
 ui.add_child(crosshair)
 if run:
  weapon_view=WeaponView.new()
  player.camera.add_child(weapon_view)
  weapon_view.equip(weapon.id)
  weapon_view.set_reduced_flashes(reduced_flashes)
  weapon_view.scale=Vector3.ONE*0.8
  weapon_view.position=Vector3(0.23,-0.21,-0.38)
  ability_hud=AbilityHud.new()
  ui.add_child(ability_hud)
  feedback_label=Label.new()
  feedback_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
  feedback_label.add_theme_font_size_override("font_size",20)
  feedback_label.modulate=Color(0.65,0.88,0.9)
  ui.add_child(feedback_label)
  floor_map=FloorMap.new()
  floor_map.layout=layout
  floor_map.visited=visited
  floor_map.cleared=cleared
  floor_map.current=current_room
  floor_map.events=world_events
  floor_map.exploration=exploration
  floor_map.exit_locked=boss_version>=2
  floor_map.player_position=player.position
  floor_map.player_yaw=player.rotation.y
  ui.add_child(floor_map)
  floor_map.position=Vector2.ZERO
 if practice_mode:
  weapon_view=WeaponView.new()
  player.camera.add_child(weapon_view)
  weapon_view.equip(weapon.id)
  weapon_view.set_reduced_flashes(reduced_flashes)
  weapon_view.scale=Vector3.ONE*0.8
  weapon_view.position=Vector3(0.23,-0.21,-0.38)
  practice_hud=PracticeHud.new()
  ui.add_child(practice_hud)
  heading.hide()
  update_practice_hud(weapon.spec())
 apply_hud_layout()
 Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
# The isolated H02 build defaults to the new shell, while the legacy hub
# and material preview remain available without any asset deletion.
const H02Payment=preload("res://src/h02_xp_payment.gd")
const H02Showcase=preload("res://src/h02_xp_showcase.gd")
var workshop_xp := H02Payment.new()
var h02_pending_visual: Node3D
const H02_RECEIPT_HOLD:=1.72
const H02_REEL_SECONDS:=.84
const H02_RECEIPT_LENGTH:=H02_RECEIPT_HOLD+H02_REEL_SECONDS

func cancel_h02_xp() -> void:
 h02_set_hover(null)
 if is_instance_valid(workshop_xp.station):
  H02Showcase.payment_visual(workshop_xp.station,0.0,0.0,0)
 workshop_xp.clear()

func _notification(what: int) -> void:
 if what==NOTIFICATION_APPLICATION_FOCUS_OUT:
  cancel_h02_xp()

func tick_h02_receipt(delta: float) -> void:
 var station:=workshop_xp.receipt
 if not is_instance_valid(station):
  workshop_xp.clear_receipt()
  h02_pending_visual=null
  return
 workshop_xp.receipt_progress=maxf(0.0,workshop_xp.receipt_progress-delta)
 var turn:=clampf((H02_REEL_SECONDS-workshop_xp.receipt_progress)/H02_REEL_SECONDS,0,1)
 if workshop_xp.receipt_progress<=H02_REEL_SECONDS+.27 and h02_pending_visual==station:
  h02_set_hover(null)
  H02Showcase.finish_receipt(station)
 if workshop_xp.receipt_progress<=H02_REEL_SECONDS+.15:
  H02Showcase.badge_progress(station,int(station.get_meta("h02_level",0))+(1 if h02_pending_visual==station else 0))
 if turn>0.0:
  h02_set_hover(null)
  if h02_pending_visual==station:
   H02Showcase.freeze_receipt(station)
   h02_pending_visual=null
   refresh_workshop_cabinets()
  H02Showcase.transfer_pose(station,turn)
 if workshop_xp.receipt_progress<=0.0:
  workshop_xp.clear_receipt()
  h02_receipt_label=""

func quote_h02_item(item: Node3D) -> Dictionary:
 if not is_instance_valid(item) or not item.has_meta("h02_research"):
  return {}
 var tier: int=item.get_meta("h02_index")
 var cards: bool=item.get_meta("h02_cards")
 var idx: int=profile.card_stage_level(tier) if cards else profile.level(tier)
 var entries: Array=Catalog.RESEARCH[tier] if cards else Progression.STAGES[tier]
 if not (profile.card_stage_available(tier) if cards else profile.available(tier)) or idx>=entries.size():
  return {}
 var id: String=entries[idx]
 var label: String=loc(str(Catalog.DATA[id][0])) if cards else loc(str(Weapon.DATA[id][0]))
 var cost: int=Catalog.RESEARCH_COSTS[tier] if cards else Progression.COSTS[tier]
 return {"tier":tier,"cards":cards,"idx":idx,"id":id,"label":label,"cost":cost}

var h02_hovered_station: Node3D

func h02_set_hover(station: Node3D) -> void:
 if h02_hovered_station==station: return
 H02Showcase.focus_visual(h02_hovered_station,false)
 h02_hovered_station=station
 H02Showcase.focus_visual(station,true)

func tick_h02_xp(item: Node3D, delta: float, mouse_started: bool) -> void:
 var ru:=TranslationServer.get_locale().begins_with("ru")
 if is_instance_valid(workshop_xp.receipt) and workshop_xp.receipt_progress>0.0:
  if workshop_xp.receipt!=item:
   h02_set_hover(null)
   prompt.text="Витрина переключается" if ru else "Cycling the display"
   return
  h02_set_hover(item if workshop_xp.receipt_progress>H02_REEL_SECONDS+.27 and H02Showcase.cross_aimed(item,player.camera.global_position,aim_direction(0.0)) else null)
  prompt.text=("Получено: " if ru else "Acquired: ")+h02_receipt_label
  return
 var sale:=quote_h02_item(item)
 var on_cross:=H02Showcase.cross_aimed(item,player.camera.global_position,aim_direction(0.0))
 h02_set_hover(item if on_cross and not sale.is_empty() else null)
 var wants_click:=on_cross and (Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or Input.is_action_pressed("fire"))
 var wants_interact:=Input.is_action_pressed("interact")
 if is_instance_valid(workshop_xp.station):
  var held:=wants_click if workshop_xp.action=="cross" else wants_interact
  if workshop_xp.station!=item or not held or not can_save or sale!=workshop_xp.quote or profile.xp<int(sale.get("cost",0)):
   cancel_h02_xp()
 if sale.is_empty():
  prompt.text=loc("Research complete") if item.get_meta("h02_available",false) else ("Сначала завершите предыдущую секцию" if ru else "Complete the previous section")
  return
 var cost: int=sale.cost
 prompt.text="%s · %d XP"%[sale.label,cost]
 if not can_save:
  prompt.text+="\n"+("Профиль недоступен для записи" if ru else "Profile is not writable")
  return
 if profile.xp<cost:
  prompt.text+="\n"+("Не хватает %d XP" if ru else "%d XP short")%(cost-profile.xp)
  return
 if not is_instance_valid(workshop_xp.station):
  prompt.text+="\n"+("[%s] удерживать / ЛКМ на кресте" if ru else "Hold [%s] / hold LMB on the cross")%tutorial_key("interact")
  if not Input.is_action_just_pressed("interact") and not (wants_click and (Input.is_action_just_pressed("fire") or mouse_started)):
   return
  if is_instance_valid(workshop_xp.receipt):
   H02Showcase.payment_visual(workshop_xp.receipt,0.0,0.0,0)
  workshop_xp.clear_receipt()
  workshop_xp.begin(item,"interact" if Input.is_action_just_pressed("interact") else "cross",sale)
 workshop_xp.elapsed+=delta
 var credit:=workshop_xp.credited()
 H02Showcase.payment_visual(item,workshop_xp.ratio(),workshop_xp.pulse(),credit,false,workshop_xp.lamp_fill(),profile.xp)
 if workshop_xp.consume_beat(): H02Showcase.click_sound(item)
 prompt.text+="\n"+("Взнос: %d / %d XP" if ru else "Feeding XP: %d / %d")%[credit,cost]
 if workshop_xp.elapsed+0.0001<workshop_xp.duration:
  return
 var before: int=profile.xp
 h02_pending_visual=item
 if sale.cards:
  research_card(int(sale.tier))
 else:
  research(int(sale.tier))
 var accepted: bool=before-profile.xp==cost
 cancel_h02_xp()
 if accepted:
  H02Showcase.payment_visual(item,1.0,0.0,cost,true,1.0,profile.xp)
  H02Showcase.click_sound(item,true)
  workshop_xp.receipt=item
  h02_receipt_label=str(sale.label)
  workshop_xp.receipt_progress=H02_RECEIPT_LENGTH
  prompt.text=("Получено: " if ru else "Acquired: ")+str(sale.label)
 else:
  h02_pending_visual=null
  prompt.text="Покупка не сохранена. Опыт возвращён." if ru else "Purchase not saved. No XP charged."

var h02_mouse_started:=false
var h02_receipt_label: String=""

const HubH02 = preload("res://src/hub_h02.gd")
var use_h02_hub: bool = OS.get_environment("FAULT_BELOW_LEGACY_HUB") != "1"

func build_bunker_hub(environment: Environment, light: DirectionalLight3D) -> void:
 environment.background_color=Color("#101413")
 environment.ambient_light_color=Color("#ded8ce")
 environment.ambient_light_energy=0.40*graphics_brightness
 light.light_energy=0.15
 var shell:=Node3D.new()
 shell.name="BunkerPresentation"
 world.add_child(shell)
 bunker_concrete(Vector3(0,-0.25,0),Vector3(24,0.5,24),Color("#67635d"),4)
 bunker_concrete(Vector3(0,3.87,0),Vector3(24,0.27,24),Color("#57544e"),5)
 for side in [-1,1]:
  bunker_concrete(Vector3(side*12,1.87,0),Vector3(0.5,3.74,24))
  bunker_concrete(Vector3(0,1.87,side*12),Vector3(24,3.74,0.5))
  var stripe:=BunkerStyle.mesh(shell,Vector3(side*1.94,0.013,-0.25),Vector3(0.105,0.014,11),BunkerStyle.PAPER)
  BunkerStyle.wear(stripe,Color("#b9b5a8"),2)
  bunker_concrete(Vector3(side*2.34,1.41,-6.18),Vector3(1.03,2.82,0.45))
  bunker_concrete(Vector3(side*2.40,1.86,7.17),Vector3(0.43,3.72,1.6))
 # Left opening spans the two nearest research bays. Right wall has two
 # separate doors, one for the agent and one for contract rewards.
 bulkhead(Vector3(-2.85,1.87,-4.55),3.55)
 bulkhead(Vector3(-2.85,1.87,4.30),3.60)
 # Deep masonry reveals across the two right bays, with room above the player.
 bunker_concrete(Vector3(2.91,1.87,-5.75),Vector3(0.39,3.74,1.30),BunkerStyle.CONCRETE,3)
 bunker_concrete(Vector3(2.92,1.87,-1.44),Vector3(0.41,3.74,1.26),BunkerStyle.CONCRETE,3)
 bunker_concrete(Vector3(2.91,1.87,3.98),Vector3(0.39,3.74,3.45),BunkerStyle.CONCRETE,3)
 bunker_concrete(Vector3(3.43,3.19,-3.58),Vector3(0.48,1.10,3.04),Color("#73716b"),3)
 bunker_concrete(Vector3(2.94,3.09,0.11),Vector3(0.48,1.30,4.36),Color("#74716a"),3)
 bunker_concrete(Vector3(0,1.87,6.68),Vector3(5.28,3.74,0.35),BunkerStyle.CONCRETE,3)
 # The decorative arrival doors sit behind spawn against the existing end wall.
 # Side blocks are solid; the doors intentionally do not advertise an action.
 for side in [-1,1]:
  bunker_concrete(Vector3(side*1.95,1.87,6.11),Vector3(0.88,3.74,0.82),Color("#77756d"),3)
  bunker_concrete(Vector3(side*2.46,1.87,6.25),Vector3(0.21,3.74,0.72),Color("#706e66"),3)
  var edge:=BunkerStyle.mesh(shell,Vector3(side*1.52,1.36,5.86),Vector3(0.055,2.72,0.61),Color("#454941"))
  BunkerStyle.wear(edge,Color("#484d43"),1,0.72)
 bunker_concrete(Vector3(0,3.22,5.96),Vector3(3.09,1.04,1.24),Color("#74716a"),3)
 BunkerEntranceArt.mount(shell,loc("ARRIVAL"),graphics_shadows)
 for z in [-2.56,2.40]:
  BunkerStyle.mesh(shell,Vector3(-2.78,1.57,z),Vector3(0.56,3.13,0.17),BunkerStyle.FRAME)
  BunkerStyle.mesh(shell,Vector3(-2.71,0.42,z+0.10),Vector3(0.39,0.76,0.075),BunkerStyle.AMBER)
 for z in [-5.10,-2.06,2.28]:
  var jamb:=BunkerStyle.mesh(shell,Vector3(2.82,1.46,z),Vector3(0.32,2.93,0.16),BunkerStyle.FRAME)
  BunkerStyle.wear(jamb,Color("#4f514a"),1)
 BunkerStyle.utilities(shell)
 BunkerStyle.corridor_service(shell)
 BunkerStyle.corridor_fittings(shell,graphics_shadows)
 BunkerStyle.portal(shell,loc("EXPEDITION"))
 for side in [-1,1]:
  var jamb_collision:=box_at(Vector3(side*2.32,1.44,-4.16),Vector3(0.33,2.88,0.43),BunkerStyle.FRAME)
  jamb_collision.get_child(0).hide()
  var return_collision:=box_at(Vector3(side*2.174,1.43,-4.86),Vector3(0.074,2.86,1.83),BunkerStyle.STEEL)
  return_collision.get_child(0).hide()
 BunkerStyle.bay_trim(shell,-2.83,-0.62,3.68,loc("CARDS AND BLUEPRINTS"),0.0048,true)
 # Place the active first cabinets as one row, with both fronts facing the entry.
 var workshop_yaw:=0.56
 var workshop_center:=Vector3(-5.23,0.7,-3.29)
 for index in range(2):
  var is_cards:=index==0
  var stage:=100 if is_cards else 0
  var category:=loc("CARDS") if is_cards else loc("BLUEPRINTS")
  var offset:=Vector3((index-0.5)*1.44,0,0).rotated(Vector3.UP,workshop_yaw)
  station(workshop_center+offset,category,stage)
  WorkshopAssets.mount(stations.back(),category,is_cards,workshop_yaw)
 var backing_at:=Vector3(workshop_center.x,1.86,workshop_center.z)+Vector3(0,0,-0.43).rotated(Vector3.UP,workshop_yaw)
 var backing:=box_at(backing_at,Vector3(3.05,3.72,0.20),Color("#48463e"))
 backing.rotation.y=workshop_yaw
 shell_material(backing)
 refresh_workshop_cabinets()
 BunkerStyle.workshop_canopy(shell,Vector3(workshop_center.x,0,workshop_center.z),workshop_yaw,graphics_shadows)
 BunkerStyle.workshop_queue(shell,Vector3(workshop_center.x,0,workshop_center.z),workshop_yaw)
 BunkerStyle.vent(shell,Vector3(2.707,3.19,-1.03),-PI*0.5,0.53,0.29,true)
 BunkerStyle.vent(shell,Vector3(-2.690,2.80,-4.05),PI*0.5,0.73,0.33)
 BunkerStyle.vent(shell,Vector3(2.19,1.94,-5.942),0.0,0.52,0.36)
 BunkerStyle.vent(shell,Vector3(-2.19,1.94,-5.942),0.0,0.52,0.36)
 # Make the east frontage a real set of rooms, not props in an open hall.
 # The agent is an alcove; rewards has a back wall with a separate side route.
 # Keep the route past the hatch at z=1.60 open to the archive and range.
 bunker_concrete(Vector3(3.84,1.87,-5.51),Vector3(2.21,3.74,0.24),Color("#6b6d65"),3)
 bunker_concrete(Vector3(4.89,1.87,-3.85),Vector3(0.23,3.74,3.48),Color("#676a64"),3)
 bunker_concrete(Vector3(4.06,1.87,-2.14),Vector3(1.75,3.74,0.24),Color("#75746c"),3)
 bunker_concrete(Vector3(4.76,1.87,-0.45),Vector3(0.23,3.74,2.89),Color("#6d6c61"),3)
 bunker_concrete(Vector3(3.89,1.87,-1.84),Vector3(1.82,3.74,0.19),Color("#6c6d63"),3)
 # The opening beyond the hatch has a solid header, lit recess and no floor collision.
 bunker_concrete(Vector3(2.926,3.25,1.58),Vector3(0.51,0.98,1.24),Color("#717068"),3)
 BunkerStyle.east_passage(shell,loc("SERVICE WING"),graphics_shadows)
 BunkerServiceArt.cargo(box_at(Vector3(9.42,0.51,2.68),Vector3(1.47,1.02,0.79),BunkerStyle.LOWER))
 BunkerStyle.lamp(shell,Vector3(-4.22,2.98,0.35),Color("#f7d8a1"),1.75)
 BunkerStyle.lamp(shell,Vector3(4.90,2.91,-3.39),Color("#ddeddc"),1.32)
 BunkerStyle.lamp(shell,Vector3(3.96,3.54,1.63),Color("#ebdfc9"),0.92)
 # Floor paint uses both shape and tint, so navigation doesn't depend on color.
 BunkerStyle.route_arrow(shell,Vector3(0,0.021,-0.79),0.0,1.24,BunkerStyle.PAPER.darkened(0.15))
 BunkerStyle.route_arrow(shell,Vector3(0,0.021,-4.21),0.0,0.48,BunkerStyle.PAPER.darkened(0.22))
 BunkerStyle.route_arrow(shell,Vector3(-2.64,0.021,0.85),PI*0.5,0.75,BunkerStyle.AMBER)
 BunkerStyle.route_arrow(shell,Vector3(2.61,0.021,-3.2),-PI*0.5,0.67,BunkerStyle.COLD)
 for z in [-5.55,-3.2,-0.85,1.5,3.85]:
  BunkerStyle.mesh(shell,Vector3(-2.46,3.46,z),Vector3(0.24,0.095,0.33),BunkerStyle.FRAME)
 for z in [-4.02,2.15,4.62]:
  BunkerStyle.corridor_fixture(shell,Vector3(0,3.70,z),Color("#e9edf0"),1.17 if z>4.0 else 1.42)
 BunkerStyle.spot(shell,Vector3(0,2.58,-4.89),Vector3(0,1.13,-5.82),Color("#e2e8ef"),0.38,68,graphics_shadows)
 BunkerStyle.spot(shell,Vector3(0,2.55,-4.89),Vector3(0,0.02,-4.44),Color("#e5edf5"),0.75,67,graphics_shadows)
 for z in [-7.8,-2.7,2.2,7.1]:
  BunkerStyle.lamp(shell,Vector3(-7.65,3.66,z),Color("#ffe0a4"),1.85)
 for z in [-4.2,1.2,5.0]:
  BunkerStyle.lamp(shell,Vector3(5.2,3.67,z),BunkerStyle.COLD,1.63)
 # Later research stays behind its original progression-controlled gates.
 for i in range(1,4):
  research_bay(i,-0.35-i*2.72,2.42,false)
 for i in range(1,Catalog.RESEARCH.size()):
  research_bay(i,2.08+i*1.93,1.74,true)
 hub_console(Vector3(-4.14,0.7,5.73),loc("Economy research"),105,-PI*0.5,BunkerStyle.AMBER)
 station(Vector3(7.4,0.7,4.18),loc("Location research"),106)
 BunkerServiceArt.stand(stations.back(),loc("LOCATIONS"),"location",0.0,graphics_shadows)
 hub_console(Vector3(-4.28,0.7,-4.95),loc("Grenade research"),-9,-PI*0.5,BunkerStyle.AMBER)
 # The displayed objects are the actual interaction targets, not scenery proxies.
 station(Vector3(3.32,0.7,-4.31),loc("AGENT"),-8)
 BunkerRightArt.agent(stations.back(),loc("AGENT"),-PI*0.16,graphics_shadows)
 show_agent_profile(stations.back(),profile.selected_class)
 station(Vector3(2.96,0.7,-0.03),loc("REWARDS"),113)
 BunkerRightArt.rewards(stations.back(),loc("REWARDS"),graphics_shadows)
 station(Vector3(6.67,0.7,0.98),loc("Field archive"),107)
 BunkerServiceArt.stand(stations.back(),loc("Field archive").to_upper(),"archive",-PI*0.5,graphics_shadows)
 station(Vector3(8.15,0.7,5.50),loc("Training range"),108)
 BunkerServiceArt.stand(stations.back(),loc("RANGE"),"range",-PI*0.5,graphics_shadows)
 BunkerServiceArt.route(shell,loc("ARCHIVE"),loc("RANGE"),loc("HUB RETURN"))
 var airlock:=box_at(Vector3(0,1.36,-6.14),Vector3(3.84,2.72,0.30),BunkerStyle.STEEL)
 airlock.set_meta("stage",-1)
 stations.append(airlock)
 BunkerStyle.airlock(airlock)
 class_index=Classes.IDS.find(profile.selected_class)

func bulkhead(at: Vector3,depth: float) -> void:
 bunker_concrete(at,Vector3(0.27,3.74,depth))

func bunker_concrete(at: Vector3,dimensions: Vector3,color: Color=BunkerStyle.CONCRETE,finish: int=0) -> void:
 var body:=box_at(at,dimensions,color)
 BunkerStyle.wear(body.get_child(0) as MeshInstance3D,color,finish)

func show_agent_profile(body: Node3D,id: String) -> void:
 var spec: Array=Classes.spec(id)
 if not HubH02.class_readout(body,loc(str(spec[0])),int(spec[1]),int(spec[2])):
  BunkerRightArt.agent_status(body,loc(str(spec[0])),int(spec[1]),int(spec[2]))

func hub_console(at: Vector3,title: String,stage: int,yaw: float,accent: Color) -> void:
 station(at,title,stage)
 BunkerStyle.console(stations.back(),title,yaw,accent)

func refresh_workshop_cabinets() -> void:
 HubH02.refresh(self)
 for body in stations:
  if body.has_meta("h02_research") or not body.has_node("WorkshopV9"):
   continue
  var cards: bool=int(body.get_meta("stage"))==100
  var index:=profile.card_stage_level(0) if cards else profile.level(0)
  var pool: Array=Catalog.RESEARCH[0] if cards else Progression.STAGES[0]
  var pool_open:=profile.card_stage_available(0) if cards else profile.available(0)
  WorkshopAssets.set_state(body,pool_open,index<pool.size())

func research_bay(index: int,z: float,width: float,cards: bool) -> void:
 var width_half:=width*0.5
 var stage:=100+index if cards else index
 var title:=loc("CARDS") if cards else loc("BLUEPRINTS")
 var accent:=BunkerStyle.AMBER if cards else BunkerStyle.COLD
 station(Vector3(-8.94,0.7,z),title,stage)
 BunkerStyle.cabinet(stations.back(),title,index+1,PI*0.5,accent)
 for side in [-1,1]:
  bunker_concrete(Vector3(-9.5,1.53,z+side*(width_half+0.08)),Vector3(4.89,3.06,0.13))
 var gate:=box_at(Vector3(-7.1,1.5,z),Vector3(0.23,3.0,width),BunkerStyle.STEEL)
 BunkerStyle.shutter(gate,width,index+1,accent)
 if cards:
  card_gates[index]=gate
  var label:=Label3D.new()
  label.position=Vector3(-6.98,3.27,z)
  label.rotation.y=PI*0.5
  label.font_size=28
  label.pixel_size=0.004
  label.outline_size=4
  world.add_child(label)
  card_gate_labels[index]=label
  update_card_gate(index,false)
 else:
  gates[index]=gate
  update_gate(index)

func shell_material(body: StaticBody3D) -> void:
 var mesh_instance:=body.get_child(0) as MeshInstance3D
 var base:=mesh_instance.material_override as StandardMaterial3D
 BunkerStyle.wear(mesh_instance,base.albedo_color)

func open_tutorial() -> void:
 if in_run: return
 open_practice()
 tutorial_active=true
 tutorial_step=0
 tutorial_origin=player.position
 tutorial_reloads=0
 status="Guided training — no resources or progression consumed"
 build_tutorial_shop()
 build_tutorial_airlock()
 ability_hud=AbilityHud.new()
 ability_hud.training_display=true
 ability_hud.snapshot={"max_hp":max_hp}
 ui.add_child(ability_hud)
 tutorial_banner=Label.new()
 tutorial_banner.name="TutorialBanner"
 tutorial_banner.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 tutorial_banner.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 tutorial_banner.mouse_filter=Control.MOUSE_FILTER_IGNORE
 tutorial_banner.add_theme_stylebox_override("normal",BunkerStyle.surface(Color(0.10,0.15,0.15,0.94),Color("#53645d")))
 ui.add_child(tutorial_banner)
 apply_hud_layout()

func tutorial_key(action: String) -> String:
 return binding_label(int(control_keys.get(action,DEFAULT_KEYS.get(action,KEY_NONE))))
func tutorial_hint() -> String:
 match tutorial_step:
  0: return loc("%s / %s / %s / %s — move two metres")%[tutorial_key("forward"),tutorial_key("left"),tutorial_key("back"),tutorial_key("right")]
  1: return loc("%s aim / %s fire — hit a training target")%[tutorial_key("aim"),tutorial_key("fire")]
  2: return loc("%s — reload after hitting a target")%tutorial_key("reload")
  3: return loc("%s — turn on the flashlight")%tutorial_key("flashlight")
  4: return loc("East lane: cross START, jump, crouch, climb the ramp and reach FINISH")
  5: return loc("Return to the refill station at spawn and press %s")%tutorial_key("interact")
  6: return loc("Buy Calibration at the gold training pedestal (+15% damage)")
  7: return loc("Use the mock research terminal to unlock a training blueprint")
  8: return loc("Buy the blue blueprint; it replaces your active weapon")
  9: return loc("Walk through the training airlock") if tutorial_airlock_open else loc("Open the training airlock with %s")%tutorial_key("interact")
 return loc("Training complete. Use the exit station or Esc to return.")
func update_tutorial() -> void:
 if not tutorial_active or tutorial_step>=TUTORIAL_TOTAL:
  return
 var done:=false
 match tutorial_step:
  0: done=Vector2(player.position.x-tutorial_origin.x,player.position.z-tutorial_origin.z).length()>=2.0
  1: done=shots_hit>0
  2: done=tutorial_reloads>0 and weapon.reload_left<=0.0
  3: done=player.flashlight_enabled
  4: done=course_step==5
  9:
   var offset:=player.position-TUTORIAL_AIRLOCK
   done=tutorial_airlock_open and player.is_on_floor() and absf(offset.x)<1.2 and offset.z>1.0 and offset.z<3.4
 if done:
  tutorial_step+=1
  status="Guided training complete — no XP awarded" if tutorial_step==TUTORIAL_TOTAL else loc("Training step %d/%d complete")%[tutorial_step,TUTORIAL_TOTAL]
func build_tutorial_airlock() -> void:
 var steel:=Color(0.34,0.42,0.43)
 for side in [-1,1]:
  box_at(TUTORIAL_AIRLOCK+Vector3(1.55*side,0.2,1.8),Vector3(0.3,3.0,3.6),steel)
 box_at(TUTORIAL_AIRLOCK+Vector3(0,1.45,0),Vector3(2.8,0.3,0.4),steel)
 tutorial_airlock=box_at(TUTORIAL_AIRLOCK,Vector3(2.8,2.6,0.26),Color(0.26,0.44,0.47))
 course_sign(TUTORIAL_AIRLOCK+Vector3(0,1.95,0),"TRAINING AIRLOCK")
 station(Vector3(TUTORIAL_AIRLOCK.x,0.7,11.3),"Training exit",109)
func open_tutorial_airlock() -> bool:
 if not tutorial_active or tutorial_step!=9 or tutorial_airlock_open or not is_instance_valid(tutorial_airlock):
  return false
 tutorial_airlock_open=true
 tutorial_airlock.position.y=4.2
 status="Airlock open — proceed through the doorway"
 return true
func build_tutorial_shop() -> void:
 # Deliberately isolated: never use the permanent profile or active expedition state.
 tutorial_run=Run.new()
 tutorial_run.credits=150
 tutorial_run.allowed_cards=["damage"]
 tutorial_shop=Shop.new(tutorial_run,2026,999)
 tutorial_shop.offers.assign([
  {"kind":"card","id":"damage","price":45,"sold":false},
  {"kind":"weapon","id":"compact_smg","price":80,"sold":false}
 ])
 for i in range(2):
  var pedestal:=Pedestal.new()
  world.add_child(pedestal)
  pedestal.position=Vector3(-3.2 if i==0 else 3.2,0,6.0)
  tutorial_pedestals.append(pedestal)
 station(Vector3(0,0.7,9.5),"Training research / no permanent XP",112)
 update_tutorial_shop()
func tutorial_offer_text(index: int) -> String:
 if index==1 and not tutorial_research_done:
  return loc("LOCKED BLUEPRINT / Training research required")
 if tutorial_shop.offers[index].sold:
  return loc("SOLD")
 if ui_language=="ru":
  return loc("Calibration — 45 CR\n+15% weapon damage") if index==0 else loc("Compact SMG — 80 CR\nReplaces active weapon")
 return tutorial_shop.describe(index)
func update_tutorial_shop() -> void:
 if tutorial_shop==null:
  return
 for i in range(tutorial_pedestals.size()):
  var offer: Dictionary=tutorial_shop.offers[i]
  var text:=tutorial_offer_text(i)
  tutorial_pedestals[i].present(text,"empty" if offer.sold or (i==1 and not tutorial_research_done) else offer.kind)
func tutorial_research() -> bool:
 if not tutorial_active or tutorial_step!=7 or tutorial_research_done:
  return false
 tutorial_run.allowed.append("compact_smg")
 tutorial_research_done=true
 tutorial_step=8
 status="Training blueprint unlocked — no permanent XP used"
 update_tutorial_shop()
 return true
func tutorial_purchase(index: int) -> bool:
 if not tutorial_active or tutorial_shop==null or index not in [0,1] or has_live_pulse():
  return false
 if (index==0 and tutorial_step!=6) or (index==1 and (tutorial_step!=8 or not tutorial_research_done)):
  return false
 if not tutorial_shop.buy(index,tutorial_shop.revision):
  return false
 if index==0:
  tutorial_step=7
  status="Calibration purchased — training weapon damage increased"
 else:
  if tutorial_run.weapon not in practice_ids:
   practice_ids.append(tutorial_run.weapon)
  practice_reset(tutorial_run.weapon)
  tutorial_step=9
  status="Blueprint equipped — proceed to the training airlock"
 update_tutorial_shop()
 return true
func open_practice(from_hub: bool=false) -> void:
 if in_run: return
 var origin: Dictionary={}
 if from_hub and not practice_mode and not paused and is_instance_valid(player) and is_instance_valid(world):
  origin={"position":player.position,"yaw":player.rotation.y,"pitch":player.pitch,
          "flashlight":player.flashlight_enabled,"class_index":class_index}
 build_world(false,-1,false,{},"standard",true)
 practice_return=origin

func exit_practice() -> void:
 if not practice_mode: return
 var origin:=practice_return.duplicate(true)
 if origin.is_empty():
  show_menu()
  return
 build_world(false)
 player.position=origin.position
 player.rotation.y=origin.yaw
 player.pitch=origin.pitch
 player.camera.rotation.x=player.pitch
 player.velocity=Vector3.ZERO
 if bool(origin.flashlight)!=player.flashlight_enabled:
  player.toggle_flashlight()
 class_index=clampi(int(origin.class_index),0,Classes.IDS.size()-1)
 for item: Node3D in stations:
  if item.get_meta("stage",0)==-8:
   show_agent_profile(item,Classes.IDS[class_index])
   break
 fire_blocked=true

func practice_exit_label() -> String:
 return "Return to main menu" if practice_return.is_empty() else "Return to service wing"

func build_practice_room() -> void:
 var concrete:=RangeArt.CONCRETE
 RangeArt.material(box_at(Vector3(0,-0.25,-6),Vector3(18,0.5,36),concrete),Color("#666964"))
 RangeArt.material(box_at(Vector3(0,2.5,-24),Vector3(18,5,0.4),concrete),concrete)
 RangeArt.material(box_at(Vector3(0,2.5,12),Vector3(18,5,0.4),concrete),concrete)
 for side in [-1,1]:
  RangeArt.material(box_at(Vector3(9*side,2.5,-6),Vector3(0.4,5,36),concrete),concrete)
 RangeArt.overlay(world,{"targets":loc("TARGET LANE"),"vertical":loc("VERTICAL COURSE"),"movement":loc("MOVEMENT COURSE")},graphics_shadows)
 for id in Weapon.DATA:
  if id=="p9" or id in profile.unlocked:
   practice_ids.append(id)
 weapon=Weapon.new()
 shot_rng.seed=19271
 for p in [Vector3(0,0,-6),Vector3(-3,0,-12),Vector3(3,0,-18)]:
  var dummy:=Enemy.new()
  dummy.hp=1000000
  dummy.objective_name="TRAINING TARGET"
  world.add_child(dummy)
  dummy.position=p
  dummy.set_physics_process(false)
  dummy.label.text=loc("TRAINING TARGET / %.0f m")%player.position.distance_to(p)
  dummy.damaged.connect(practice_hit.bind(dummy))
  practice_targets.append(dummy)
  RangeArt.target_finish(dummy,practice_targets.size())
 station(Vector3(-3,0.7,2),"T / E: Weapon selection",110)
 RangeArt.equipment_front(stations.back(),loc("EQUIPMENT"),RangeArt.COLD,-0.35)
 station(Vector3(3,0.7,2),"Reset ammunition / metrics",111)
 RangeArt.equipment_front(stations.back(),loc("REFILL"),RangeArt.WARM,0.35)
 station(Vector3(0,0.7,7),"Return to main menu",109)
 RangeArt.equipment_front(stations.back(),loc("TRAINING EXIT"),RangeArt.COLD,PI)
 build_practice_course()
 build_vertical_training()
 status="Practice only: no XP, discoveries or run progress"

func stair_flight(start: Vector3,count: int,rise: float,tread: float,width: float,color: Color,z_direction: float=-1.0) -> Array[StaticBody3D]:
 var steps: Array[StaticBody3D]=[]
 for i in range(count):
  var h:=float(i+1)*rise
  var body:=box_at(start+Vector3(0,h*0.5,(float(i)+0.5)*tread*z_direction),Vector3(width,h,tread),color.lightened(0.06 if i%2==0 else 0.0))
  body.set_meta("walk_step",true)
  steps.append(body)
 return steps
func build_vertical_training() -> void:
 var steel:=RangeArt.STEEL
 practice_steps=stair_flight(Vector3(-6.8,0,8.5),5,0.2,0.55,2.6,steel)
 for step in practice_steps:
  RangeArt.material(step,steel,1)
  var shape:=step.get_child(1).shape as BoxShape3D
  RangeArt.obstacle_edge(step,shape.size.y*0.5-0.028,0.280,2.54,0.042)
 RangeArt.material(box_at(Vector3(-6.8,0.5,4.85),Vector3(2.6,1.0,1.8),steel),steel,1)
 course_sign(Vector3(-6.8,2.5,7.2),"STAIRS / WALK WITHOUT JUMPING")
 # West lane, physically separated from target lanes.
 RangeArt.material(box_at(Vector3(-4.95,1.35,-10.5),Vector3(0.25,2.7,23),steel),steel,1)
 RangeArt.material(box_at(Vector3(-6.8,1.2,-6.5),Vector3(2.8,2.4,3.0),steel),steel,1)
 practice_ladder=Ladder.new()
 practice_ladder.position=Vector3(-6.8,0,-5.0)
 world.add_child(practice_ladder)
 course_sign(Vector3(-6.8,3.6,-5.0),"E / W S / SPACE: LADDER")
 # Walkable landing and a shuttle at ground level beyond the ladder.
 RangeArt.material(box_at(Vector3(-6.8,1.1,-9),Vector3(2.8,2.2,2),steel),steel,1)
 course_sign(Vector3(-6.8,3.4,-9.5),"Drop to shuttle / jump aboard")
 practice_platform=TrainingPlatform.new()
 practice_platform.position=Vector3(-6.8,0.15,-13.0)
 practice_platform.travel=Vector3(0,0,-7)
 world.add_child(practice_platform)
 course_sign(Vector3(-6.8,2.4,-15.5),"MOVING PLATFORM / SHUTTLE")

func course_sign(pos: Vector3,caption: String) -> void:
 RangeArt.lane_sign(world,Vector3(pos.x,maxf(3.47,pos.y),pos.z),loc(caption),RangeArt.WARM if pos.x>0.0 else RangeArt.COLD,2.57)

func course_marker(z: float,caption: String) -> void:
 RangeArt.material(box_at(Vector3(COURSE_X,0.012,z),Vector3(2.6,0.024,0.18),RangeArt.WARM),RangeArt.WARM,2)
 course_sign(Vector3(COURSE_X,2.4,z),caption)

func build_practice_course() -> void:
 var metal:=RangeArt.STEEL
 var safety:=Color("#83734f")
 # Separate movement lane from the shooting lanes; enter from the south.
 RangeArt.material(box_at(Vector3(4.95,1.35,-10.5),Vector3(0.25,2.7,23),metal),metal,1)
 course_marker(3.0,"MOVEMENT / START")
 var jump_box:=RangeArt.material(box_at(Vector3(COURSE_X,0.18,-1),Vector3(2.8,0.36,0.6),safety),safety,1)
 RangeArt.obstacle_edge(jump_box,0.049,0.304,2.72,0.166)
 course_sign(Vector3(COURSE_X,2.4,-1),"SPACE / JUMP")
 for side in [-1,1]:
  RangeArt.material(box_at(Vector3(COURSE_X+side*1.35,0.675,-5),Vector3(0.24,1.35,3.0),metal),metal,1)
 var crawl_top:=RangeArt.material(box_at(Vector3(COURSE_X,1.48,-5),Vector3(2.9,0.26,3.0),metal),metal,1)
 RangeArt.obstacle_edge(crawl_top,0.015,1.505,2.86,0.162)
 course_sign(Vector3(COURSE_X,2.4,-4),"CTRL / CROUCH")
 var ascent:=box_at(Vector3(COURSE_X,0.50,-11.5),Vector3(2.8,0.22,sqrt(17.44)),metal)
 ascent.rotation.x=atan2(1.2,4.0)
 RangeArt.material(ascent,metal,1)
 RangeArt.material(box_at(Vector3(COURSE_X,0.6,-15),Vector3(2.8,1.2,3.0),metal),metal,1)
 course_sign(Vector3(COURSE_X,3.2,-14.5),"RAMP / HIGH PLATFORM")
 var descent:=box_at(Vector3(COURSE_X,0.50,-18),Vector3(2.8,0.22,sqrt(10.44)),metal)
 descent.rotation.x=-atan2(1.2,3.0)
 RangeArt.material(descent,metal,1)
 course_marker(-21,"FINISH")
 course_sign(Vector3(COURSE_X,2.4,-22),"Return to start to retry")

func update_practice_course(delta: float) -> void:
 var p: Vector3=player.global_position
 var in_lane:=absf(p.x-COURSE_X)<1.25
 if not in_lane or p.z>5.0 or p.z< -23.0:
  if course_step in [1,2,3,4]:
   course_step=0
   course_time=0.0
  return
 if p.z>=2.4 and p.z<=3.6 and player.is_on_floor():
  if course_step==0 or course_step==5:
   course_step=1
   course_time=0.0
 if course_step in [1,2,3,4]: course_time+=maxf(0.0,delta)
 match course_step:
  1:
   if absf(p.z+1.0)<0.95 and p.y>=0.28:
    course_step=2
  2:
   if absf(p.z+5.0)<1.0 and player.crouched:
    course_step=3
  3:
   if absf(p.z+14.5)<1.4 and p.y>=1.05 and player.is_on_floor():
    course_step=4
  4:
   if p.z<=-20.6 and p.y<0.2 and player.is_on_floor():
    course_step=5
    if course_best<=0.0 or course_time<course_best: course_best=course_time
    status=loc("Movement course complete — %.2fs")%course_time

func practice_hit(event: Dictionary,dummy: Enemy) -> void:
 if not practice_mode or not is_instance_valid(dummy): return
 practice_damage+=int(event.get("amount",0))
 dummy.hp=dummy.max_hp
 dummy.label.text=loc("TRAINING TARGET / HIT %d")%int(event.get("amount",0))
 hit_timer=0.15

func practice_reset(next_weapon: String) -> bool:
 if not practice_mode or next_weapon not in practice_ids or has_live_pulse():
  return false
 weapon=Weapon.new()
 if next_weapon!="p9": weapon.equip(next_weapon)
 weapon_view.equip(weapon.id)
 shots_fired=0
 shots_hit=0
 practice_damage=0
 practice_elapsed=0.0
 fire_blocked=true
 status="Ready — training metrics reset"
 return true

func practice_fire() -> bool:
 if not practice_mode or not weapon.fire(): return false
 shots_fired+=1
 var spec: Array=weapon.spec()
 var hit_shot:=false
 for pellet in range(int(spec[7])):
  var movement_factor:=1.0+minf(0.6,Vector2(player.velocity.x,player.velocity.z).length()*0.06)
  var spread:=float(spec[8])*movement_factor*(0.55 if player.aiming else 1.0)
  if weapon.id=="pulse":
   var projectile:=Pulse.new()
   projectile.owner_body=player
   projectile.direction=aim_direction(spread)
   projectile.damage=int(spec[1])
   projectile.impact.connect(func(hit: bool):
    if practice_mode and hit: shots_hit+=1)
   world.add_child(projectile)
   projectile.global_position=player.camera.global_position
  else:
   var hit:=ray(80.0,spread)
   if not hit.is_empty() and hit.collider is Enemy and hit.collider in practice_targets:
    var training_damage:=roundi(float(spec[1])*(Effects.damage(tutorial_run) if tutorial_active and tutorial_run!=null else 1.0))
    if hit.collider.hurt(training_damage):
     hit_shot=true
 if hit_shot: shots_hit+=1
 player.add_recoil(0.0 if reduced_motion else (0.018 if bool(spec[6]) else 0.035))
 weapon_view.shot(0.0 if reduced_motion else (0.025 if bool(spec[6]) else 0.045))
 return true

func update_practice_hud(spec: Array) -> void:
 if not is_instance_valid(practice_hud): return
 var guide:=tutorial_active
 var part:=clampi(course_step,0,COURSE_NAMES.size()-1)
 var next_text:=loc(COURSE_NAMES[part])
 if part==1: next_text=loc("[%s] Jump hurdle")%tutorial_key("jump")
 if part==2: next_text=loc("[%s] Crouch tunnel")%tutorial_key("crouch")
 var progress:=clampi(part-1,0,4)
 var relevant:=absf(player.position.x-COURSE_X)<1.85 and player.position.z<5.25
 var best_text: String=loc("%.2f s")%course_best if course_best>0.0 else "—"
 var finished:=part==5
 var echoed_finish:=finished and status==loc("Movement course complete — %.2fs")%course_time
 practice_hud.update_snapshot({
  "title":loc("GUIDED PRACTICE") if guide else loc("PRACTICE / NO PROGRESSION"),
  "primary":(loc("Lesson %d / %d")%[mini(tutorial_step+1,TUTORIAL_TOTAL),TUTORIAL_TOTAL] if tutorial_step<TUTORIAL_TOTAL else loc("Training complete")) if guide else "%s  ·  %d / %d"%[loc(str(spec[0])),weapon.magazine,weapon.reserve],
  "secondary":(loc("Credits %d  ·  Cards %d")%[tutorial_run.credits,tutorial_run.cards.size()] if tutorial_run!=null and tutorial_step>=5 else "") if guide else loc("Hits %d / %d  ·  Damage %d  ·  DPS %.1f")%[shots_hit,shots_fired,practice_damage,practice_damage/maxf(0.1,practice_elapsed)],
  "status":"" if guide or echoed_finish or status=="Practice only: no XP, discoveries or run progress" else loc(status),
  "course":(not guide or tutorial_step==4) and (relevant or part>0),
  "course_title":loc("OBSTACLE COURSE") if part==0 or finished else loc("OBSTACLES  %d / 4")%mini(4,part),
  "next":loc("Course complete") if finished else next_text,
  "time":loc("Time %.2f s  ·  Best %s")%[course_time,best_text],
  "completed":4 if finished else progress
 })

func tick_practice(delta: float) -> void:
 weapon.tick(delta)
 update_practice_course(delta)
 if shots_fired>0: practice_elapsed+=delta
 if fire_blocked and not Input.is_action_pressed("fire"): fire_blocked=false
 if Input.is_action_just_pressed("reload"):
  var before_reload: float=weapon.reload_left
  weapon.reload()
  if tutorial_active and tutorial_step==2 and before_reload<=0 and weapon.reload_left>0:
   tutorial_reloads+=1
 var spec: Array=weapon.spec()
 var wants_fire:=Input.is_action_pressed("fire") if bool(spec[6]) else Input.is_action_just_pressed("fire")
 if wants_fire and not fire_blocked: practice_fire()
 weapon_view.update(delta,player.aiming,weapon.reload_left>0 or weapon.equip_left>0)
 update_tutorial()
 update_practice_hud(spec)
 if tutorial_active:
  tutorial_banner.text=tutorial_hint()
  tutorial_banner.size.y=0
  tutorial_banner.position.y=get_viewport().get_visible_rect().size.y-tutorial_banner.size.y-32.0*AbilityHud.effective_scale(hud_scale,get_viewport().get_visible_rect().size)
  ability_hud.health=hp
  ability_hud.armor=armor
  ability_hud.gun_name=loc(str(spec[0]))
  ability_hud.magazine=weapon.magazine
  ability_hud.reserve=weapon.reserve
  ability_hud.low_ammo=weapon.magazine<=maxi(1,floori(weapon.capacity()*0.2))
  ability_hud.status_text=("[%s] "%tutorial_key("reload")+loc("RELOAD")) if ability_hud.low_ammo and weapon.reserve>0 and weapon.reload_left<=0 else ""
  ability_hud.queue_redraw()
 prompt.hide()
 prompt.text=""
 prompt.size.y=0
 if is_instance_valid(player.ladder):
  cancel_h02_xp()
  prompt.show()
  prompt.text=loc("%s / %s climb | %s / %s detach")%[tutorial_key("forward"),tutorial_key("back"),tutorial_key("interact"),tutorial_key("jump")]
  return
 if player.nearby_ladder()!=null:
  cancel_h02_xp()
  prompt.show()
  prompt.text=tutorial_key("interact")+": "+loc("Mount ladder")
  return
 var hit:=ray(2.5)
 if hit.is_empty(): return
 if tutorial_active and hit.collider==tutorial_airlock:
  prompt.show()
  prompt.text=tutorial_key("interact")+": "+loc("Open training airlock") if tutorial_step==9 else "Training airlock locked until the blueprint lesson is complete"
  if Input.is_action_just_pressed("interact"):
   open_tutorial_airlock()
  return
 if tutorial_active and hit.collider is Pedestal and hit.collider in tutorial_pedestals:
  prompt.show()
  var index:=tutorial_pedestals.find(hit.collider)
  prompt.text=tutorial_key("interact")+": "+tutorial_offer_text(index)
  if Input.is_action_just_pressed("interact") and not tutorial_purchase(index):
   status="Follow the current training step / offer unavailable"
  return
 if not hit.collider in stations: return
 prompt.show()
 var stage: int=hit.collider.get_meta("stage")
 match stage:
  112:
   prompt.text=tutorial_key("interact")+": "+loc("Unlock training blueprint")
   if Input.is_action_just_pressed("interact") and not tutorial_research():
    status="Training research locked or already completed"
  109:
   prompt.text=tutorial_key("interact")+": "+loc(practice_exit_label())
   if Input.is_action_just_pressed("interact"): exit_practice.call_deferred()
  110:
   var next: String=practice_ids[posmod(practice_ids.find(weapon.id)+1,practice_ids.size())]
   prompt.text=tutorial_key("interact")+" / "+tutorial_key("cycle")+": "+loc("Next researched blueprint — %s")%str(Weapon.DATA[next][0])
   if Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("cycle"):
    if not practice_reset(next): status="Wait for projectile to settle"
  111:
   prompt.text=tutorial_key("interact")+": "+loc("Refill ammunition and clear metrics")
   if Input.is_action_just_pressed("interact"):
    if not practice_reset(weapon.id): status="Wait for projectile to settle"
    elif tutorial_active and tutorial_step==5:
     tutorial_step=6
     status="Refill complete — visit the gold card pedestal"

func wall(center: Vector3,direction: Vector2i,opening: bool,half: Vector2,height: float,color: Color,research: bool=false) -> void:
 var normal:=Vector3(direction.x,0,direction.y)
 var tangent:=Vector3(-direction.y,0,direction.x)
 var base:=center+normal*(half.x if direction.x!=0 else half.y)+Vector3.UP*height*0.5
 var length:=2.0*(half.y if direction.x!=0 else half.x)+0.4
 if not opening:
  research_body(box_at(base,Vector3(0.4,height,length) if direction.x!=0 else Vector3(length,height,0.4),color),research,ResearchArt.WALL)
 else:
  var segment: float=(length-3.4)/2.0
  var size:=Vector3(0.4,height,segment) if direction.x!=0 else Vector3(segment,height,0.4)
  for sign_value in [-1,1]:
   research_body(box_at(base+tangent*float(sign_value)*(1.7+segment/2.0),size,color),research,ResearchArt.WALL)
  var header_height:=height-3.0
  var header:=Vector3(0.4,header_height,3.4) if direction.x!=0 else Vector3(3.4,header_height,0.4)
  research_body(box_at(center+normal*(half.x if direction.x!=0 else half.y)+Vector3.UP*(3.0+header_height*0.5),header,color),research,ResearchArt.WALL)
func build_footprint_shell(center: Vector3, segments: Array[Dictionary], outline: PackedVector2Array, hole: PackedVector2Array, height: float, floor_color: Color, wall_color: Color, research: bool, polished: Color, outdoors: bool) -> void:
 for deck in Footprint.decks(outline,hole):
  var p:=deck.get_center()
  var slab_size:=deck.size+Vector2(0.06,0.06)
  research_body(box_at(center+Vector3(p.x,-0.25,p.y),Vector3(slab_size.x,0.5,slab_size.y),floor_color),research,polished)
  if not outdoors:
   research_body(box_at(center+Vector3(p.x,height+0.15,p.y),Vector3(slab_size.x,0.3,slab_size.y),wall_color),research,ResearchArt.CEILING)
 for segment in segments:
  var a: Vector2=segment.a
  var b: Vector2=segment.b
  var m: Vector2=(a+b)*0.5
  var d: Vector2=(b-a).abs()
  var wall_height: float=height-3.0 if segment.header else height
  var base: float=3.0 if segment.header else 0.0
  # Close overlaps on the contour without reducing the actual doorway.
  var size:=Vector3(0.4,wall_height,d.y+0.03) if d.x<0.001 else Vector3(d.x+0.03,wall_height,0.4)
  var body:=box_at(center+Vector3(m.x,base+wall_height*0.5,m.y),size,wall_color)
  body.set_meta("footprint_wall",true)
  research_body(body,research,ResearchArt.WALL)

func research_body(body: StaticBody3D, enabled: bool, tint: Color) -> void:
 if enabled: ResearchArt.material(body,tint,3)

func tree_trunk(pos: Vector3,size: Vector3,color: Color) -> void:
 var body:=StaticBody3D.new()
 world.add_child(body)
 body.position=pos
 var cylinder:=CylinderMesh.new()
 cylinder.top_radius=size.x*0.32
 cylinder.bottom_radius=size.x*0.5
 cylinder.height=size.y
 cylinder.radial_segments=7
 var mesh:=MeshInstance3D.new()
 mesh.mesh=cylinder
 var mat:=StandardMaterial3D.new()
 mat.albedo_color=color
 mesh.material_override=mat
 body.add_child(mesh)
 var collision:=CollisionShape3D.new()
 var shape:=CylinderShape3D.new()
 shape.radius=size.x*0.5
 shape.height=size.y
 collision.shape=shape
 body.add_child(collision)
 # Broken branches stay above the capsule path.
 var branch:=MeshInstance3D.new()
 var limb:=CylinderMesh.new()
 limb.top_radius=0.05
 limb.bottom_radius=0.17
 limb.height=1.5
 limb.radial_segments=5
 branch.mesh=limb
 branch.material_override=mat
 body.add_child(branch)
 branch.position=Vector3(0.5,0.6,0)
 branch.rotation.z=-0.9
func build_floor() -> void:
 var research_sector:=sector==1 and geometry_version>=7
 var labels: Dictionary={}
 if research_sector:
  labels={"intake":loc("RESEARCH INTAKE"),"hall":loc("RESEARCH HALL 01"),"passage":loc("SECTOR PASSAGE")}
  labels[0]=labels.intake
  labels[1]=labels.hall
  labels[2]=loc("SERVICE LOOP") if layout.footprint_style(2)=="loop" else loc("RESEARCH HALL 02")
  if layout.footprint_style(2)=="fork": labels[2]=loc("SERVICE FORK")
  labels.fork_split=loc("WEST / EAST WING")
  labels.fork_alcove=loc("RELAY ALCOVE")
  labels.loop_split=loc("BYPASS 01 / 02")
  for i in range(5,layout.rooms.size()):
   var slot:=ResearchServices.code(layout.rooms[i].kind)
   if slot>=0: labels[i]=loc(ResearchServices.KEYS[slot])
 for i in range(layout.rooms.size()):
  var center := layout.center(i)
  var kind: String=layout.rooms[i].kind
  var service_slot:=ResearchServices.code(kind) if research_sector else -1
  var research:=research_sector and (i in [0,1,2] or service_slot>=0)
  var polished_floor: Color=ResearchServices.COLORS[service_slot] if service_slot>=0 else ResearchArt.FLOOR
  var color := Color(0.36,0.40,0.39)
  if kind in ["shop","wheel","cleanser","supply"]:
   color=Color(0.28,0.43,0.38)
  elif kind=="boss":
   color=Color(0.44,0.31,0.31)
  color=color.lerp([Color(0.35,0.40,0.39),Color(0.44,0.36,0.28),Color(0.35,0.31,0.43)][sector-1],0.3)
  var module: Dictionary=layout.module(i)
  var half: Vector2=module.half
  var height: float=module.height
  if geometry_version>=2: color=color.lerp(Modules.COLORS[sector-1],0.65)
  var wall_color: Color=Modules.WALLS[sector-1] if geometry_version>=2 else Color(0.29,0.34,0.34)
  var outdoors: bool=geometry_version>=3 and sector==3 and kind in ["combat","boss","explore","event"]
  var contour: PackedVector2Array=layout.outline(i) if not layout.footprint_style(i).is_empty() else PackedVector2Array()
  var hole: PackedVector2Array=layout.interior(i)
  var service_fork:=layout.footprint_style(i)=="fork"
  var service_loop:=not hole.is_empty()
  var narrow_wings:=service_loop or service_fork
  if not contour.is_empty():
   build_footprint_shell(center,layout.wall_edges(i),contour,hole,height,color,wall_color,research,polished_floor,outdoors)
  else:
   research_body(box_at(center+Vector3(0,-0.25,0),Vector3(half.x*2+0.4,0.5,half.y*2+0.4),color),research,polished_floor)
   if not outdoors:
    research_body(box_at(center+Vector3.UP*(height+0.15),Vector3(half.x*2+0.4,0.3,half.y*2+0.4),wall_color),research,ResearchArt.CEILING)
  var lamp := OmniLight3D.new()
  lamp.omni_range=13.0
  lamp.light_energy=0.74 if research else 1.1
  lamp.light_color=[Color(0.89,0.95,1.0),Color(1.0,0.82,0.62),Color(0.83,0.79,1.0)][sector-1]
  world.add_child(lamp)
  lamp.position=center+Vector3(0,height-0.5,-4.8) if service_fork else (center+Vector3(0,height-0.5,4.7) if service_loop else center+Vector3.UP*(height-0.5))
  if narrow_wings:
   # Light marks the two approaches and the optional dead-end.
   var lamps: Array[Vector3]=[Vector3(-4.3,height-0.65,-0.5),Vector3(4.5,height-0.65,-0.5),Vector3(5.35,height-0.65,5.05),Vector3(0,height-0.65,-5.5)]
   if service_fork: lamps.assign([Vector3(-4.3,height-0.65,3.35),Vector3(4.5,height-0.65,0.0),Vector3(5.05,height-0.65,4.95),Vector3(-0.95,height-0.65,0.0),Vector3(-4.05,height-0.65,-4.45)])
   for light_index in range(lamps.size()):
    var lane_light:=OmniLight3D.new()
    lane_light.light_color=Color("#e7ba77") if light_index in [0,2] else Color("#a3ced6")
    lane_light.omni_range=7.6
    lane_light.light_energy=0.9 if light_index!=2 else 0.6
    world.add_child(lane_light)
    lane_light.position=center+lamps[light_index]
  var obstacles: Array=[]
  var architecture:=Modules.architecture(kind,layout.rooms[i].variant,sector,geometry_version)
  if narrow_wings: architecture.clear()
  for prop in architecture:
   if not contour.is_empty() and not Footprint.fits_box(prop.position,prop.size,contour): continue
   var architecture_body:=box_at(center+prop.position,prop.size,prop.color)
   architecture_body.set_meta("module_structure",i)
   if research: ResearchArt.fixture(architecture_body,prop.size,false)
   if float(prop.position.y)-float(prop.size.y)*0.5<1.8:
    var footprint:=Vector2(prop.size.x,prop.size.z)
    obstacles.append(Rect2(Vector2(prop.position.x,prop.position.z)-footprint*0.5,footprint))
  if kind=="combat":
   var covers:=Modules.cover(layout.rooms[i].variant,sector,geometry_version)
   if narrow_wings: covers.clear()
   for spec in covers:
    var p: Vector3=spec.position
    var size: Vector3=spec.size
    if not contour.is_empty() and not Footprint.fits_box(p,size,contour): continue
    var footprint:=Vector2(size.x,size.z)
    obstacles.append(Rect2(Vector2(p.x,p.z)-footprint*0.5,footprint))
    if spec.form=="trunk":
     tree_trunk(center+p,size,spec.color)
    else:
     var cover_body:=box_at(center+p,size,spec.color)
     if research: ResearchArt.fixture(cover_body,size,true)
   if geometry_version>=3 and sector==2:
    var zone:=ElectricalZone.new()
    world.add_child(zone)
    zone.position=center+Vector3(-4.5,0.035,2.1)
    zone.strike.connect(func(amount: int): on_damage(amount,"electrical"))
    electrical_zones.append(zone)
  if geometry_version>=3 and sector==2 and kind in ["combat","event","explore"]:
   # Overhead conduit does not obstruct doors or the player capsule.
   box_at(center+Vector3(0,height-0.65,0),Vector3(half.x*2-0.6,0.4,0.8),Color(0.26,0.29,0.29))
  if kind=="boss" and boss_version>=2:
   # Different cover geometry, while all mandatory doorway axes remain clear.
   var cover: Array[Vector3]=[]
   match sector:
    1: cover.assign([Vector3(-3.1,0.9,-4.8),Vector3(3.1,0.9,4.8)])
    2: cover.assign([Vector3(-4.8,0.7,-2.8),Vector3(4.8,0.7,2.8),Vector3(-2.8,0.7,4.8)])
    3: cover.assign([Vector3(-2.8,1.3,-4.9),Vector3(2.8,1.3,4.9)])
   for p in cover:
    var footprint:=Vector2(1.0,1.0) if sector==3 else Vector2(1.25,1.2)
    if not contour.is_empty() and not Footprint.fits_box(p,Vector3(footprint.x,p.y*2,footprint.y),contour): continue
    obstacles.append(Rect2(Vector2(p.x,p.z)-footprint*0.5,footprint))
    box_at(center+p,Vector3(footprint.x,p.y*2,footprint.y),[Color(0.35,0.46,0.53),Color(0.35,0.44,0.29),Color(0.43,0.34,0.53)][sector-1])
  if geometry_version>=10 and kind in ["combat","boss"] and not narrow_wings:
   var route: Dictionary=Modules.vertical_route(layout.rooms[i].variant,sector)
   var route_x: float=route.x
   var route_start_z: float=route.start_z
   var route_direction: float=route.direction
   var stair_count:=6
   var stair_rise:=0.18
   var stair_tread:=0.58
   var stair_width:=1.3
   var landing_depth:=1.8
   var landing_z: float=route_start_z+route_direction*(float(stair_count)*stair_tread+landing_depth*0.5-0.03)
   var stair_parts:=stair_flight(center+Vector3(route_x,0,route_start_z),stair_count,stair_rise,stair_tread,stair_width,wall_color.lightened(0.10),route_direction)
   for stair_index in range(stair_parts.size()):
    var stair: StaticBody3D=stair_parts[stair_index]
    if research: ResearchArt.stair_face(stair,route_direction,stair_width,stair_tread)
    stair.set_meta("arena_vertical",i)
    stair.set_meta("module_structure",i)
    var stair_z: float=route_start_z+route_direction*(float(stair_index)+0.5)*stair_tread
    obstacles.append(Rect2(Vector2(route_x,stair_z)-Vector2(stair_width*0.5,stair_tread*0.5),Vector2(stair_width,stair_tread)))
   var landing_y: float=stair_rise*float(stair_count)-0.09
   var stair_landing:=box_at(center+Vector3(route_x,landing_y,landing_z),Vector3(stair_width,0.18,landing_depth),wall_color)
   if research: ResearchArt.material(stair_landing,ResearchArt.STEEL,1)
   stair_landing.set_meta("arena_vertical",i)
   stair_landing.set_meta("arena_landing",true)
   stair_landing.set_meta("module_structure",i)
   stair_landing.set_meta("walk_step",true)
   obstacles.append(Rect2(Vector2(route_x,landing_z)-Vector2(stair_width*0.5,landing_depth*0.5),Vector2(stair_width,landing_depth)))
  if geometry_version>=8 and kind=="event":
   obstacles.append(Rect2(Vector2(2.35,-3.4),Vector2(1.3,0.8)))
   obstacles.append(Rect2(Vector2(-5.45,-5.45),Vector2(1.3,1.3)))
  if kind in ["combat","boss"] or (geometry_version>=8 and kind=="event"):
   navigation_rooms[i]=Navigation.new(center,obstacles,half if geometry_version>=3 else Vector2(7,7),contour,hole)
  if contour.is_empty():
   for dir in Layout.DIRS:
    wall(center,dir,layout.has_opening(i,dir),half,height,wall_color,research)
  if service_slot>=0:
   var side_labels:=labels.duplicate()
   side_labels.note=loc(ResearchServices.NOTES[service_slot])
   ResearchServices.add(world,layout,i,side_labels,graphics_shadows)
  elif research:
   ResearchArt.room(world,layout,i,labels,graphics_shadows)
  # Room identity is displayed in HUD and map, not oversized world-space debug text.
 for edge in layout.links:
  var first := layout.center(edge.x)
  var second := layout.center(edge.y)
  var signed_link:=research_sector and edge.x in labels and edge.y in labels
  var adjacent:=research_sector and (labels.has(edge.x) or labels.has(edge.y))
  var corridor:=Modules.corridor(first,second,layout.module(edge.x).half,layout.module(edge.y).half)
  var middle: Vector3=corridor.middle
  var along_x: bool=corridor.along_x
  var length: float=corridor.length
  var size := Vector3(length,0.5,3.8) if along_x else Vector3(3.8,0.5,length)
  ResearchArt.seam(box_at(middle+Vector3.DOWN*0.25,size,Color(0.33,0.38,0.37)),adjacent,along_x,ResearchArt.FLOOR)
  ResearchArt.seam(box_at(middle+Vector3.UP*4.15,Vector3(size.x,0.3,size.z),Color(0.26,0.30,0.30)),adjacent,along_x,ResearchArt.CEILING)
  var side := Vector3(0,0,1.9) if along_x else Vector3(1.9,0,0)
  var wall_size := Vector3(length,4,0.4) if along_x else Vector3(0.4,4,length)
  for sign_value in [-1,1]:
   ResearchArt.seam(box_at(middle+Vector3.UP*2+side*float(sign_value),wall_size,Color(0.29,0.34,0.34)),adjacent,along_x,ResearchArt.WALL)
  if signed_link: ResearchArt.passage(world,corridor,graphics_shadows,edge==Vector2i(0,1))
  if edge==Vector2i(2,3):
   var gate_size := Vector3(0.4,3.2,3.4) if along_x else Vector3(3.4,3.2,0.4)
   boss_gate=box_at(middle+Vector3.UP*1.6,gate_size,Color(0.65,0.29,0.19))
  elif edge==Vector2i(3,4) and boss_version>=2:
   var gate_size := Vector3(0.4,3.2,3.4) if along_x else Vector3(3.4,3.2,0.4)
   exit_gate=box_at(middle+Vector3.UP*1.6,gate_size,Color(0.46,0.25,0.25))
func discover_room() -> void:
 var id := layout.room_at(player.global_position)
 if id<0:
  return
 current_room=id
 if visited.has(id):
  return
 visited[id]=true
 run_state.events.publish("room_entered",{"room":id,"sector":sector})
 var kind: String=layout.rooms[id].kind
 status="Entered "+kind
 if not room_enemies.has(id):
  return
 var center := layout.center(id)
 var offsets := [Vector3(-3,0.1,-2),Vector3(3,0.1,-2),Vector3(0,0.1,3)]
 if layout.footprint_style(id)=="loop":
  offsets=[Vector3(-4.15,0.1,-2.25),Vector3(4.3,0.1,0.85),Vector3(0,0.1,-5.6)]
 elif layout.footprint_style(id)=="fork":
  offsets=[Vector3(-4.15,0.1,2.65),Vector3(4.25,0.1,0.55),Vector3(-0.25,0.1,-4.65)]
 for i in range(int(room_enemies[id])):
  var foe := Enemy.new()
  foe.target=player
  foe.confined=true
  foe.room_center=center
  foe.navigation=navigation_rooms.get(id)
  foe.boss=kind=="boss"
  if foe.boss:
   foe.hp=360+120*(sector-1)
   foe.boss_name=["WARDEN","OVERSEER","NULL GUARD"][sector-1]
   foe.boss_style=sector
   if boss_version==2:
    foe.boss_name=BossRules.NAMES[sector-1]
    foe.boss_rules=BossRules.new(sector,foe.hp)
  else:
   var types: Array=Encounters.roster(sector,id,difficulty)
   foe.configure(types[i],sector)
   if geometry_version>=3 and sector==3: foe.vision_range=9.5
   foe.set_elite(Encounters.elite(sector,id,i,layout.seed_value,difficulty))
  world.add_child(foe)
  foe.position=center+(Vector3(0,0.1,0) if foe.boss else offsets[i])
  foe.damaged.connect(on_enemy_damage)
  foe.defeated.connect(on_kill.bind(id,foe))
  foe.strike.connect(on_damage)
  run_state.events.publish("enemy_seen",{"enemy":foe.archetype,"boss":foe.boss,"boss_id":Discoveries.BOSSES[sector-1] if foe.boss else ""})
  if foe.boss and foe.boss_rules!=null:
   boss_encounter=BossEncounter.new()
   world.add_child(boss_encounter)
   boss_encounter.setup(foe,player,center,sector,layout.outline(id) if not layout.footprint_style(id).is_empty() else PackedVector2Array())
   boss_encounter.pattern_scale=RunConfig.pattern_scale(difficulty)
   boss_encounter.auxiliary_spawned.connect(connect_boss_auxiliary)
   boss_encounter.auxiliary_defeated.connect(on_boss_auxiliary_killed)
   boss_encounter.damage.connect(on_damage)
func connect_boss_auxiliary(foe: Enemy) -> void:
 foe.damaged.connect(on_enemy_damage)
 foe.strike.connect(on_damage)
 if foe.objective_name.is_empty():
  run_state.events.publish("enemy_seen",{"enemy":foe.archetype,"boss":false})
func on_boss_auxiliary_killed(foe: Enemy) -> void:
 if ended or not foe.objective_name.is_empty(): return
 kills+=1
 run_state.credits+=Effects.kill_credits(run_state,Economy.kill_reward(false,true))
 heal(Effects.kill_heal(run_state))
 weapon.reserve+=2*Catalog.count(run_state.cards,"scavenger")
 ability.cooldown=maxf(0,ability.cooldown-Catalog.count(run_state.cards,"synchrony"))
func update_gate(i: int) -> void:
 var gate: StaticBody3D = gates[i]
 # Lift the door; the same collision follows the visible geometry.
 gate.position.y = 4.5 if profile.available(i) else 1.5
func update_card_gate(stage: int,animate: bool) -> void:
 var gate: StaticBody3D=card_gates[stage]
 var y: float=4.5 if profile.card_stage_available(stage) else 1.5
 var label: Label3D=card_gate_labels[stage]
 var current:=profile.card_stage_level(stage)
 var total: int=Catalog.RESEARCH[stage].size()
 label.text="%s %d/%d\n%s"%[loc(Catalog.RESEARCH_NAMES[stage]),current,total,loc("COMPLETE" if current==total else ("OPEN" if profile.card_stage_available(stage) else "LOCKED"))]
 if is_equal_approx(gate.position.y,y):
  return
 if card_gate_tweens.has(stage) and card_gate_tweens[stage].is_valid():
  card_gate_tweens[stage].kill()
 if animate:
  var tween:=gate.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
  tween.tween_property(gate,"position:y",y,0.75).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
  card_gate_tweens[stage]=tween
 else:
  gate.position.y=y
func research_card(stage: int) -> bool:
 if in_run or not can_save:
  return false
 var before_xp:=profile.xp
 var before_level:=profile.card_level
 if not profile.research_card(stage):
  status="Card research locked, complete or insufficient XP"
  return false
 if not store.save_profile(profile):
  profile.xp=before_xp
  profile.card_level=before_level
  status="Research save failed; rolled back"
  return false
 status="Card researched: "+str(Catalog.DATA[profile.card_pool().back()][0])
 for i in card_gates:
  update_card_gate(i,true)
 refresh_workshop_cabinets()
 return true
func research_meta(is_location: bool) -> bool:
 if in_run or not can_save:
  return false
 var before_xp:=profile.xp
 var before_economy:=profile.economy_level
 var before_location:=profile.location_level
 var success:=profile.research_location() if is_location else profile.research_economy()
 if not success:
  status="Research complete or insufficient XP"
  return false
 if not store.save_profile(profile):
  profile.xp=before_xp
  profile.economy_level=before_economy
  profile.location_level=before_location
  status="Research save failed; rolled back"
  return false
 status="Unlocked "+str(Progression.LOCATION_NAMES[profile.location_level-1]) if is_location else "Starting credits: %d"%profile.starting_credits()
 return true
func aim_direction(spread: float) -> Vector3:
 var cam: Camera3D=player.camera
 var direction: Vector3=-cam.global_transform.basis.z
 if spread>0:
  direction=(direction+cam.global_transform.basis.x*shot_rng.randf_range(-spread,spread)+cam.global_transform.basis.y*shot_rng.randf_range(-spread,spread)).normalized()
 return direction
func ray(distance: float, spread: float = 0.0) -> Dictionary:
 var origin:=player.camera.global_position
 var direction:=aim_direction(spread)
 var query := PhysicsRayQueryParameters3D.create(origin,origin+direction*distance)
 query.exclude = [player.get_rid()]
 return player.get_world_3d().direct_space_state.intersect_ray(query)
func on_enemy_damage(event: Dictionary) -> void:
 if not in_run or ended or run_state==null:
  return
 var chain:=int(event.get("chain",0))
 if event.get("objective",false):
  var objective_event:=event.duplicate(true)
  objective_event["enemy"]=""
  objective_event["lethal"]=false
  run_state.events.publish("hit",objective_event,chain)
  return
 var hit_id:=run_state.events.publish("hit",event,chain)
 if event.get("critical",false):
  run_state.events.publish("critical",event,chain if chain>0 else hit_id)
 if event.lethal:
  run_state.events.publish("kill",event,chain if chain>0 else hit_id)
func shot_source(critical: bool) -> Dictionary:
 return {"source":"weapon","weapon":weapon.id,"airborne":not player.is_on_floor(),"critical":critical,"chain":shot_chain}
func launch_pulse(spread: float,damage: int,critical: bool=false) -> void:
 var projectile:=Pulse.new()
 projectile.owner_body=player
 projectile.direction=aim_direction(spread)
 projectile.damage=damage
 var context:=CardEvents.new(card_events.rng.randi())
 context.begin_shot()
 projectile.hit_handler=apply_card_hit.bind(context,run_state.cards.duplicate(),float(stats.technology),shot_source(critical))
 projectile.impact.connect(on_pulse_impact)
 world.add_child(projectile)
 projectile.global_position=player.camera.global_position
func on_pulse_impact(success: bool) -> void:
 if not in_run or ended:
  return
 if success:
  shots_hit+=1
  hit_timer=0.15
 else:
  missed_shot()
func missed_shot() -> void:
 run_state.credits=maxi(0,run_state.credits-2*Effects.count(run_state,"leaky_pocket"))
 var cost:=Effects.count(run_state,"boomerang")
 if cost>0:
  var old_hp:=hp
  hp=maxi(0,hp-cost)
  regen_delay=5.0
  run_state.events.publish("damage_received",{"amount":old_hp-hp,"source":"curse"})
  resolve_lethal("curse")
func resolve_lethal(reason: String="combat") -> void:
 if hp>0 or ended:
  return
 if Catalog.count(run_state.cards,"second_wind")>0 and not run_state.second_wind_used:
  run_state.second_wind_used=true
  hp=maxi(1,roundi(max_hp*0.25))
  ability_feedback("SECOND WIND")
  return
 ended=true
 call_deferred("finish_run",false,reason)
func hit_with_cards(foe: Enemy,damage: int,critical: bool=false) -> bool:
 return apply_card_hit(foe,damage,card_events,run_state.cards,float(stats.technology),shot_source(critical))
func apply_card_hit(foe: Enemy,damage: int,context: CardEvents,deck: Dictionary,technology: float,source: Dictionary) -> bool:
 if foe.dead or ended:
  return false
 var result:=context.hit_effects(deck,foe.slow_left>0,damage,technology)
 var origin:=foe.global_position+Vector3.UP*0.85
 if not foe.hurt(damage+int(result.thermal),source):
  return false
 if not foe.dead:
  if result.fire:
   foe.apply_status("burn",3.0*technology,int(result.burn))
  if result.cold:
   foe.apply_status("slow",2.5*technology)
 if result.chain:
  var targets: Array[Enemy]=[]
  for node in world.get_children():
   if node is Enemy and node!=foe and not node.dead and node.global_position.distance_to(foe.global_position)<5.0:
    targets.append(node)
  targets.sort_custom(func(a: Enemy,b: Enemy): return origin.distance_squared_to(a.global_position)<origin.distance_squared_to(b.global_position))
  var hits:=0
  for node in targets:
   var query:=PhysicsRayQueryParameters3D.create(origin,node.global_position+Vector3.UP*0.85)
   query.exclude=[foe.get_rid(),player.get_rid()]
   var hit:=player.get_world_3d().direct_space_state.intersect_ray(query)
   if not hit.is_empty() and hit.collider==node:
    var boost:=1.0+0.25*Catalog.count(deck,"overload") if node.burn_left>0 else 1.0
    node.hurt(roundi(int(result.chain_damage)*boost),{"source":"chain","chain":source.get("chain",0)})
    hits+=1
    if hits>=2:
     break
 return true
func spread_burning_death(foe: Enemy) -> void:
 var copies:=Catalog.count(run_state.cards,"epicenter")
 if copies<=0 or not is_instance_valid(foe) or foe.burn_left<=0:
  return
 var origin:=foe.global_position+Vector3.UP*0.85
 var candidates: Array[Enemy]=[]
 for node in world.get_children():
  if node is Enemy and node!=foe and not node.dead and origin.distance_to(node.global_position+Vector3.UP*0.85)<4.0:
   candidates.append(node)
 candidates.sort_custom(func(a: Enemy,b: Enemy): return origin.distance_squared_to(a.global_position)<origin.distance_squared_to(b.global_position))
 var hits:=0
 for node in candidates:
  var query:=PhysicsRayQueryParameters3D.create(origin,node.global_position+Vector3.UP*0.85)
  query.exclude=[foe.get_rid(),player.get_rid()]
  var hit:=player.get_world_3d().direct_space_state.intersect_ray(query)
  if not hit.is_empty() and hit.collider==node:
   node.apply_status("burn",2.5*float(stats.technology),maxi(1,roundi(4*copies*float(stats.technology))))
   hits+=1
   if hits>=2:
    break
func on_kill(room_id: int,foe: Enemy) -> void:
 if ended or not room_enemies.has(room_id) or int(room_enemies[room_id])<=0:
  return
 kills += 1
 run_state.credits += Effects.kill_credits(run_state,Economy.kill_reward(not foe.elite.is_empty()))
 heal(Effects.kill_heal(run_state))
 weapon.reserve+=2*Catalog.count(run_state.cards,"scavenger")
 spread_burning_death(foe)
 ability.cooldown=maxf(0.0,ability.cooldown-Catalog.count(run_state.cards,"synchrony"))
 remaining -= 1
 room_enemies[room_id]=int(room_enemies[room_id])-1
 if room_enemies[room_id]==0:
  cleared[room_id]=true
  run_state.events.publish("room_cleared",{"room":room_id,"sector":sector})
  run_state.credits+=Economy.room_reward(room_id==3)
  status="Room cleared — reward cache available"
  if room_id!=3:
   ability.refill_grenades(Catalog.count(run_state.cards,"replenish"))
  spawn_cache.call_deferred(room_id,sector)
  if room_id!=3 and cleared.has(1) and cleared.has(2) and is_instance_valid(boss_gate):
   boss_gate.set_deferred("position",boss_gate.position+Vector3.UP*4.0)
  if room_id==3:
   if is_instance_valid(exit_gate):
    exit_gate.set_deferred("position",exit_gate.position+Vector3.UP*4.0)
   status="Guardian defeated. Find sector exit."
 if remaining==0:
  status="Sector cleared. Find exit."
func spawn_cache(room_id: int,expected_sector: int) -> void:
 if not in_run or ended or sector!=expected_sector or caches.has(room_id):
  return
 var fork:=layout.footprint_style(room_id)=="fork"
 var cache:=Cache.new()
 cache.room_id=room_id
 cache.configure(Loot.generate(run_state,layout.seed_value+room_id*9109,room_id==3),"%d:%d:main"%[sector,room_id])
 world.add_child(cache)
 cache.position=layout.center(room_id)+(Vector3(-0.62,0,0) if fork else Vector3(3,0,3))
 cache.set_meta("stage",-7)
 caches[room_id]=cache
 stations.append(cache)
 if run_state.location_level>=2 and room_id!=3:
  var bonus:=Cache.new()
  bonus.room_id=room_id
  bonus.cache_id="%d:%d:bonus"%[sector,room_id]
  bonus.reward="credits"
  world.add_child(bonus)
  bonus.position=layout.center(room_id)+(Vector3(5.15,0,5.38) if fork else Vector3(-3,0,3))
  bonus.set_meta("stage",-7)
  bonus_caches[room_id]=bonus
  stations.append(bonus)
 if rule_cache_enabled and room_id!=3:
  var bonus:=Cache.new()
  bonus.room_id=room_id
  bonus.configure(Loot.generate(run_state,layout.seed_value+room_id*9109+19937),"%d:%d:hoarder"%[sector,room_id])
  world.add_child(bonus)
  bonus.position=layout.center(room_id)+(Vector3(-5.3,0,-4.85) if fork else Vector3(3,0,-3))
  bonus.set_meta("stage",-7)
  rule_caches[room_id]=bonus
  stations.append(bonus)
func claim_cache(cache: Cache) -> bool:
 if not in_run or ended or not is_instance_valid(cache) or not cache in stations or (cache!=extra_cache and not cleared.has(cache.room_id)):
  return false
 var result:=cache.claim(run_state)
 if result.is_empty():
  return false
 if result.weapon:
  weapon.equip(run_state.weapon)
  weapon_view.equip(weapon.id)
 heal(int(result.heal))
 weapon.reserve+=int(result.ammo)
 status=str(result.text)
 run_state.events.publish("cache",{"id":cache.cache_id,"reward":cache.reward,"room":cache.room_id})
 apply_effects()
 if int(result.damage)>0:
  on_damage(int(result.damage),"cache_trap")
  ability_feedback("CACHE TRAP")
 return true
func confirm_cache(cache: Cache,stage: int) -> bool:
 if cache.claimed or cache.declined:
  return false
 if not cache.requires_confirmation():
  return claim_cache(cache)
 var terms:=cache.describe()
 if confirmation_item==cache and confirmation_left>0 and confirmation_terms==terms:
  clear_confirmation()
  return claim_cache(cache)
 confirmation_item=cache
 confirmation_stage=stage
 confirmation_terms=terms
 confirmation_left=4.0
 status="Press E again to accept cache risk"
 return false
func on_damage(amount: int,source: String="combat") -> void:
 if ended:
  return
 if amount<=0:
  return
 var old_total:=hp+armor+shield
 var result:=Stats.absorb(amount,shield,armor,float(stats.get("resistance",0.0)))
 shield=int(result.shield)
 armor=int(result.armor)
 hp=maxi(0,hp-int(result.hp_loss))
 run_state.events.publish("damage_received",{"amount":old_total-hp-armor-shield})
 regen_delay=5.0
 regen_clock=0.0
 ability.cooldown=maxf(0.0,ability.cooldown-0.1*amount*Catalog.count(run_state.cards,"absorption"))
 resolve_lethal(source)
func request_exit() -> bool:
 if not in_run or ended or remaining!=0 or not cleared.has(3):
  return false
 if wheel_pending() or has_live_grenade() or has_live_pulse():
  status="Wait for pending roulette or projectile"
  return false
 for id in world_events:
  if world_events[id].state=="active":
   apply_world_event(id,world_events[id].resolve(run_state,false))
 if completed_sectors>=sector:
  return false
 completed_sectors=sector
 ended=true
 if sector<SECTORS:
  call_deferred("build_world",true,-1,true)
 else:
  call_deferred("finish_run",true)
 return true
func finish_run(won: bool,reason: String="failed") -> void:
 if results_shown or not in_run:
  return
 results_shown=true
 won=won and completed_sectors==SECTORS
 reason="evacuated" if won else (reason if reason!="evacuated" else "failed")
 ended = true
 player.active = false
 world.process_mode = Node.PROCESS_MODE_DISABLED
 Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
 remove_child(ui)
 ui.queue_free()
 ui=CanvasLayer.new()
 add_child(ui)
 var backdrop:=ColorRect.new()
 ui.add_child(backdrop)
 var panel:=BunkerStyle.modal(backdrop,get_viewport().get_visible_rect().size)
 var reward := 0
 var earned := RunConfig.xp(completed_sectors,won,difficulty)
 run_state.events.publish("run_finished",{"won":won,"class":ability.class_id,"sectors":completed_sectors})
 var record:=History.capture(self,won,reason,earned)
 var saved_progress:=false
 if can_save:
  var old_counts:=profile.challenge_progress.duplicate(true)
  var old_checkpoint:=profile.checkpoint
  var old_history: Array[Dictionary]=profile.history.duplicate(true)
  var old_discoveries:=profile.discoveries.duplicate(true)
  record["discoveries"]=Discoveries.difference(old_discoveries,run_state.discoveries.seen)
  Discoveries.merge(profile.discoveries,run_state.discoveries.seen)
  profile.checkpoint={}
  History.append(profile.history,record)
  profile.merge_challenges(run_state.challenges.progress)
  profile.xp+=earned
  if store.save_profile(profile):
   reward=earned
   saved_progress=true
  else:
   profile.xp-=earned
   profile.challenge_progress=old_counts
   profile.checkpoint=old_checkpoint
   profile.history.assign(old_history)
   profile.discoveries=old_discoveries
 BunkerStyle.frame(panel,loc("EXPEDITION"))
 var outcome: String=loc("EXPEDITION COMPLETE") if won else (loc("RUN ABORTED") if reason=="abandoned" else loc(History.reason_name(reason)).to_upper())
 dossier_line(panel,outcome,27,BunkerStyle.PAPER)
 dossier_line(panel,loc("Sectors: %d/%d   /   XP: +%d")%[completed_sectors,SECTORS,reward],18)
 if not saved_progress:
  dossier_line(panel,"Profile write failed or disabled; XP/challenges not saved.",15,BunkerStyle.AMBER)
 if saved_progress or profile.checkpoint.is_empty():
  button(panel,"Return to hub",func(): build_world(false)).theme_type_variation="BunkerVictory" if won else "BunkerPrimary"
 if saved_progress:
  button(panel,"View full expedition record",func(): show_record(0))
 button(panel,"Main menu",show_menu)

func research(stage: int) -> void:
 if not can_save:
  status = store.error
  return
 var before: int = profile.xp
 var ids: Array[String] = profile.unlocked.duplicate()
 if not profile.purchase(stage):
  status = "Completed or insufficient XP"
  return
 if not store.save_profile(profile):
  profile.xp = before
  profile.unlocked.assign(ids)
  status = "Save failed; purchase rolled back"
  return
 status = "Blueprint unlocked: "+profile.unlocked.back()
 for i in gates:
  update_gate(i)
 refresh_workshop_cabinets()
func clear_confirmation() -> void:
 confirmation_stage=0
 confirmation_item=null
 confirmation_terms=""
 confirmation_left=0
func needs_service_confirmation(id: String) -> bool:
 return id in ["recycle","transform","armory","altar"]
func service_terms(id: String) -> String:
 return services.describe(id,hp,max_hp,armor,max_armor,ability.grenades,ability.grenade_capacity)
func confirm_service(stage: int,id: String) -> bool:
 if not needs_service_confirmation(id):
  return use_service(id)
 var terms:=service_terms(id)
 if not terms.contains("E:"):
  clear_confirmation()
  status="Service unavailable"
  return false
 if confirmation_left>0 and confirmation_stage==stage and confirmation_terms==terms:
  clear_confirmation()
  return use_service(id)
 confirmation_stage=stage
 confirmation_terms=terms
 confirmation_left=4.0
 status="Press E again to confirm"
 return false
func add_service(id: String,pos: Vector3) -> void:
 var index:=Services.IDS.find(id)
 station(pos,Services.NAMES[index],-30-index)
 var body: Node3D=stations.back()
 service_bodies[id]=body
 var mesh: MeshInstance3D=body.get_child(0)
 var mat: StandardMaterial3D=mesh.material_override
 var colors={"analyze":Color(0.31,0.44,0.63),"recycle":Color(0.54,0.43,0.23),"duplicate":Color(0.43,0.34,0.56),"transform":Color(0.54,0.32,0.46),"medical":Color(0.25,0.54,0.44),"armory":Color(0.32,0.49,0.60),"altar":Color(0.57,0.29,0.27),"ammo":Color(0.54,0.48,0.30),"armor":Color(0.38,0.46,0.53),"grenades":Color(0.48,0.43,0.32)}
 mat.albedo_color=colors[id]
 var sign: Label3D=body.get_child(body.get_child_count()-1)
 sign.font_size=28
 sign.pixel_size=0.0028
 sign.outline_size=4
func skin_research_stations() -> void:
 var service_tags: Dictionary={}
 var codes={"analyze":"ANL","recycle":"RCY","duplicate":"DUP","transform":"TRF","medical":"MED","armory":"ARM","altar":"ALT","ammo":"SUP","armor":"PRT","grenades":"AUX"}
 for service in service_bodies:
  service_tags[service_bodies[service]]=codes[service]
 for item: Node3D in stations:
  var id: int=layout.room_at(item.position)
  if id<0: continue
  var slot:=ResearchServices.code(layout.rooms[id].kind)
  if slot<0: continue
  var accent: Color=ResearchServices.FRAMES[slot]
  if item is Pedestal:
   ResearchServices.display(item,accent)
  elif item is Wheel:
   ResearchServices.wheel_shell(item)
  elif item is StaticBody3D and item.get_child_count()==3 and item.get_child(2) is Label3D:
   var mesh:=item.get_child(0) as MeshInstance3D
   ResearchServices.counter(item,accent.lerp(mesh.material_override.albedo_color,0.72),service_tags.get(item,["EXC","SIG","DEC","LOG"][slot]))
   var billboard:=item.get_child(item.get_child_count()-1) as Label3D
   billboard.text=loc(billboard.text)

func update_service_labels() -> void:
 for body in service_bodies.values():
  var sign: Label3D=body.get_child(body.get_child_count()-1)
  var distance: float=player.camera.global_position.distance_to(sign.global_position)
  sign.pixel_size=clampf(distance*0.0012,0.0011,0.0038)
  sign.visible=distance<9.5
func use_service(id: String) -> bool:
 if not in_run or ended or services==null:
  return false
 var result:=services.transact(id,hp,max_hp,armor,max_armor,ability.grenades,ability.grenade_capacity)
 if result.is_empty():
  status="Service unavailable or insufficient credits"
  return false
 if result.has("weapon"):
  weapon.equip(run_state.weapon)
  if is_instance_valid(weapon_view):
   weapon_view.equip(weapon.id)
 if result.has("heal"):
  heal(int(result.heal))
 if result.has("ammo"):
  weapon.reserve+=int(result.ammo)
 if result.has("armor"):
  armor=mini(max_armor,armor+int(result.armor))
 if result.has("grenades"):
  ability.refill_grenades(int(result.grenades))
 apply_effects()
 mark_service_used(id)
 status=str(result.text)
 return true
func mark_service_used(id: String) -> void:
 var body: Node3D=service_bodies.get(id)
 if is_instance_valid(body):
  var sign: Label3D=body.get_child(body.get_child_count()-1)
  sign.text=Services.NAMES[Services.IDS.find(id)]+" / USED"
  var mesh: MeshInstance3D=body.get_child(0)
  var mat: StandardMaterial3D=mesh.material_override
  mat.albedo_color=Color(0.24,0.28,0.29)
  sign.modulate=Color(0.70,0.75,0.76)
func refresh_shop() -> void:
 refresh_stock(shop,pedestals)
 for id in bonus_shops:
  refresh_stock(bonus_shops[id],bonus_pedestals[id])
 refresh_choice()
 for group in [caches,bonus_caches,rule_caches]:
  for cache in group.values():
   cache.reveal_information(run_state)
 if is_instance_valid(extra_cache):
  extra_cache.reveal_information(run_state)
 for event in world_events.values():
  event.reveal_information(run_state)
func refresh_stock(model: Shop,stands: Array) -> void:
 model.reveal_information()
 for i in range(stands.size()):
  var offer: Dictionary = model.offers[i]
  var tier:=int(Catalog.DATA[offer.id][3]) if offer.kind=="card" else -1
  var title:=model.describe(i)
  if offer.kind=="empty" or offer.sold:
   title=shop_unavailable_text(model,i)
  if offer.kind=="card" and not offer.sold:
   title="%s\n%s / %d CR"%[Catalog.DATA[offer.id][0],Catalog.RARITIES[tier],Effects.price(run_state,int(offer.price))]
  if not offer.sold and offer.kind=="weapon":
   title="%s\n%d CR"%[Weapon.DATA[offer.id][0],Effects.price(run_state,int(offer.price))]
  var revealed: bool=offer.kind=="mystery" and offer.get("revealed",false)
  if not offer.sold and offer.kind in ["mystery","device","medical"]:
   title={"mystery":"UNKNOWN CARD","device":str(Devices.spec(offer.id)[0]).to_upper(),"medical":"MEDICAL KIT"}[offer.kind]+"\n%d CR"%Effects.price(run_state,int(offer.price))
   if revealed:
    tier=int(Catalog.DATA[offer.id][3])
    title="%s / REVEALED\n%d CR"%[Catalog.DATA[offer.id][0],Effects.price(run_state,int(offer.price))]
  var kind: String="empty" if offer.sold else (("card" if revealed else "unknown") if offer.kind=="mystery" else (str(offer.id) if offer.kind=="device" else offer.kind))
  stands[i].present(title,kind,tier)
  stands[i].label.modulate=Color(0.68,0.73,0.71) if kind=="empty" else Color.WHITE
func build_exploration(id: int) -> void:
 exploration=Exploration.new(id,geometry_version>=5)
 var c:=layout.center(id)
 var steel: Color=Modules.WALLS[sector-1]
 # Geometry v4 adds a maintenance ladder; all prior save versions keep their ramp.
 if geometry_version>=4 and sector==2:
  box_at(c+Vector3(-4.5,0.9,-5.65),Vector3(2.8,1.8,3.1),steel)
  exploration_ladder=Ladder.new()
  exploration_ladder.height=1.8
  exploration_ladder.position=c+Vector3(-4.5,0,-4.1)
  world.add_child(exploration_ladder)
  course_sign(c+Vector3(-4.5,3.4,-4.1),"E: MOUNT / W S: CLIMB")
  station(c+Vector3(-4.5,2.5,-6.65),"Access key / maintenance deck",-900)
 elif geometry_version>=7 and sector==1:
  box_at(c+Vector3(-4.5,0.7,-6.1),Vector3(2.8,1.4,2),steel)
  exploration_steps=stair_flight(c+Vector3(-4.5,0,-1.6),7,0.2,0.5,2.8,steel)
  course_sign(c+Vector3(-4.5,3.0,-2.0),"STAIR ACCESS")
  station(c+Vector3(-4.5,2.1,-6.5),"Access key / stair landing",-900)
 elif geometry_version>=3:
  box_at(c+Vector3(-4.5,0.7,-6.1),Vector3(2.8,1.4,2),steel)
  var ramp:=box_at(c+Vector3(-4.5,0.57,-3.45),Vector3(2.8,0.28,sqrt(12.85)),steel.lightened(0.12))
  ramp.rotation.x=atan2(1.4,3.3)
  station(c+Vector3(-4.5,2.1,-6.5),"Access key / upper platform",-900)
 else:
  box_at(c+Vector3(-4.5,0.7,-4),Vector3(2.8,1.4,3),steel)
  var ramp:=box_at(c+Vector3(-4.5,0.55,-0.5),Vector3(2.8,0.28,sqrt(17.96)),steel.lightened(0.12))
  ramp.rotation.x=atan2(1.4,4.0)
  station(c+Vector3(-4.5,2.1,-4.8),"Access key / upper platform",-900)
 key_terminal=stations.back()
 key_terminal.set_meta("exploration","key")
 # Enclosed optional vault. Its only entry is the controlled door.
 box_at(c+Vector3(3,1.45,-4.65),Vector3(0.3,2.9,3.7),steel)
 box_at(c+Vector3(6,1.45,-4.65),Vector3(0.3,2.9,3.7),steel)
 box_at(c+Vector3(4.5,1.45,-6.5),Vector3(3.3,2.9,0.3),steel)
 box_at(c+Vector3(4.5,3.0,-4.65),Vector3(3.3,0.2,3.7),steel)
 vault_gate=box_at(c+Vector3(4.5,1.45,-2.8),Vector3(3.0,2.9,0.25),Color(0.57,0.34,0.22))
 station(c+Vector3(4.5,0.7,-5.7),"Sealed reserve / 70 CR + 24 ammo",-901)
 vault_terminal=stations.back()
 vault_terminal.set_meta("exploration","vault")
 if exploration.has_secret:
  build_secret_alcove(c,steel)
 if geometry_version>=8:
  build_exploration_vent(c,steel)
 refresh_exploration()

func build_exploration_vent(c: Vector3,steel: Color) -> void:
 var d:=Modules.vent(geometry_version)
 var x: float=d.x
 var z: float=d.z
 var width: float=d.width
 var h: float=d.height
 var length: float=d.length
 exploration_vent.append(box_at(c+Vector3(x,h+0.12,z),Vector3(width+0.3,0.24,length),steel.darkened(0.18)))
 for side in [-1,1]:
  exploration_vent.append(box_at(c+Vector3(x+float(side)*(width*0.5+0.075),h*0.5,z),Vector3(0.15,h,length),steel))
 var left: float=x-width*0.5-0.15
 var right: float=x+width*0.5+0.15
 exploration_vent.append(box_at(c+Vector3((d.start_x+left)*0.5,d.partition_height*0.5,z),Vector3(left-d.start_x,d.partition_height,0.30),steel))
 exploration_vent.append(box_at(c+Vector3((d.end_x+right)*0.5,d.partition_height*0.5,z),Vector3(d.end_x-right,d.partition_height,0.30),steel))
 exploration_vent.append(box_at(c+Vector3(x,(h+d.partition_height)*0.5,z),Vector3(width+0.3,d.partition_height-h,0.30),steel))
 for body in exploration_vent: body.set_meta("exploration_vent",true)
 course_sign(c+Vector3(x,1.8,z+length*0.6),"CTRL / SERVICE DUCT")

func build_secret_alcove(c: Vector3,steel: Color) -> void:
 # A concealed side alcove, away from central corridor axes and the key deck.
 box_at(c+Vector3(-6,1.4,4.65),Vector3(0.3,2.8,3.7),steel)
 box_at(c+Vector3(-3,1.4,4.65),Vector3(0.3,2.8,3.7),steel)
 box_at(c+Vector3(-4.5,1.4,6.5),Vector3(3.3,2.8,0.3),steel)
 box_at(c+Vector3(-4.5,2.9,4.65),Vector3(3.3,0.2,3.7),steel)
 secret_panel=box_at(c+Vector3(-4.5,1.4,2.8),Vector3(3.0,2.8,0.25),steel.lightened(0.035))
 secret_panel.set_meta("stage",-902)
 secret_panel.set_meta("exploration","secret_panel")
 stations.append(secret_panel)
 # A subtle unlit seam rather than a marker on the minimap.
 var seam:=MeshInstance3D.new()
 var strip:=BoxMesh.new()
 strip.size=Vector3(0.035,2.6,0.018)
 seam.mesh=strip
 var mat:=StandardMaterial3D.new()
 mat.albedo_color=steel.darkened(0.28)
 seam.material_override=mat
 secret_panel.add_child(seam)
 seam.position=Vector3(0.9,0,-0.135)
 station(c+Vector3(-4.5,0.7,5.75),"Maintenance reserve / 45 CR + 18 ammo",-903)
 secret_terminal=stations.back()
 secret_terminal.set_meta("exploration","secret_reward")
func refresh_exploration() -> void:
 if exploration==null: return
 key_terminal.get_child(key_terminal.get_child_count()-1).text="Key collected" if exploration.key_taken else "Access key / upper platform"
 vault_terminal.get_child(vault_terminal.get_child_count()-1).text="Reserve collected" if exploration.claimed else ("Reserve / 70 CR + 24 ammo" if exploration.key_taken else "Reserve locked")
 vault_gate.position.y=4.65 if exploration.key_taken else 1.45
 if exploration.has_secret:
  secret_panel.position.y=4.45 if exploration.secret_open else 1.4
  secret_terminal.get_child(secret_terminal.get_child_count()-1).text="Reserve recovered" if exploration.secret_claimed else "Maintenance reserve / 45 CR + 18 ammo"
func exploration_interaction(item: Node3D) -> bool:
 if not item.has_meta("exploration"): return false
 if exploration==null or not in_run or ended: return true
 if item==secret_panel:
  prompt.text+="\nE: Inspect loose wall panel" if not exploration.secret_open else "\nPanel opened"
  if Input.is_action_just_pressed("interact") and exploration.reveal_secret():
   refresh_exploration()
   status="Concealed maintenance alcove discovered"
 elif item==secret_terminal:
  prompt.text+="\nReserve recovered" if exploration.secret_claimed else ("\nE: Collect 45 CR + 18 ammo" if exploration.secret_open else "\nPanel locked")
  if Input.is_action_just_pressed("interact") and exploration.claim_secret():
   run_state.credits+=45
   weapon.reserve+=18
   refresh_exploration()
   status="Secret reserve recovered"
   run_state.events.publish("world_event",{"room":exploration.room,"kind":"secret","state":"success"})
 elif item==key_terminal:
  prompt.text+="\nKey collected" if exploration.key_taken else "\nE: Collect access key"
  if Input.is_action_just_pressed("interact") and exploration.take_key():
   refresh_exploration()
   status="Access key acquired — reserve door unlocked"
 elif item==vault_terminal:
  prompt.text+="\nReserve collected" if exploration.claimed else ("\nE: Collect 70 CR + 24 ammo" if exploration.key_taken else "\nRequires access key")
  if Input.is_action_just_pressed("interact") and exploration.claim():
   run_state.credits+=70
   weapon.reserve+=24
   refresh_exploration()
   status="Hidden reserve collected"
   run_state.events.publish("world_event",{"room":exploration.room,"kind":"vault","state":"success"})
 return true
func build_event_room(id: int,seed_value: int,index: int) -> void:
 var event:=WorldEvent.new(WorldEvent.kind_for(run_seed,sector,index,event_catalog),run_state,seed_value+id*233)
 world_events[id]=event
 station(layout.center(id)+Vector3(3,0.7,-3),WorldEvent.NAMES[WorldEvent.IDS.find(event.kind)],-800-id)
 var body: Node3D=stations.back()
 body.set_meta("event_room",id)
 event_bodies[id]=body
 # Keep all doorway axes free; different terminal-side equipment per event.
 var colors=[Color(0.55,0.35,0.2),Color(0.35,0.55,0.65),Color(0.6,0.55,0.3),Color(0.5,0.35,0.65),Color(0.36,0.48,0.4),Color(0.7,0.28,0.23),Color(0.35,0.52,0.52),Color(0.62,0.35,0.23),Color(0.42,0.28,0.65),Color(0.54,0.49,0.28),Color(0.34,0.4,0.4)]
 var mesh: MeshInstance3D=body.get_child(0)
 var mat: StandardMaterial3D=mesh.material_override
 mat.albedo_color=colors[WorldEvent.IDS.find(event.kind)]
 for i in range(2 if event.kind in ["reactor","power"] else 1):
  box_at(layout.center(id)+Vector3(-4.8,0.75+i*0.9,-4.8),Vector3(1.3,1.3,1.3),mat.albedo_color.darkened(0.3))
 if event.kind in ["anomaly_path","time_trial"]:
  var positions: Array[Vector3]=[]
  if event.kind=="anomaly_path":
   positions.assign([Vector3(-3,0,-3),Vector3(-3,0,3),Vector3(3,0,3)])
  else:
   positions.append(Vector3(-3,0,3))
  event_markers[id]=[]
  for i in range(positions.size()):
   var marker:=MeshInstance3D.new()
   var shape:=BoxMesh.new()
   shape.size=Vector3(1.3,0.025,1.3)
   marker.mesh=shape
   var marker_mat:=StandardMaterial3D.new()
   marker_mat.albedo_color=Color(0.46,0.66,0.72)
   marker.material_override=marker_mat
   world.add_child(marker)
   marker.position=layout.center(id)+positions[i]+Vector3.UP*0.02
   event_markers[id].append(marker)
   var sign:=Label3D.new()
   sign.text=WorldEvent.CHANNELS[i] if event.kind=="anomaly_path" else "TURN"
   sign.billboard=BaseMaterial3D.BILLBOARD_ENABLED
   sign.font_size=28
   sign.pixel_size=0.004
   marker.add_child(sign)
   sign.position.y=0.4
 refresh_event(id)
func spawn_event_enemies(id: int) -> void:
 var event: WorldEvent=world_events[id]
 var foes: Array[Enemy]=[]
 var center:=layout.center(id)
 for i in range(2 if event.kind=="defense" else 1):
  var foe:=Enemy.new()
  foe.target=player
  foe.confined=true
  foe.room_center=center
  foe.navigation=navigation_rooms.get(id)
  foe.configure(("runner" if i==0 else "guard") if event.kind=="defense" else "brute",sector)
  if event.kind=="hunt":
   foe.set_elite(["armored","shielded","frenzied"][event.target])
  world.add_child(foe)
  foe.position=center+(Vector3(-3,0.1,3) if i==0 else Vector3(3,0.1,3))
  foe.damaged.connect(on_enemy_damage)
  foe.strike.connect(on_damage)
  foe.defeated.connect(event_enemy_killed.bind(id,foe))
  foes.append(foe)
  run_state.events.publish("enemy_seen",{"enemy":foe.archetype,"boss":false})
 event_enemies[id]=foes
func event_enemy_killed(id: int,foe: Enemy) -> void:
 if ended or not world_events.has(id) or world_events[id].state!="active": return
 kills+=1
 heal(Effects.kill_heal(run_state))
 weapon.reserve+=2*Catalog.count(run_state.cards,"scavenger")
 spread_burning_death(foe)
 ability.cooldown=maxf(0.0,ability.cooldown-Catalog.count(run_state.cards,"synchrony"))
func clean_event_enemies(id: int) -> void:
 for foe in event_enemies.get(id,[]):
  if is_instance_valid(foe) and not foe.is_queued_for_deletion():
   foe.dead=true
   foe.queue_free()
 event_enemies.erase(id)
func refresh_event(id: int) -> void:
 var event: WorldEvent=world_events[id]
 var body: Node3D=event_bodies[id]
 var label: Label3D=body.get_child(body.get_child_count()-1)
 label.text=WorldEvent.NAMES[WorldEvent.IDS.find(event.kind)]+" / "+event.state.to_upper()
 label.font_size=28
 label.pixel_size=0.003
func apply_world_event(id: int,result: Dictionary) -> void:
 if result.is_empty(): return
 refresh_event(id)
 status=WorldEvent.NAMES[WorldEvent.IDS.find(world_events[id].kind)]+": "+str(result.state)
 if result.state=="active":
  if world_events[id].kind in ["defense","hunt"]:
   spawn_event_enemies(id)
  return
 clean_event_enemies(id)
 weapon.reserve+=int(result.ammo)
 heal(int(result.heal))
 apply_effects()
 run_state.events.publish("world_event",{"room":id,"kind":world_events[id].kind,"state":result.state})
 if int(result.damage)>0:
  on_damage(int(result.damage),"anomaly")
func update_world_events(delta: float) -> void:
 for id in world_events:
  var event: WorldEvent=world_events[id]
  if event.state=="active":
   var inside: bool=layout.room_at(player.global_position)==id
   var near: bool=inside and player.global_position.distance_to(event_bodies[id].global_position)<=2.5
   var marker: int=-1
   var markers: Array=event_markers.get(id,[])
   for i in range(markers.size()):
    var pad: Vector3=markers[i].global_position
    if Vector2(pad.x-player.global_position.x,pad.z-player.global_position.z).length()<=0.7 and player.is_on_floor():
     marker=i
   var alive:=0
   var pressure:=0
   for foe in event_enemies.get(id,[]):
    if is_instance_valid(foe) and not foe.dead:
     alive+=1
     if foe.global_position.distance_to(event_bodies[id].global_position)<3.0:
      pressure+=1
   apply_world_event(id,event.tick(run_state,delta,near,inside,marker,alive,pressure))
   if event.state=="active":
    status=event.describe(run_state)
func event_interaction(item: Node3D,stage: int) -> bool:
 if not item.has_meta("event_room"): return false
 var id: int=item.get_meta("event_room")
 var event: WorldEvent=world_events[id]
 if Input.is_action_just_pressed("cycle"):
  event.cycle(run_state)
  clear_confirmation()
 var terms:=event.describe(run_state)
 prompt.text+="\n"+terms
 if event.risky():
  prompt.text+="\n"+confirmation_hint(confirmation_item==item and confirmation_left>0)
 if Input.is_action_just_pressed("interact"):
  if event.risky() and not (confirmation_item==item and confirmation_left>0 and confirmation_terms==terms):
   confirmation_item=item
   confirmation_stage=stage
   confirmation_terms=terms
   confirmation_left=4.0
  else:
   clear_confirmation()
   var result:=event.interact(run_state)
   if result.is_empty():
    status="Event unavailable"
   else:
    apply_world_event(id,result)
 return true
func build_bonus_room(id: int,seed_value: int) -> void:
 var center:=layout.center(id)
 if layout.rooms[id].kind=="shop":
  var model:=Shop.new(run_state,seed_value+id*17011,sector*100+id)
  bonus_shops[id]=model
  var stands: Array[Pedestal]=[]
  for i in range(model.offers.size()):
   var stand:=Pedestal.new()
   world.add_child(stand)
   var positions: Array[Vector3]=[Vector3(-4.5,0,-4),Vector3(-1.5,0,-4),Vector3(1.5,0,-4),Vector3(4.5,0,-4)]
   if run_state.location_level>=1:
    positions.append(Vector3(0,0,4))
   positions.append_array([Vector3(-2.2,0,2.1),Vector3(2.2,0,2.1),Vector3(2.2,0,-2.1)])
   stand.position=center+positions[i]
   stand.set_meta("stage",-100-id*10-i)
   stand.set_meta("shop_room",id)
   stand.set_meta("offer_index",i)
   stands.append(stand)
   stations.append(stand)
  bonus_pedestals[id]=stands
  station(center+Vector3(4,0.7,4),"Bonus shop / Reroll",-500-id)
  stations.back().set_meta("shop_room",id)
  refresh_stock(model,stands)
 else:
  var model:=Fortune.new(run_state,seed_value+id*17011)
  var visual:=Wheel.new()
  world.add_child(visual)
  visual.position=center+Vector3(3,0,-3)
  visual.set_meta("stage",-600-id)
  visual.set_meta("wheel_room",id)
  stations.append(visual)
  bonus_fortunes[id]=model
  bonus_wheels[id]=visual
  visual.rebuild(model)
  visual.update(model)
func refresh_choice() -> void:
 if card_choice==null:
  return
 card_choice.reveal_information()
 for i in range(choice_pedestals.size()):
  var kind: String="empty" if card_choice.resolved else ("unknown" if card_choice.offers[i].hidden else "card")
  choice_pedestals[i].present(card_choice.describe(i,true),kind,card_choice.tier(i))
func claim_choice(index: int) -> bool:
 if not in_run or ended or card_choice==null:
  return false
 var result:=card_choice.decline() if index==-1 else card_choice.claim(index)
 if result.is_empty():
  return false
 status=str(result.text)
 apply_effects()
 return true
func claim_starter_blueprint() -> bool:
 if not in_run or ended or sector!=1 or not is_instance_valid(starter_pedestal) or not Weapon.DATA.has(starter_offer) or not run_state.claim_starter(starter_offer):
  return false
 weapon.equip(run_state.weapon)
 weapon_view.equip(weapon.id)
 starter_pedestal.present("CLAIMED","empty")
 apply_effects()
 status="Starter blueprint acquired"
 return true
func shop_terms(index: int,model: Shop=null) -> String:
 if model==null:
  model=shop
 if index<0 or index>=model.offers.size():
  return "Unavailable"
 var text:=model.describe(index)
 if model.offers[index].kind=="medical" and hp>=max_hp and not model.offers[index].sold:
  text+="\nFULL HP — no purchase"
 return text
func shop_unavailable_text(model: Shop,index: int) -> String:
 if index<0 or index>=model.offers.size(): return loc("Unavailable")
 var offer: Dictionary=model.offers[index]
 if offer.sold: return loc("SOLD")
 if offer.kind=="empty":
  if offer.id=="portable_turret":
   return loc("Devices locked")+"\n"+loc("Research grenades in the hub")
  if model.run.allowed.size()==1 and index<2 and model.category!=2:
   return loc("Blueprints locked")+"\n"+loc("Research a weapon blueprint in the hub")
  return loc("Unavailable")
 return ""

func shop_interaction_hint(model: Shop,index: int) -> String:
 var unavailable:=shop_unavailable_text(model,index)
 if not unavailable.is_empty(): return unavailable
 var terms:=shop_terms(index,model)
 return tutorial_key("interact")+": "+terms

func confirm_shop(stage: int,index: int,model: Shop=null) -> bool:
 if model==null:
  model=shop
 if index<0 or index>=model.offers.size():
  return false
 var offer: Dictionary=model.offers[index]
 if offer.sold or offer.kind=="empty":
  clear_confirmation()
  return false
 if offer.kind not in ["weapon","mystery"]:
  return buy_offer(index,model)
 var terms:=str(model.revision)+":"+shop_terms(index,model)
 if confirmation_stage==stage and confirmation_terms==terms and confirmation_left>0:
  clear_confirmation()
  return buy_offer(index,model)
 confirmation_stage=stage
 confirmation_terms=terms
 confirmation_left=4.0
 status="Press E again to confirm purchase"
 return false
func buy_offer(index: int,model: Shop=null) -> bool:
 if model==null:
  model=shop
 if not in_run or ended or model==null:
  return false
 if index<0 or index>=model.offers.size():
  return false
 var kind: String=model.offers[index].kind
 var acquired: String=model.offers[index].id
 if not model.buy(index,model.revision,{"hp":hp,"max_hp":max_hp}):
  status = "Unavailable or insufficient credits"
  return false
 if weapon.id != run_state.weapon:
  weapon.equip(run_state.weapon)
  if is_instance_valid(weapon_view):
   weapon_view.equip(weapon.id)
 if kind=="bundle":
  heal(20)
  weapon.reserve+=24
 elif kind=="medical":
  heal(25)
 apply_effects()
 status = "Purchased supplies" if kind=="bundle" else ("Discovered: "+str(Catalog.DATA[acquired][0]) if kind=="mystery" else "Purchased")
 return true
func wheel_pending() -> bool:
 if fortune!=null and fortune.pending>=0:
  return true
 for model in bonus_fortunes.values():
  if model.pending>=0:
   return true
 return false
func start_spin(model: Fortune=null,visual: Wheel=null) -> bool:
 if model==null:
  model=fortune
  visual=wheel
 if ended or model==null or not is_instance_valid(visual) or wheel_pending() or not model.start():
  return false
 visual.start_animation(model)
 visual.update(model)
 status="Wheel spinning..."
 return true
func apply_effects() -> void:
 var previous_hp:=max_hp
 var previous_armor:=max_armor
 stats=Stats.snapshot(ability.class_id,run_state,ability.active_left>0)
 max_hp=int(stats.max_hp)
 max_armor=int(stats.max_armor)
 hp=clampi(hp+maxi(0,max_hp-previous_hp),0,max_hp)
 armor=clampi(armor+maxi(0,max_armor-previous_armor),0,max_armor)
 player.walk_speed=float(stats.walk)
 player.sprint_multiplier=float(stats.sprint)
 player.speed_multiplier=float(stats.move)
 player.jump_multiplier=float(stats.jump)
 weapon.cadence_multiplier=float(stats.cadence)
 weapon.reload_multiplier=float(stats.reload)
 weapon.set_capacity_multiplier(float(stats.magazine))
 ability.set_grenade_capacity(2+Catalog.count(run_state.cards,"reserve"))
 refresh_shop()
func update_regeneration(delta: float) -> void:
 regen_delay=maxf(0.0,regen_delay-delta)
 var copies:=Catalog.count(run_state.cards,"regeneration")
 var room:=layout.room_at(player.global_position)
 if copies<=0 or regen_delay>0 or hp>=max_hp or room<0 or (room_enemies.has(room) and not cleared.has(room)) or (world_events.has(room) and world_events[room].state=="active" and world_events[room].kind in ["defense","hunt"]):
  regen_clock=0.0
  return
 regen_clock+=delta
 if regen_clock>=1.0:
  regen_clock-=1.0
  heal(copies)
func heal(amount: int) -> void:
 if amount>0:
  hp=mini(max_hp,hp+roundi(amount*float(stats.get("healing",1.0))))
func select_class(id: String) -> bool:
 if in_run or not can_save or not profile.class_available(id):
  return false
 var old:=profile.selected_class
 profile.selected_class=id
 if not store.save_profile(profile):
  profile.selected_class=old
  return false
 status="Selected "+str(Classes.spec(id)[0])
 return true
func unlock_class(id: String) -> bool:
 if in_run or not can_save:
  return false
 var old_xp:=profile.xp
 var old_classes: Array[String]=profile.class_unlocks.duplicate()
 if not profile.unlock_class(id):
  status="Research requirements not met"
  return false
 if not store.save_profile(profile):
  profile.xp=old_xp
  profile.class_unlocks.assign(old_classes)
  status="Class research save failed"
  return false
 status="Class unlocked: "+str(Classes.spec(id)[0])
 return true
func dash_vector() -> Vector3:
 var direction: Vector3=-player.global_transform.basis.z
 direction.y=0
 direction=direction.normalized()
 for i in range(10,0,-1):
  var displacement:=direction*float(i)*0.5
  if player.test_move(player.global_transform,displacement,null,0.001):
   continue
  var dest:=player.global_position+displacement
  var query:=PhysicsRayQueryParameters3D.create(dest+Vector3.UP*0.4,dest-Vector3.UP*1.1)
  query.exclude=[player.get_rid()]
  var hit:=player.get_world_3d().direct_space_state.intersect_ray(query)
  if not hit.is_empty() and hit.collider is StaticBody3D and hit.normal.y>0.8:
   return displacement
 return Vector3.ZERO
func discharge_targets() -> Array[Enemy]:
 var targets: Array[Enemy]=[]
 var origin:=player.global_position+Vector3.UP*0.85
 for node in world.get_children():
  if not node is Enemy or node.dead:
   continue
  var point: Vector3=node.global_position+Vector3.UP*0.85
  if origin.distance_to(point)>7.0:
   continue
  var query:=PhysicsRayQueryParameters3D.create(origin,point)
  query.exclude=[player.get_rid()]
  var hit:=player.get_world_3d().direct_space_state.intersect_ray(query)
  if not hit.is_empty() and hit.collider==node:
   targets.append(node)
 targets.sort_custom(func(a: Enemy,b: Enemy): return origin.distance_squared_to(a.global_position)<origin.distance_squared_to(b.global_position))
 if targets.size()>3:
  targets.resize(3)
 return targets
func ability_feedback(message: String) -> void:
 feedback_left=1.6
 if is_instance_valid(feedback_label):
  feedback_label.text=message
func activate_ability() -> bool:
 if not in_run or ended or not ability.can_activate():
  return false
 if Effects.count(run_state,"faceless")>0:
  status="Faceless curse: ability disabled"
  return false
 if ability.class_id=="medic" and hp>=max_hp:
  status="Already at full HP"
  return false
 var dash:=Vector3.ZERO
 var targets: Array[Enemy]=[]
 if ability.class_id=="phantom":
  dash=dash_vector()
  if dash.length()<0.5:
   status="Dash blocked"
   return false
 if ability.class_id=="conductor":
  targets=discharge_targets()
  if targets.is_empty():
   status="No visible discharge target"
   return false
 if ability.class_id=="engineer":
  var pos:=player.global_position-player.global_transform.basis.z*1.2
  var check:=PhysicsRayQueryParameters3D.create(player.global_position+Vector3.UP*0.5,pos+Vector3.UP*0.5)
  check.exclude=[player.get_rid()]
  if not player.get_world_3d().direct_space_state.intersect_ray(check).is_empty() or layout.room_at(pos)<0:
   status="No valid turret placement"
   return false
  var device:=Device.new()
  device.owner_body=player
  device.technology=float(stats.technology)
  device.life=15.0*float(stats.duration)
  world.add_child(device)
  device.global_position=pos
 if not ability.activate(float(stats.cooldown),float(stats.duration)):
  return false
 match ability.class_id:
  "medic": heal(35)
  "phantom":
   player.move_and_collide(dash)
  "conductor":
   for foe in targets:
    foe.hurt(roundi(50.0*float(stats.technology)+0.0000001),{"source":"conductor"})
  "bastion":
   shield=roundi(60.0*float(stats.technology))
 run_state.events.publish("ability",{"class":ability.class_id})
 apply_effects()
 ability_feedback(str(Classes.spec(ability.class_id)[0]).to_upper()+" / ACTIVE")
 status="Ability: "+str(Classes.spec(ability.class_id)[0])
 return true
func deploy_portable() -> bool:
 if not in_run or ended or run_state.portable_charges<=0 or not run_state.portable_unlocked or not Devices.allowed(run_state.portable_id,run_state.portable_tier):
  return false
 var device_id: String=run_state.portable_id
 var barrier:=device_id=="portable_barrier"
 var forward: Vector3=-player.global_transform.basis.z
 var yaw:=roundf(player.rotation.y/(PI*0.5))*(PI*0.5)
 if barrier:
  forward=-Basis(Vector3.UP,yaw).z
 var pos:=player.global_position+forward*(Devices.BARRIER_DISTANCE if barrier else 1.2)
 var room:=layout.room_at(pos)
 var active_combat: bool=(room in [1,2,3] and visited.has(room) and not cleared.has(room)) or (world_events.has(room) and world_events[room].state=="active" and world_events[room].kind in ["defense","hunt"])
 if not active_combat or layout.room_at(player.global_position)!=room:
  status="Deploy inside an active combat room"
  return false
 var query:=PhysicsRayQueryParameters3D.create(player.global_position+Vector3.UP*0.5,pos+Vector3.UP*0.5)
 query.exclude=[player.get_rid()]
 if not player.get_world_3d().direct_space_state.intersect_ray(query).is_empty():
  status="Device placement blocked"
  return false
 var clearance:=PhysicsShapeQueryParameters3D.new()
 var footprint:=Rect2()
 var nav: Navigation=null
 if barrier:
  # Only arenas with explicit navigation; no door or optional event terminal blockage.
  if not room in [1,2,3] or not navigation_rooms.has(room) or not player.is_on_floor():
   status="Barrier needs grounded arena placement"
   return false
  var half: Vector2=layout.module(room).half
  var local: Vector3=pos-layout.center(room)
  if absf(local.x)>half.x-Devices.BARRIER_WALL_MARGIN or absf(local.z)>half.y-Devices.BARRIER_WALL_MARGIN:
   status="Keep barrier away from doorways"
   return false
  var floor_query:=PhysicsRayQueryParameters3D.create(pos+Vector3.UP*0.25,pos-Vector3.UP*0.65)
  floor_query.exclude=[player.get_rid()]
  var floor_hit:=player.get_world_3d().direct_space_state.intersect_ray(floor_query)
  if floor_hit.is_empty() or not floor_hit.collider is StaticBody3D or floor_hit.normal.y<0.9 or absf(floor_hit.position.y-layout.center(room).y)>0.05:
   status="Barrier requires level arena floor"
   return false
  pos.y=float(floor_hit.position.y)+0.02
  var box:=BoxShape3D.new()
  box.size=Devices.BARRIER_SIZE+Vector3(0.10,0.0,0.10)
  clearance.shape=box
  clearance.transform=Transform3D(Basis(Vector3.UP,yaw),pos+Vector3.UP*(Devices.BARRIER_SIZE.y*0.5))
  var extent:=Vector2(Devices.BARRIER_SIZE.x,Devices.BARRIER_SIZE.z) if absf(forward.z)>0.5 else Vector2(Devices.BARRIER_SIZE.z,Devices.BARRIER_SIZE.x)
  footprint=Rect2(Vector2(local.x,local.z)-extent*0.5,extent)
  nav=navigation_rooms[room]
 else:
  var shape:=SphereShape3D.new()
  shape.radius=0.32
  clearance.shape=shape
  clearance.transform=Transform3D(Basis.IDENTITY,pos+Vector3.UP*0.35)
  clearance.exclude=[player.get_rid()]
 if not player.get_world_3d().direct_space_state.intersect_shape(clearance,1).is_empty():
  status="Device footprint blocked"
  return false
 var d: Array=Devices.spec(device_id)
 var device:=Device.new()
 if barrier:
  if not nav.add_temporary(device.get_instance_id(),footprint):
   device.free()
   status="Barrier would obstruct navigation"
   return false
  device.navigation=nav
  device.rotation.y=yaw
 device.kind=device_id
 device.owner_body=player
 device.technology=float(stats.technology)
 device.life=float(d[2])*float(stats.duration)
 device.room_id=room
 device.room_center=layout.center(room)
 device.room_half=layout.module(room).half
 device.heal_requested.connect(func(amount: int):
  if in_run and not ended: heal(amount))
 world.add_child(device)
 device.global_position=pos
 run_state.portable_charges-=1
 run_state.portable_id="portable_turret"
 status=str(d[0])+" deployed"
 return true
func has_live_pulse() -> bool:
 for node in world.get_children():
  if node is Pulse and not node.spent:
   return true
 return false
func has_live_grenade() -> bool:
 for node in world.get_children():
  if node is Grenade and not node.spent:
   return true
 return false
func research_grenade() -> bool:
 if in_run or not can_save:
  return false
 var before_xp:=profile.xp
 var before_level:=profile.grenade_level
 if not profile.research_grenade():
  status="Research complete or insufficient XP"
  return false
 if not store.save_profile(profile):
  profile.xp=before_xp
  profile.grenade_level=before_level
  status="Grenade research save failed"
  return false
 status="Unlocked "+str(Grenades.spec(Grenades.IDS[profile.grenade_level-1])[0])
 var device_index:=Devices.UNLOCK_LEVELS.find(profile.grenade_level)
 if device_index>=0: status+=" + "+str(Devices.spec(Devices.IDS[device_index])[0])
 return true
func cycle_grenade() -> void:
 var index:=grenade_options.find(grenade_kind)
 grenade_kind=grenade_options[posmod(index+1,grenade_options.size())]
 status="Grenade: "+str(Grenades.spec(grenade_kind)[0])
func throw_grenade() -> bool:
 if not in_run or ended or ability.grenades<=0:
  return false
 var origin:=player.camera.global_position
 var dir: Vector3=-player.camera.global_transform.basis.z
 var query:=PhysicsRayQueryParameters3D.create(origin,origin+dir*0.55)
 query.exclude=[player.get_rid()]
 if not player.get_world_3d().direct_space_state.intersect_ray(query).is_empty():
  status="Throw blocked"
  return false
 if not ability.spend_grenade():
  return false
 var grenade:=Grenade.new()
 grenade.kind=grenade_kind
 grenade.owner_body=player
 grenade.technology=float(stats.technology)
 world.add_child(grenade)
 grenade.global_position=origin+dir*0.55
 grenade.velocity=dir*9.0+Vector3.UP*2.0
 status=str(Grenades.spec(grenade_kind)[0])+" thrown"
 return true
func advance_wheel(delta: float) -> void:
 settle_wheel(fortune,wheel,delta)
 for id in bonus_fortunes:
  settle_wheel(bonus_fortunes[id],bonus_wheels[id],delta)
func settle_wheel(model: Fortune,visual: Wheel,delta: float) -> void:
 if model.pending<0:
  return
 var result := model.tick(delta)
 if not result.is_empty():
  visual.finish_animation()
  heal(int(result.heal))
  status=str(result.text)
  apply_effects()
 visual.update(model)
func bonus_interaction(item: Node3D,stage: int) -> bool:
 if item.has_meta("shop_room"):
  var id: int=item.get_meta("shop_room")
  var model: Shop=bonus_shops[id]
  if item.has_meta("offer_index"):
   var index: int=item.get_meta("offer_index")
   prompt.text+="\n"+shop_interaction_hint(model,index)
   if not model.offers[index].sold and model.offers[index].kind in ["weapon","mystery"]:
    prompt.text+="\n"+confirmation_hint(confirmation_left>0)
   if Input.is_action_just_pressed("interact"):
    confirm_shop(stage,index,model)
  else:
   if run_state.location_level>=5:
    if Input.is_action_just_pressed("cycle"):
     model.next_category()
    prompt.text+="\nT: next assortment — "+str(Shop.CATEGORIES[model.category])
   prompt.text+="\nE: Reroll — %d CR"%model.reroll_cost() if run_state.location_level>=3 else "\nLocked: research Locations III"
   if Input.is_action_just_pressed("interact"):
    if model.reroll():
     refresh_shop()
     status="Bonus shop refreshed"
    else:
     status="Reroll unavailable"
  return true
 if item.has_meta("wheel_room"):
  var id: int=item.get_meta("wheel_room")
  var model: Fortune=bonus_fortunes[id]
  if model.pending>=0:
   prompt.text+="\nSpinning..."
  elif wheel_pending():
   prompt.text+="\nAnother wheel is spinning"
  elif model.spins>=Fortune.MAX_SPINS:
   prompt.text+="\nNo spins remaining"
  else:
   prompt.text+="\nE: Spin — %d CR"%model.cost()
   if model.hidden:
    prompt.text+=" | Hidden sectors"
   else:
    model.refresh()
    for i in range(Fortune.NAMES.size()):
     prompt.text+=("\n" if i%2==0 else "  |  ")+"%s %.1f%%"%[Fortune.NAMES[i],model.weights[i]/model.total_weight()*100.0]
   if Input.is_action_just_pressed("interact"):
    start_spin(model,bonus_wheels[id])
  return true
 return false
func selected_curse() -> String:
 var choices := Effects.curse_choices(run_state)
 if choices.is_empty():
  return ""
 cleanse_index=posmod(cleanse_index,choices.size())
 return choices[cleanse_index]
func cleanse_selected() -> bool:
 var id := selected_curse()
 if id.is_empty() or not Effects.cleanse(run_state,id):
  status="No curse, insufficient CR, or locked by Lock"
  return false
 status="Removed "+str(Effects.CURSES[id][0])
 apply_effects()
 return true
func handle_out_of_bounds() -> bool:
 if not is_instance_valid(player) or ended or player.global_position.y>=-12.0:
  return false
 if in_run:
  # No free teleport past room gates or recovery of an inaccessible run.
  hp=0
  ended=true
  call_deferred("finish_run",false,"fall")
 else:
  player.global_position=Vector3(0,0.12,3)
  player.velocity=Vector3.ZERO
  player.recoil_offset=0.0
  player.leave_ladder()
  player.camera.rotation.x=player.pitch
  if practice_mode and course_step in [1,2,3,4]:
   course_step=0
   course_time=0.0
  status="Returned to safe spawn"
 return true

func confirmation_hint(armed: bool) -> String:
 return loc("%s again: confirm")%tutorial_key("interact") if armed else loc("Requires confirmation")

func localized_status(value: String) -> String:
 if value in ["Press E again to accept cache risk","Press E again to confirm purchase","Press E again to confirm"]:
  return loc(value.replace("Press E again","Press %s again"))%tutorial_key("interact")
 var translated:=loc(value)
 if translated!=value:
  return translated
 var prefixes: Array=[["Entered ","Entered %s"],["Unlocked ","Unlocked %s"],["Blueprint unlocked: ","Blueprint unlocked: %s"],["Class unlocked: ","Class unlocked: %s"],["Selected ","Selected %s"],["Ability: ","Ability: %s"],["Removed ","Removed %s"],["Grenade: ","Grenade: %s"],["Card researched: ","Card researched: %s"],["Discovered: ","Discovered: %s"]]
 for pair in prefixes:
  var prefix: String=pair[0]
  if value.begins_with(prefix):
   return loc(pair[1])%loc(value.substr(prefix.length()))
 if value.ends_with(" thrown"):
  return loc("%s thrown")%loc(value.trim_suffix(" thrown"))
 if value.ends_with(" deployed"):
  return loc("%s deployed")%loc(value.trim_suffix(" deployed"))
 return value
func build_run_heading() -> String:
 var result: String=""
 if in_run:
  var objective: String="Find exit" if cleared.has(3) else ("Defeat guardian" if cleared.has(1) and cleared.has(2) else "Clear two combat rooms")
  result=loc("SECTOR %d/%d   |   CR %d   |   Threats %d\n%s\nLuck %+d | Curses %d | Tech x%.2f")%[sector,SECTORS,run_state.credits,remaining,loc(objective),shop.luck(),Effects.total_curses(run_state),float(stats.technology)]
  if current_room==3 and is_instance_valid(boss_encounter) and not boss_encounter.stopped:
   result+="\n"+loc(boss_encounter.description())
  var keys:=loc("%s interact / %s map / Esc pause")%[tutorial_key("interact"),tutorial_key("map")]
  result+="\n"+loc(RunConfig.name_for(difficulty))+" | "+loc(str(layout.rooms[current_room].kind).capitalize())+"  |  "+keys if current_room>=0 else "\n"+keys
 else:
  result=loc("HUB | XP %d | Blueprints %d | Cards %d/%d | Class: %s")%[profile.xp,profile.unlocked.size(),profile.card_pool().size(),Catalog.DATA.size(),loc(Classes.spec(profile.selected_class)[0])]
  result+="\n"+loc("Follow the floor markings to the airlock")
 result+="\n"+localized_status(status)
 return result
func hub_action(action: String) -> String:
 return "[%s] %s"%[tutorial_key("interact"),loc(action)]

func compact_run_heading() -> String:
 var result:=loc("SECTOR %02d   /   %d CR")%[sector,run_state.credits]
 var complete:=int(cleared.has(1))+int(cleared.has(2))
 if cleared.has(3):
  return result+"\n"+loc("Find exit")
 if complete==2:
  var objective:=loc("Defeat guardian")
  if current_room==3 and is_instance_valid(boss_encounter) and not boss_encounter.stopped:
   objective=loc(boss_encounter.description())
  return result+"\n"+objective
 return result+"\n"+loc("Clear two combat rooms")+"     %d/2"%complete

func _physics_process(delta: float) -> void:
 var mouse_started:=h02_mouse_started
 h02_mouse_started=false
 if paused or not is_instance_valid(player) or not player.active or ended:
  return
 tick_h02_receipt(delta)
 if handle_out_of_bounds(): return
 confirmation_left=maxf(0.0,confirmation_left-delta)
 if confirmation_left<=0:
  clear_confirmation()
 hit_timer = maxf(0.0,hit_timer-delta)
 crosshair.set_feedback(hit_timer>0.0,reduced_flashes)
 if practice_mode:
  tick_practice(delta)
  return
 if in_run:
  elapsed += delta
  discover_room()
  update_world_events(delta)
  for zone in electrical_zones:
   if ended: break
   zone.tick(delta,zone.occupies(player.global_position))
  if is_instance_valid(boss_encounter): boss_encounter.tick(delta)
  if ended: return
  update_service_labels()
  update_regeneration(delta)
  var can_use_map:=Effects.count(run_state,"oblivion")==0
  if (Input.is_action_just_pressed("map") and can_use_map) or (floor_map.expanded and not can_use_map):
   floor_map.expanded=not floor_map.expanded if can_use_map else false
   fire_blocked=true
   apply_hud_layout()
  var map_open: bool=floor_map.expanded
  floor_map.current=current_room
  floor_map.player_position=player.global_position
  floor_map.player_yaw=player.rotation.y
  floor_map.toggle_binding=tutorial_key("map")
  floor_map.visible=can_use_map
  floor_map.queue_redraw()
  advance_wheel(delta)
  if ability.tick(delta):
   if ability.class_id=="bastion":
    shield=0
   apply_effects()
   ability_feedback("ABILITY EXPIRED")
  if not map_open and Input.is_action_just_pressed("ability"):
   activate_ability()
  if not map_open and Input.is_action_just_pressed("grenade_cycle"):
   cycle_grenade()
  if not map_open and Input.is_action_just_pressed("grenade"):
   throw_grenade()
  if not map_open and Input.is_action_just_pressed("deploy"):
   deploy_portable()
  var was_reloading:=weapon.reload_left>0
  weapon.tick(delta)
  if was_reloading and weapon.reload_left<=0:
   run_state.events.publish("reload",{"weapon":weapon.id,"magazine":weapon.magazine})
  dry_timer=maxf(0,dry_timer-delta)
  if fire_blocked and not Input.is_action_pressed("fire"):
   fire_blocked=false
  if not map_open and Input.is_action_just_pressed("reload"):
   if weapon.reload():
    if weapon.jammed:
     status="Clearing jam"
   elif weapon.magazine<weapon.capacity() and weapon.reserve<=0 and not weapon.jammed:
    status="No reserve ammunition"
  var spec: Array = weapon.spec()
  var wants_fire := Input.is_action_pressed("fire") if bool(spec[6]) else Input.is_action_just_pressed("fire")
  if fire_blocked or map_open:
   wants_fire=false
  if wants_fire and weapon.can_fire() and Effects.jam_chance(run_state)>0 and weapon.try_jam(Effects.jam_chance(run_state),shot_rng.randf()):
   status="Weapon jammed — R to clear"
  if wants_fire and weapon.magazine<=0 and weapon.reload_left<=0 and dry_timer<=0:
   status="Empty — R to reload" if weapon.reserve>0 else "Out of ammunition"
   dry_timer=0.45
  if wants_fire and weapon.fire():
   card_events.begin_shot()
   shots_fired+=1
   shot_chain=run_state.events.publish("shot",{"weapon":weapon.id,"airborne":not player.is_on_floor()})
   var multiplier:=float(stats.damage)
   if weapon.magazine==0 and Catalog.count(run_state.cards,"last_round")>0:
    multiplier*=3.0
   if hp<float(max_hp)*0.35:
    multiplier*=1.0+0.3*Catalog.count(run_state.cards,"adrenaline")
   var hit_shot:=false
   for pellet in range(int(spec[7])):
    var movement_factor:=1.0+minf(0.6,Vector2(player.velocity.x,player.velocity.z).length()*0.06)
    var spread:=float(spec[8])*float(stats.spread)*movement_factor*(0.55 if player.aiming else 1.0)
    if weapon.id=="pulse":
     var crit: bool=float(stats.critical_chance)>0 and shot_rng.randf()<float(stats.critical_chance)
     launch_pulse(spread,roundi(float(spec[1])*multiplier*(float(stats.critical_multiplier) if crit else 1.0)),crit)
    else:
     var hit:=ray(80.0,spread)
     if not hit.is_empty() and hit.collider is Enemy:
      var critical: bool=float(stats.critical_chance)>0 and shot_rng.randf()<float(stats.critical_chance)
      var damage:=roundi(float(spec[1])*multiplier*(float(stats.critical_multiplier) if critical else 1.0))
      if hit_with_cards(hit.collider,damage,critical):
       hit_timer=0.15
       hit_shot=true
   if hit_shot:
    shots_hit+=1
   elif weapon.id!="pulse":
    missed_shot()
   player.add_recoil(0.0 if reduced_motion else (0.018 if bool(spec[6]) else 0.035))
   weapon_view.shot(0.0 if reduced_motion else (0.025 if bool(spec[6]) else 0.045))
  weapon_view.update(delta,player.aiming,weapon.reload_left>0 or weapon.clear_left>0 or weapon.equip_left>0)
  heading.text=compact_run_heading()
  ability_hud.snapshot=stats
  ability_hud.health=hp
  ability_hud.armor=armor
  ability_hud.shield=shield
  ability_hud.ability_name=loc(str(Classes.spec(ability.class_id)[0]))
  ability_hud.time_left=ability.cooldown
  ability_hud.active_left=ability.active_left
  ability_hud.cooldown_total=float(Classes.spec(ability.class_id)[4])*float(stats.cooldown)
  ability_hud.charges=ability.grenades
  ability_hud.devices=run_state.portable_charges
  ability_hud.ability_binding=tutorial_key("ability")
  ability_hud.device_binding=tutorial_key("deploy")
  ability_hud.grenade_binding=tutorial_key("grenade")
  ability_hud.device_name=loc(str(Devices.spec(run_state.portable_id)[6])) if run_state.portable_charges>0 else "—"
  ability_hud.grenade_name=loc(str(Grenades.spec(grenade_kind)[0]))
  ability_hud.gun_name=loc(str(spec[0]))
  ability_hud.low_ammo=weapon.magazine<=maxi(1,floori(weapon.capacity()*0.2))
  ability_hud.status_text=("[%s] "%tutorial_key("reload")+loc("RELOAD")) if ability_hud.low_ammo and weapon.reserve>0 and weapon.reload_left<=0 and not weapon.jammed else ""
  ability_hud.magazine=weapon.magazine
  ability_hud.reserve=weapon.reserve
  ability_hud.observe_credits(run_state.credits,delta)
  if weapon.jammed or weapon.clear_left>0:
   ability_hud.gun_name+=" / "+loc(weapon.state_name())
  elif weapon.reload_left>0:
   ability_hud.gun_name+=" / "+loc("RELOADING")
  ability_hud.queue_redraw()
  feedback_left=maxf(0,feedback_left-delta)
  feedback_label.visible=feedback_left>0
  feedback_label.size.y=0
 else:
  heading.text=build_run_heading()
 prompt.hide()
 prompt.text=""
 prompt.size.y=0
 if in_run and floor_map.expanded:
  clear_confirmation()
  return
 if is_instance_valid(player.ladder):
  cancel_h02_xp()
  prompt.show()
  prompt.text=loc("%s / %s climb | %s / %s detach")%[tutorial_key("forward"),tutorial_key("back"),tutorial_key("interact"),tutorial_key("jump")]
  clear_confirmation()
  return
 if player.nearby_ladder()!=null:
  cancel_h02_xp()
  prompt.show()
  prompt.text=tutorial_key("interact")+": Mount ladder"
  clear_confirmation()
  return
 var target := ray(2.5)
 if target.is_empty() or not target.collider in stations:
  cancel_h02_xp()
  clear_confirmation()
  return
 prompt.show()
 var item: Node3D = target.collider
 var stage: int = item.get_meta("stage")
 if not in_run and not practice_mode and item.has_meta("h02_research"):
  tick_h02_xp(item,delta,mouse_started)
  return
 cancel_h02_xp()
 if confirmation_stage!=stage or (is_instance_valid(confirmation_item) and confirmation_item!=item):
  clear_confirmation()
 if exploration_interaction(item):
  return
 if event_interaction(item,stage):
  return
 if bonus_interaction(item,stage):
  return
 if stage==113 and not in_run:
  prompt.text=tutorial_key("interact")+": "+loc("Open field challenges")
 elif stage==108 and not in_run:
  prompt.text=hub_action("Enter training range")
 elif stage==107:
  prompt.text=hub_action("Browse field archive")
 elif stage==105:
  var n:=profile.economy_level
  prompt.text=loc("Economy %d/3   /   Starting %d CR")%[n,profile.starting_credits()]
  prompt.text+="\n"+(hub_action("Increase starting CR by 10")+"   /   %d XP"%Progression.ECONOMY_COSTS[n] if n<Progression.ECONOMY_COSTS.size() else loc("Research complete"))
 elif stage==106:
  var n:=profile.location_level
  prompt.text=loc("Location research %d/%d")%[n,Progression.LOCATION_COSTS.size()]
  prompt.text+="\n"+(hub_action(Progression.LOCATION_NAMES[n])+"   /   %d XP"%Progression.LOCATION_COSTS[n] if n<Progression.LOCATION_COSTS.size() else loc("Research complete"))
 elif stage>=100:
  var card_stage:=stage-100
  var index:=profile.card_stage_level(card_stage)
  var entries: Array=Catalog.RESEARCH[card_stage]
  if not profile.card_stage_available(card_stage):
   prompt.text=loc("Complete the previous card workshop")
  elif index>=entries.size():
   prompt.text=loc("Research complete")
  else:
   var card: Array=Catalog.DATA[entries[index]]
   prompt.text=loc(str(card[0]))+"   /   "+loc(str(Catalog.RARITIES[card[3]]))+"\n"+loc(str(card[1]))
   prompt.text+="\n"+hub_action("Research")+"   /   %d XP   /   %d/%d"%[Catalog.RESEARCH_COSTS[card_stage],index,entries.size()]
 elif stage >= 0:
  var index := profile.level(stage)
  var entries: Array = Progression.STAGES[stage]
  if item.has_meta("h02_research") and not profile.available(stage):
   prompt.text="Завершите предыдущую секцию чертежей" if TranslationServer.get_locale().begins_with("ru") else "Complete the previous blueprint section"
  elif index == entries.size():
   prompt.text=loc("Research complete")
  else:
   prompt.text=loc(str(Weapon.DATA[entries[index]][0]))+"   /   %d/%d"%[index,entries.size()]
   prompt.text+="\n"+hub_action("Research")+"   /   %d XP"%Progression.COSTS[stage]
 elif stage<=-30 and stage>=-39:
  var service_id: String=Services.IDS[-30-stage]
  if Input.is_action_just_pressed("cycle"):
   services.cycle(service_id)
   clear_confirmation()
  var terms:=service_terms(service_id)
  if confirmation_left>0 and confirmation_terms!=terms:
   clear_confirmation()
  prompt.text+="\n"+terms.replace("E:","{interact}:").replace("T:","{cycle}:").format({"interact":tutorial_key("interact"),"cycle":tutorial_key("cycle")})
  if needs_service_confirmation(service_id) and terms.contains("E:"):
   prompt.text+="\n"+confirmation_hint(confirmation_left>0)
 elif stage==-25:
  prompt.text+="\nStarter already claimed" if run_state.starter_claimed else "\nE: Free starting blueprint — "+str(Weapon.DATA[starter_offer][0])
 elif stage==-24:
  prompt.text+="\nExtra cache empty" if item.claimed else "\nE: Open extra supply cache"
 elif stage==-23:
  prompt.text+="\nCard group closed" if card_choice.resolved else "\nE: Decline all cards%s"%(" / +%d CR"%(20*Catalog.count(run_state.cards,"recycler")) if Catalog.count(run_state.cards,"recycler")>0 else "")
 elif stage<=-20 and stage>=-22:
  prompt.text+="\n"+card_choice.describe(-20-stage)
 elif stage <= -10:
  var index: int=-10-stage
  prompt.text+="\n"+shop_interaction_hint(shop,index)
  if index>=0 and index<shop.offers.size() and not shop.offers[index].sold and shop.offers[index].kind in ["weapon","mystery"]:
   prompt.text+="\n"+confirmation_hint(confirmation_left>0)
 elif stage == -3:
  if run_state.location_level>=5:
   if Input.is_action_just_pressed("cycle"):
    shop.next_category()
   prompt.text+="\nT: next assortment — "+str(Shop.CATEGORIES[shop.category])
  prompt.text += "\nE: Reroll — %d CR" % shop.reroll_cost() if run_state.location_level>=3 else "\nLocked: research Locations III in hub"
 elif stage == -4:
  if fortune.pending>=0:
   prompt.text += "\nSpinning..."
  elif wheel_pending():
   prompt.text += "\nAnother wheel is spinning"
  elif fortune.spins>=Fortune.MAX_SPINS:
   prompt.text += "\nNo spins remaining"
  else:
   prompt.text += "\nE: Spin — %d CR" % fortune.cost()
   if fortune.hidden:
    prompt.text += " | Hidden sectors"
   else:
    fortune.refresh()
    for i in range(Fortune.NAMES.size()):
     prompt.text += ("\n" if i%2==0 else "  |  ")+"%s %.1f%%" % [Fortune.NAMES[i],fortune.weights[i]/fortune.total_weight()*100.0]
 elif stage == -5:
  if Input.is_action_just_pressed("cycle"):
   cleanse_index+=1
  var id := selected_curse()
  if id.is_empty():
   prompt.text += "\nNo curses"
  else:
   prompt.text += "\nT: cycle | E: remove %s — %d CR\n%s" % [Effects.CURSES[id][0],Effects.price(run_state,50),Effects.CURSES[id][1]]
   if id!="lock" and Effects.count(run_state,"lock")>0:
    prompt.text += "\nRemove Lock first"
 elif stage == -9:
  if profile.grenade_level>=Grenades.IDS.size():
   prompt.text+="\nAll grenade blueprints researched"
  else:
   var next: Array=Grenades.spec(Grenades.IDS[profile.grenade_level])
   prompt.text+="\n%s | %s\nE: Research — %d XP (%d/8 unlocked)" % [next[0],next[1],Grenades.COSTS[profile.grenade_level],profile.grenade_level]
  var device_count:=0
  for level in Devices.UNLOCK_LEVELS:
   if profile.grenade_level>=level: device_count+=1
  prompt.text+="\nDevices %d/%d — J to deploy"%[device_count,Devices.IDS.size()]
  if device_count<Devices.IDS.size():
   prompt.text+="\nNext: %s (grenade research %d/8)"%[Devices.spec(Devices.IDS[device_count])[0],Devices.UNLOCK_LEVELS[device_count]]
 elif stage == -8:
  if Input.is_action_just_pressed("cycle"):
   class_index=posmod(class_index+1,Classes.IDS.size())
   show_agent_profile(item,Classes.IDS[class_index])
  var id: String=Classes.IDS[class_index]
  var c: Array=Classes.spec(id)
  prompt.text=loc(str(c[0]))+("   /   "+loc("SELECTED") if id==profile.selected_class else "")
  prompt.text+="\n"+loc("%d HP / %d armor / %.1f m/s")%[c[1],c[2],c[3]]
  prompt.text+="\n"+loc(str(c[6]))+"   /   "+loc(str(c[7]))
  prompt.text+="\n[%s] %s   /   "%[tutorial_key("cycle"),loc("Browse classes")]
  if profile.class_available(id):
   prompt.text+=hub_action("Select class")
  elif Classes.RESEARCH.has(id):
   var cost: Array = Classes.RESEARCH[id]
   prompt.text+=hub_action("Research")+" (%s)"%(loc("%d XP / %d researched blueprints")%[cost[0],cost[1]])
  else:
   prompt.text+=loc("Class unavailable")
 elif stage == -7:
  prompt.text+="\n"+item.describe()
  if not item.claimed and not item.declined:
   if item.requires_confirmation():
    prompt.text+="\n"+confirmation_hint(confirmation_item==item and confirmation_left>0)
   if Input.is_action_just_pressed("cycle"):
    item.decline()
    clear_confirmation()
    status="Reward declined"
 elif stage == -6:
  prompt.text += "\nSupply cache empty" if supply_used else "\nE: take 30 HP and 36 reserve ammo"
 elif stage == -1:
  prompt.text=tutorial_key("interact")+": "+loc("Prepare expedition")
 else:
  prompt.text += ("\nE: Next sector" if sector<SECTORS else "\nE: Evacuate") if remaining == 0 else "\nEliminate remaining enemies"
 if Input.is_action_just_pressed("interact"):
  if stage == -1:
   show_briefing.call_deferred(true)
  elif stage == -2:
   request_exit()
  elif stage<=-30 and stage>=-39:
   confirm_service(stage,Services.IDS[-30-stage])
  elif stage==-25:
   claim_starter_blueprint()
  elif stage==-24:
   claim_cache(item as Cache)
  elif stage==-23:
   claim_choice(-1)
  elif stage<=-20 and stage>=-22:
   claim_choice(-20-stage)
  elif stage <= -10:
   confirm_shop(stage,-10-stage)
  elif stage == -3:
   if shop.reroll():
    refresh_shop()
    status = "Shop refreshed"
   else:
    status = "Reroll research required" if run_state.location_level<3 else "Insufficient credits"
  elif stage == -4:
   if not start_spin():
    status="Spin unavailable"
  elif stage == -5:
   cleanse_selected()
  elif stage == -9:
   research_grenade()
  elif stage == -8:
   var chosen: String=Classes.IDS[class_index]
   if profile.class_available(chosen):
    if not select_class(chosen):
     status="Class selection save failed"
   else:
    unlock_class(chosen)
  elif stage == -7:
   confirm_cache(item as Cache,stage)
  elif stage == -6:
   if not supply_used:
    supply_used=true
    heal(30)
    weapon.reserve+=36
    status="Supplies received"
  elif stage==113 and not in_run:
   show_challenges.call_deferred(true)
  elif stage==108 and not in_run:
   open_practice.call_deferred(true)
  elif stage==107:
   open_hub_archive.call_deferred()
  elif stage==105 or stage==106:
   research_meta(stage==106)
  elif stage>=100:
   research_card(stage-100)
  elif stage >= 0:
   research(stage)
func dossier_line(parent: Control,text: String,size: int,color: Color=Color(0.85,0.89,0.88)) -> Label:
 var label:=Label.new()
 label.text=loc(text)
 label.add_theme_font_size_override("font_size",size)
 label.modulate=color
 label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 parent.add_child(label)
 return label
func toggle_build() -> void:
 if is_instance_valid(build_overlay):
  build_overlay.queue_free()
  build_overlay=null
  set_paused(false)
  return
 if not in_run or ended or paused:
  return
 set_paused(true)
 if not is_instance_valid(pause_overlay):
  return
 pause_overlay.hide()
 build_overlay=ColorRect.new()
 build_overlay.color=Color(0.055,0.08,0.085)
 ui.add_child(build_overlay)
 build_overlay.size=get_viewport().get_visible_rect().size
 var box:=VBoxContainer.new()
 build_overlay.add_child(box)
 box.position=Vector2(36,24)
 box.size=build_overlay.size-Vector2(72,48)
 box.add_theme_constant_override("separation",10)
 dossier_line(box,"FIELD DOSSIER  /  BUILD",28,Color.WHITE)
 dossier_line(box,"%s  |  %s  |  %d CR     •     TAB / ESC to close" % [Classes.spec(ability.class_id)[0],weapon.spec()[0],run_state.credits],16)
 box.add_child(HSeparator.new())
 var columns:=HBoxContainer.new()
 columns.add_theme_constant_override("separation",32)
 columns.custom_minimum_size.y=maxf(160,build_overlay.size.y-200)
 columns.size_flags_vertical=Control.SIZE_EXPAND_FILL
 box.add_child(columns)
 var left:=VBoxContainer.new()
 left.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 columns.add_child(left)
 dossier_line(left,"CARDS  /  %d TYPES"%run_state.cards.size(),20,Color(0.62,0.81,0.79))
 var scroll:=ScrollContainer.new()
 scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
 left.add_child(scroll)
 var rows:=VBoxContainer.new()
 rows.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 rows.add_theme_constant_override("separation",8)
 scroll.add_child(rows)
 for id in run_state.cards:
  if Catalog.DATA.has(id):
   var d: Array=Catalog.DATA[id]
   var entry:=VBoxContainer.new()
   rows.add_child(entry)
   dossier_line(entry,"%s  ×%d  /  %s"%[d[0],run_state.cards[id],Catalog.RARITIES[d[3]]],17,Pedestal.RARITY_COLORS[d[3]])
   dossier_line(entry,str(d[1]),15)
   entry.add_child(HSeparator.new())
 if run_state.cards.is_empty():
  dossier_line(rows,"No cards collected yet.",16)
 var right:=VBoxContainer.new()
 right.custom_minimum_size.x=minf(390.0,build_overlay.size.x*0.34)
 columns.add_child(right)
 dossier_line(right,"CURRENT STATS",20,Color(0.62,0.81,0.79))
 for line_text in ["HP %d / %d    ARMOR %d / %d"%[hp,max_hp,armor,max_armor],"Damage x%.2f    Technology x%.2f"%[float(stats.damage),float(stats.technology)],"Rate x%.2f    Reload x%.2f"%[float(stats.cadence),float(stats.reload)],"Crit %.0f%%    Resist %.0f%%"%[100*float(stats.critical_chance),100*float(stats.resistance)],"Luck %+d    Grenades %d/%d"%[int(stats.luck),ability.grenades,ability.grenade_capacity]]:
  dossier_line(right,line_text,16)
 right.add_child(HSeparator.new())
 dossier_line(right,"CURSES  /  %d"%Effects.total_curses(run_state),20,Color(0.95,0.56,0.48))
 var curse_scroll:=ScrollContainer.new()
 curse_scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
 right.add_child(curse_scroll)
 var curses_box:=VBoxContainer.new()
 curses_box.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 curse_scroll.add_child(curses_box)
 for id in Effects.curse_choices(run_state):
  dossier_line(curses_box,"%s ×%d"%[Effects.CURSES[id][0],Effects.count(run_state,id)],17,Color(1.0,0.57,0.5))
  dossier_line(curses_box,str(Effects.CURSES[id][1]),15)
 if run_state.curses.is_empty():
  dossier_line(curses_box,"No active curses.",16)
 var close_row:=HBoxContainer.new()
 close_row.alignment=BoxContainer.ALIGNMENT_END
 box.add_child(close_row)
 var close_button:=Button.new()
 close_button.text="Return to expedition"
 close_button.custom_minimum_size=Vector2(240,42)
 close_row.add_child(close_button)
 close_button.pressed.connect(toggle_build)
func set_paused(value: bool) -> void:
 if ended or not is_instance_valid(world) or paused==value:
  return
 paused=value
 cancel_h02_xp()
 clear_confirmation()
 if paused:
  world.process_mode=Node.PROCESS_MODE_DISABLED
  player.active=false
  Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
  pause_overlay=ColorRect.new()
  ui.add_child(pause_overlay)
  var panel:=BunkerStyle.modal(pause_overlay,get_viewport().get_visible_rect().size)
  BunkerStyle.frame(panel,loc("COMMAND TERMINAL"))
  var title:=Label.new()
  title.text=loc("PAUSED")
  title.add_theme_font_size_override("font_size",28)
  panel.add_child(title)
  button(panel,"Resume",func(): set_paused(false)).theme_type_variation="BunkerPrimary"
  button(panel,"Settings",show_controls)
  if in_run:
   var save_button:=Button.new()
   save_button.text=loc("Save safe room and exit")
   save_button.modulate=Color(0.75,0.95,0.85)
   var reason:=safe_save_reason()
   save_button.disabled=not reason.is_empty()
   panel.add_child(save_button)
   save_button.pressed.connect(save_and_exit)
   var save_feedback:=Label.new()
   save_feedback.name="SaveFeedback"
   save_feedback.text=loc(reason) if not reason.is_empty() else ""
   save_feedback.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
   save_feedback.visible=not reason.is_empty()
   panel.add_child(save_feedback)
   var exit_save:=Button.new()
   exit_save.text=loc("Exit to previous checkpoint...")
   exit_save.disabled=not can_save or profile.checkpoint.is_empty()
   panel.add_child(exit_save)
   exit_save.pressed.connect(func():
    exit_save.disabled=true
    var note:=Label.new()
    note.text=loc("Resume from the previous checkpoint.\nAll subsequent actions will be lost.")
    panel.add_child(note)
    button(panel,"Confirm exit to menu",show_menu))
   var confirm:=Button.new()
   confirm.text=loc("Abandon expedition...")
   confirm.modulate=Color(1.0,0.68,0.62)
   panel.add_child(confirm)
   confirm.pressed.connect(func():
    confirm.disabled=true
    var warning:=Label.new()
    warning.text=loc("Current sector progress is lost.\nCompleted sector XP is retained.")
    panel.add_child(warning)
    button(panel,"Confirm abandon",func():
     set_paused(false)
     ended=true
     finish_run(false,"abandoned")))
  elif practice_mode:
   var leave:=button(panel,"Main menu" if practice_return.is_empty() else practice_exit_label(),exit_practice)
   leave.name="LeavePractice"
  else:
   button(panel,"Main menu",show_menu)
 else:
  close_pause_settings()
  if is_instance_valid(pause_overlay):
   pause_overlay.queue_free()
  pause_overlay=null
  player.active=true
  world.process_mode=Node.PROCESS_MODE_INHERIT
  fire_blocked=true
  Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
func _input(event: InputEvent) -> void:
 if not paused and not in_run and not practice_mode and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED and event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed:
  h02_mouse_started=true
 if finish_display_preview.is_valid() and event is InputEventKey and event.pressed and not event.echo and (event.keycode==KEY_ESCAPE or event.physical_keycode==KEY_ESCAPE):
  get_viewport().set_input_as_handled()
  finish_display_preview.call(false)
  return
 if capture_binding(event):
  get_viewport().set_input_as_handled()
  return
 if not is_instance_valid(player) or ended or not event.is_pressed() or event.is_echo():
  return
 if is_instance_valid(hub_station_overlay):
  if event is InputEventKey and (event.keycode==KEY_ESCAPE or event.physical_keycode==KEY_ESCAPE):
   close_hub_station_panel()
   get_viewport().set_input_as_handled()
  return
 if is_instance_valid(pause_settings_panel):
  if event is InputEventKey and (event.keycode==KEY_ESCAPE or event.physical_keycode==KEY_ESCAPE):
   close_pause_settings()
   get_viewport().set_input_as_handled()
  return
 if not paused and event.is_action_pressed("flashlight") and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
  player.toggle_flashlight()
  get_viewport().set_input_as_handled()
  return
 if event.is_action_pressed("build") and in_run and (not paused or is_instance_valid(build_overlay)):
  get_viewport().set_input_as_handled()
  toggle_build()
 elif event is InputEventKey and (event.keycode==KEY_ESCAPE or event.physical_keycode==KEY_ESCAPE):
  get_viewport().set_input_as_handled()
  if is_instance_valid(build_overlay):
   toggle_build()
  else:
   if not paused and is_instance_valid(floor_map) and floor_map.expanded:
    floor_map.expanded=false
    fire_blocked=true
    apply_hud_layout()
   else:
    set_paused(not paused)
