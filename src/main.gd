extends Node
const Player = preload("res://src/player.gd")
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
const CURRENT_GEOMETRY_VERSION: int=10
const GARAGE_ROUTE_VERSION: int=11
const SORTING_ROUTE_VERSION: int=12
const CoreAssetArt=preload("res://src/core_asset_art.gd")
const IOArt=preload("res://src/interactive_art.gd")
const SurfaceArt=preload("res://src/room_surface_art.gd")
const RouteArt=preload("res://src/garage_sector_art.gd")
var geometry_version: int=CURRENT_GEOMETRY_VERSION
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
const IntakeArt=preload("res://src/intake_art.gd")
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
const TradeArt=preload("res://src/first_trade_art.gd")
var trade_art: TradeArt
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
const RewardPickup=preload("res://src/reward_pickup.gd")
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
const ExpeditionEnemyArt=preload("res://src/expedition_enemy_art.gd")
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
var pause_overlay: Control
var pause_settings_panel: Control
var fire_blocked: bool=false
var dry_timer: float=0.0
var ability_hud: AbilityHud
var max_armor: int=25
var feedback_left: float=0.0
var feedback_label: Label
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
var sorting_group: Array[Enemy]=[]
var sorting_awake:=false
var current_room: int=-1
const SectorApproachArt=preload("res://src/sector_approach_art.gd")
var sector_approach_art: SectorApproachArt
var route_gate: StaticBody3D
var route_outline: Node3D
var route_gate_open:=false
var route_choice_line: Node3D
var boss_gate: StaticBody3D
var exit_gate: StaticBody3D
var guardian_exit_open:=false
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
var tutorial_complete: bool=false
const MenuScreen=preload("res://scenes/menu/main_menu.tscn")
const MenuBackground=preload("res://scenes/menu/airlock_background.tscn")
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
var effects_volume: float=1.0
var display_fullscreen: bool=true
var display_window_size: Vector2i=Vector2i.ZERO
var fit_default_window: bool=false
var window_change_serial: int=0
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
const DEFAULT_WINDOW_SIZE:=Vector2i(1920,1080)
const DISPLAY_PREVIEW_SECONDS:=15
func apply_av_settings() -> void:
 AudioServer.set_bus_volume_db(0,linear_to_db(maxf(master_volume,0.0001)))
 AudioServer.set_bus_mute(0,master_volume<=0.0)
 var effects_bus:=AudioServer.get_bus_index("Effects")
 if effects_bus>=0:
  AudioServer.set_bus_volume_db(effects_bus,linear_to_db(maxf(effects_volume,0.0001)))
  AudioServer.set_bus_mute(effects_bus,effects_volume<=0.0)
 Engine.max_fps=display_fps
 if DisplayServer.get_name()!="headless":
  DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if display_vsync else DisplayServer.VSYNC_DISABLED)
func apply_window_settings(fullscreen: bool, requested_size: Vector2i, resize: bool=true) -> void:
 if DisplayServer.get_name()=="headless":
  return
 window_change_serial+=1
 if fullscreen:
  DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
  return
 var screen:=DisplayServer.window_get_current_screen()
 var leaving_fullscreen:=DisplayServer.window_get_mode()!=DisplayServer.WINDOW_MODE_WINDOWED
 DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
 if not resize:
  return
 if leaving_fullscreen:
  # Native window managers restore their old window geometry asynchronously.
  var serial:=window_change_serial
  await get_tree().create_timer(0.12).timeout
  if serial!=window_change_serial:
   return
 fit_window_to_screen(screen,requested_size)

func fit_window_to_screen(screen: int, requested_size: Vector2i) -> void:
 var usable:=DisplayServer.screen_get_usable_rect(screen)
 var decorations:=DisplayServer.window_get_size_with_decorations()-DisplayServer.window_get_size()
 var available:=(usable.size-decorations).max(Vector2i.ONE)
 var target:=requested_size
 if target==Vector2i.ZERO:
  target=DEFAULT_WINDOW_SIZE
 var scale:=minf(1.0,minf(float(available.x)/target.x,float(available.y)/target.y))
 var fitted:=Vector2i(Vector2(target)*scale).max(Vector2i.ONE)
 DisplayServer.window_set_size(fitted)
 DisplayServer.window_set_position(usable.position+decorations/2+(available-fitted)/2)
func commit_av_settings(volume: float, effects: float, fullscreen: bool, window_size: Vector2i, vsync: bool, fps: int) -> bool:
 var previous: Array=[master_volume,display_fullscreen,display_window_size,display_vsync,display_fps,effects_volume,fit_default_window]
 master_volume=volume
 effects_volume=effects
 display_fullscreen=fullscreen
 display_window_size=window_size
 fit_default_window=window_size==Vector2i.ZERO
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
 effects_volume=previous[5]
 fit_default_window=previous[6]
 return false
func show_av_settings() -> void:
 var panel:=settings_panel("AUDIO / DISPLAY")
 var form:=VBoxContainer.new()
 panel.add_child(form)
 var volume_label:=Label.new()
 form.add_child(volume_label)
 var volume:=HSlider.new()
 volume.min_value=0
 volume.max_value=100
 volume.step=1
 volume.value=master_volume*100
 form.add_child(volume)
 volume_label.text=loc("Master volume: %d%%")%int(volume.value)
 volume.value_changed.connect(func(value: float): volume_label.text=loc("Master volume: %d%%")%int(value))
 var effects_label:=Label.new()
 effects_label.text=loc("Effects volume: %d%%")%int(effects_volume*100)
 form.add_child(effects_label)
 var effects:=HSlider.new()
 effects.name="EffectsVolume"
 effects.max_value=100
 effects.step=1
 effects.value=effects_volume*100
 form.add_child(effects)
 effects.value_changed.connect(func(value: float): effects_label.text=loc("Effects volume: %d%%")%int(value))
 var mode:=OptionButton.new()
 mode.name="DisplayMode"
 mode.add_item(loc("Windowed"))
 mode.add_item(loc("Fullscreen"))
 mode.select(1 if display_fullscreen else 0)
 form.add_child(mode)
 dossier_line(form,"Window size (windowed mode)",16)
 var resolution:=OptionButton.new()
 resolution.name="DisplayResolution"
 for size: Vector2i in WINDOW_SIZE_OPTIONS:
  resolution.add_item("Automatic" if size==Vector2i.ZERO else "%d × %d"%[size.x,size.y])
 resolution.select(WINDOW_SIZE_OPTIONS.find(display_window_size))
 resolution.disabled=display_fullscreen
 form.add_child(resolution)
 mode.item_selected.connect(func(index: int): resolution.disabled=index==1)
 var vsync:=CheckButton.new()
 vsync.text="Vertical sync"
 vsync.button_pressed=display_vsync
 form.add_child(vsync)
 var fps_label:=Label.new()
 fps_label.text="Frame rate limit"
 form.add_child(fps_label)
 var fps:=OptionButton.new()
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
  effects.value=100
  mode.select(1)
  resolution.disabled=true
  resolution.select(0)
  vsync.button_pressed=true
  fps.select(0))
 var apply:=button(form,"Apply and save",func():
  var window_size: Vector2i=WINDOW_SIZE_OPTIONS[resolution.selected]
  var mode_changed:=(mode.selected==1)!=display_fullscreen or window_size!=display_window_size
  if not mode_changed:
   var saved:=commit_av_settings(volume.value/100.0,effects.value/100.0,mode.selected==1,window_size,vsync.button_pressed,FPS_OPTIONS[fps.selected])
   feedback.text="Settings saved." if saved else "Save failed. Previous settings restored."
   return
  var pending_volume:=volume.value/100.0
  var pending_effects:=effects.value/100.0
  var pending_fullscreen:=mode.selected==1
  var pending_vsync:=vsync.button_pressed
  var pending_fps: int=FPS_OPTIONS[fps.selected]
  var restore_window:=preview_window_settings(pending_fullscreen,window_size)
  finish_display_preview=func(confirmed: bool):
   timer.stop()
   finish_display_preview=Callable()
   var saved:=confirmed and commit_av_settings(pending_volume,pending_effects,pending_fullscreen,window_size,pending_vsync,pending_fps)
   if not saved:
    restore_window.call()
    mode.select(1 if display_fullscreen else 0)
    resolution.disabled=display_fullscreen
    resolution.select(WINDOW_SIZE_OPTIONS.find(display_window_size))
   confirmation.hide()
   form.show()
   if resolution.disabled:
    mode.grab_focus()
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
  window_change_serial+=1
  DisplayServer.window_set_mode(previous_mode)
  if previous_mode==DisplayServer.WINDOW_MODE_WINDOWED:
   DisplayServer.window_set_size(previous_size)
   DisplayServer.window_set_position(previous_position)
func apply_hud_layout() -> void:
 if not is_instance_valid(crosshair):
  return
 var viewport_size:=get_viewport().get_visible_rect().size
 var factor:=AbilityHud.effective_scale(hud_scale,viewport_size)
 crosshair.size=Vector2.ONE*40.0*factor
 crosshair.position=(viewport_size-crosshair.size)*0.5
 crosshair.queue_redraw()
 if is_instance_valid(ability_hud):
  ability_hud.hud_scale=hud_scale
  ability_hud.queue_redraw()
 var heading_right:=viewport_size.x-24.0*factor
 if is_instance_valid(floor_map):
  var map_size:=floor_map.panel_size()
  # Keep even the expanded map above the bottom HUD.
  var map_factor:=minf(factor,(viewport_size.y-128.0*factor)/map_size.y)
  floor_map.size=map_size
  floor_map.scale=Vector2.ONE*map_factor
  floor_map.position=Vector2(viewport_size.x-16.0*factor-map_size.x*map_factor,16.0*factor)
  heading_right=floor_map.position.x-16.0*factor
  floor_map.queue_redraw()
 if is_instance_valid(heading):
  heading.add_theme_font_size_override("font_size",maxi(10,roundi((19 if in_run else 16)*factor)))
  heading.position=Vector2.ONE*24.0*factor
  heading.size=Vector2(maxf(1.0,heading_right-heading.position.x),0)
 if is_instance_valid(run_notice):
  run_notice.add_theme_font_size_override("font_size",maxi(10,roundi(15*factor)))
  run_notice.size=Vector2(heading.size.x,0.0)
  place_run_notice()
 if is_instance_valid(prompt):
  prompt.add_theme_font_size_override("font_size",maxi(10,roundi(17*factor)))
  prompt.size=Vector2(minf(640.0*factor,viewport_size.x-48.0*factor),0)
  prompt.position=Vector2((viewport_size.x-prompt.size.x)*0.5,viewport_size.y*0.55)
 if is_instance_valid(feedback_label):
  feedback_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
  feedback_label.add_theme_font_size_override("font_size",maxi(10,roundi(20*factor)))
  feedback_label.size=Vector2(minf(320.0*factor,viewport_size.x-48.0*factor),0)
  feedback_label.position=Vector2((viewport_size.x-feedback_label.size.x)*0.5,viewport_size.y*0.18)
func apply_graphics_settings() -> void:
 apply_hud_layout()
 if is_instance_valid(weapon_view): weapon_view.set_reduced_flashes(reduced_flashes)
 if is_instance_valid(crosshair): crosshair.set_feedback(hit_timer>0.0,reduced_flashes)
 if not is_instance_valid(world):
  return
 for node in world.get_children():
  if node is WorldEnvironment:
   node.environment.fog_enabled=in_run and geometry_version>=3 and sector==3 and graphics_fog
   node.environment.ambient_light_energy=0.7*graphics_brightness
  elif node is DirectionalLight3D:
   node.shadow_enabled=graphics_shadows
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
 brightness.min_value=65
 brightness.max_value=150
 brightness.step=5
 brightness.value=graphics_brightness*100
 panel.add_child(brightness)
 brightness.value_changed.connect(func(value: float): bright_label.text=loc("Ambient brightness: %d%%")%int(value))
 var motion:=CheckButton.new()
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
   hud_slider.value=hud_scale*100
   flashes.set_pressed_no_signal(reduced_flashes)
   feedback.text="Save failed; previous settings retained.")
 apply.name="ApplyGraphics"
 button(panel,"Back",show_controls)
func load_controls() -> void:
 var cfg:=ConfigFile.new()
 if cfg.load(settings_path)!=OK:
  display_fullscreen=not FileAccess.file_exists(settings_path)
  return
 ui_language=UiLocale.normalize(cfg.get_value("interface","language","en"))
 apply_language(ui_language)
 var first: Variant=cfg.get_value("onboarding","complete",true)
 if first is bool: first_launch_complete=first
 var training: Variant=cfg.get_value("onboarding","tutorial_complete",false)
 tutorial_complete=training is bool and training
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
 var sfx: Variant=cfg.get_value("audio","effects",1.0)
 if (sfx is float or sfx is int) and is_finite(float(sfx)):
  effects_volume=clampf(float(sfx),0.0,1.0)
 var fullscreen: Variant=cfg.get_value("display","fullscreen",false)
 var window_size: Variant=cfg.get_value("display","window_size",Vector2i.ZERO)
 var vsync: Variant=cfg.get_value("display","vsync",true)
 var fps: Variant=cfg.get_value("display","fps",0)
 if fullscreen is bool: display_fullscreen=fullscreen
 display_window_size=window_size if window_size is Vector2i and window_size in WINDOW_SIZE_OPTIONS else Vector2i.ZERO
 var fit: Variant=cfg.get_value("display","fit_default_window",false)
 fit_default_window=fit is bool and fit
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
 cfg.set_value("audio","effects",effects_volume)
 cfg.set_value("display","fullscreen",display_fullscreen)
 cfg.set_value("display","window_size",display_window_size)
 cfg.set_value("display","fit_default_window",fit_default_window)
 cfg.set_value("display","vsync",display_vsync)
 cfg.set_value("display","fps",display_fps)
 cfg.set_value("display","shadows",graphics_shadows)
 cfg.set_value("display","fog",graphics_fog)
 cfg.set_value("accessibility","reduced_motion",reduced_motion)
 cfg.set_value("accessibility","hud_scale",hud_scale)
 cfg.set_value("accessibility","reduced_flashes",reduced_flashes)
 cfg.set_value("display","ambient_brightness",graphics_brightness)
 cfg.set_value("onboarding","complete",first_launch_complete)
 cfg.set_value("onboarding","tutorial_complete",tutorial_complete)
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
var run_notice: Label
var crosshair: HitReticle
var stations: Array[Node3D] = []
var status_args: Array=[]
var status_left: float=0.0
var status: String="":
 set(value):
  status=value
  status_args=[]
  status_left=5.0
var in_run: bool = false
var practice_mode: bool=false
var tutorial_active: bool=false
var tutorial_step: int=0
var tutorial_origin: Vector3=Vector3.ZERO
var tutorial_reloads: int=0
var tutorial_run: Run
var tutorial_shop: Shop
var tutorial_pedestals: Array[Pedestal]=[]
var tutorial_research_done: bool=false
var tutorial_gates: Array[StaticBody3D]=[]
var tutorial_airlock: StaticBody3D
var tutorial_airlock_open: bool=false
var tutorial_refill_label: Label3D
var tutorial_supply_exit: Label3D
const SupplyRoomArt=preload("res://scenes/tutorial/supply_room_art.tscn")
const SupplyGate=preload("res://assets/tutorial/supply/models/PressureGate.glb")
const SupplyTerminal=preload("res://assets/tutorial/supply/models/RefillTerminal.glb")
const FirstArenaArt=preload("res://src/first_arena_art.gd")
var first_arena_art: FirstArenaArt
const TutorialRouteArt=preload("res://src/tutorial_route_art.gd")
const TUTORIAL_AIRLOCK:=Vector3(COURSE_X,1.5,-58.0)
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
const GarageReturnArt=preload("res://src/garage_return_art.gd")
var garage_return_art: GarageReturnArt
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
 apply_window_settings(display_fullscreen,display_window_size,display_window_size!=Vector2i.ZERO or fit_default_window)
 install_bindings()
 get_viewport().size_changed.connect(apply_hud_layout)
 show_menu()
func _exit_tree() -> void:
 if ui_translation!=null:
  TranslationServer.remove_translation(ui_translation)
var reward_pickups: Array[RewardPickup]=[]
var combat_xp: Dictionary={}
var has_run_checkpoint:=false
var combat_xp_retry:=0.0
func reward_snapshot() -> Array[Dictionary]:
 var snapshot: Array[Dictionary]=[]
 for pickup in reward_pickups:
  if pickup.kind!="xp":
   snapshot.append(pickup.snapshot())
 return snapshot

func spawn_reward_pickup(kind: String,amount: int,origin: Vector3,healing: int=0,item: String="",token: String="") -> void:
 if amount<=0 and healing<=0 and item.is_empty():
  return
 var position:=origin if origin.is_finite() else player.global_position+Vector3.UP*0.38
 var parcel:=RewardPickup.new({"kind":kind,"amount":amount,"heal":healing,"position":position,"item":item,"token":token})
 world.add_child(parcel)
 reward_pickups.append(parcel)

func drop_credits(amount: int,origin: Vector3) -> void:
 spawn_reward_pickup("cr",amount,origin)

func drop_loot(kind: String,fallback: int,item: String,token: String,origin: Vector3) -> void:
 spawn_reward_pickup(kind,fallback,origin,0,item,token)

func grant_profile_xp_reward(amount: int) -> void:
 profile.pending_xp+=amount

func collect_profile_xp(amount: int) -> bool:
 if not can_save or amount>profile.pending_xp:
  return false
 profile.pending_xp-=amount
 profile.xp+=amount
 if store.save_profile(profile):
  refresh_garage_return()
  return true
 profile.pending_xp+=amount
 profile.xp-=amount
 return false

func uncollected_combat_xp(rewards: Dictionary) -> int:
 var amount:=0
 for reward in rewards.values():
  if not reward.collected:
   amount+=int(reward.amount)
 return amount

func spawn_combat_xp(id: Vector3i,origin: Vector3) -> void:
 spawn_reward_pickup("xp",combat_xp[id].amount,origin)
 var parcel: RewardPickup=reward_pickups.back()
 parcel.combat_id=id

func drop_combat_xp(foe: Enemy,room: int,slot: int) -> void:
 if not can_save:
  return
 var id:=Vector3i(sector,room,slot)
 if combat_xp.has(id):
  return
 var amount:=7 if foe.boss else (1 if foe.elite.is_empty() else 2)
 var origin:=foe.global_position+Vector3(0,0.83,0)
 if not RewardPickup.valid_position(origin):
  origin=foe.room_center+Vector3.UP*0.83
 combat_xp[id]={"amount":amount,"position":origin,"collected":false}
 spawn_combat_xp(id,origin)
 if not save_combat_xp():
  status="XP save failed — pickup retained"

# XP is permanent even when Continue rolls combat back to an older snapshot.
# Keep issuance and collection in the checkpoint without rewriting its world.
func save_combat_xp() -> bool:
 if not has_run_checkpoint:
  return false
 var old:=profile.checkpoint
 profile.checkpoint=old.duplicate()
 profile.checkpoint["combat_xp"]=combat_xp.duplicate(true)
 if store.save_profile(profile):
  return true
 profile.checkpoint=old
 combat_xp_retry=1.0
 return false

func collect_combat_xp(pickup: RewardPickup) -> bool:
 var reward: Dictionary=combat_xp[pickup.combat_id]
 if reward.collected:
  return true
 reward.collected=true
 profile.xp+=pickup.amount
 if save_combat_xp():
  return true
 reward.collected=false
 profile.xp-=pickup.amount
 return false

func settle_reward_pickup(pickup: RewardPickup) -> bool:
 match pickup.kind:
  "cr":
   run_state.credits+=pickup.amount
   set_status_message("+%d CR collected",[pickup.amount])
  "xp":
   var collected:=collect_combat_xp(pickup) if pickup.combat_id.x>0 else collect_profile_xp(pickup.amount)
   if not collected:
    status="XP save failed — pickup retained"
    return false
   set_status_message("+%d XP saved",[pickup.amount])
  "supplies":
   weapon.reserve+=pickup.amount
   heal(pickup.heal)
   status="Supplies collected"
  "card","blueprint":
   var granted: bool
   if pickup.kind=="card":
    granted=run_state.grant_card(pickup.item)
   else:
    granted=run_state.buy_blueprint(pickup.token,pickup.item,0)
    if granted:
     weapon.equip(run_state.weapon)
     if is_instance_valid(weapon_view):
      weapon_view.equip(weapon.id)
   if granted:
    apply_effects()
    status="Loot collected"
   else:
    run_state.credits+=pickup.amount
    if pickup.amount>0:
     set_status_message("Loot unavailable — +%d CR collected",[pickup.amount])
    else:
     status="Loot unavailable"
 return true

func tick_reward_pickups(delta: float) -> void:
 if in_run and combat_xp_retry>0:
  combat_xp_retry=maxf(0.0,combat_xp_retry-delta)
  if combat_xp_retry==0 and combat_xp!=profile.checkpoint.get("combat_xp",{}):
   save_combat_xp()
 for index in range(reward_pickups.size()-1,-1,-1):
  var pickup:=reward_pickups[index]
  if not pickup.approaches(player,delta):
   continue
  if not settle_reward_pickup(pickup):
   pickup.retry_left=1.0
   continue
  reward_pickups.remove_at(index)
  pickup.queue_free()

func station_reward_point(body: Node3D) -> Vector3:
 return Vector3(body.global_position.x,0.38,body.global_position.z+1.1)

func clear_scene() -> void:
 first_arena_art=null
 sector_approach_art=null
 garage_return_art=null
 trade_art=null
 reward_pickups.clear()
 if finish_display_preview.is_valid():
  finish_display_preview.call(false)
 binding_capture=""
 binding_buttons.clear()
 binding_feedback=null
 practice_mode=false
 tutorial_active=false
 tutorial_step=0
 tutorial_reloads=0
 tutorial_run=null
 tutorial_shop=null
 tutorial_pedestals.clear()
 tutorial_research_done=false
 tutorial_gates.clear()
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
 run_notice=null
 ability_hud=null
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
 route_gate=null
 route_outline=null
 route_gate_open=false
 route_choice_line=null
 boss_gate=null
 exit_gate=null
 guardian_exit_open=false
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
 sorting_group.clear()
 sorting_awake=false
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
 panel.position = Vector2(32,32)
 ui.add_child(panel)
 return panel
func screen_backdrop(panel: VBoxContainer) -> void:
 var backdrop:=ColorRect.new()
 backdrop.color=Color(0.055,0.085,0.09)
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
 background.color=Color(0.055,0.085,0.09)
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
 if is_instance_valid(world):
  for node in world.get_children():
   if node is Enemy and node.compact_label:
    node.update_label()
 update_first_arena_signs()
 refresh_sector_approach()
 refresh_garage_return()
 if is_instance_valid(trade_art):
  trade_art.sync(shop,hp>=max_hp,true)
  wheel.update(fortune)
 if tutorial_active and tutorial_shop!=null:
  update_tutorial_shop()
  tutorial_refill_label.text=loc("Ammunition")
  tutorial_supply_exit.text=loc("Research")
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
func needs_first_expedition() -> bool:
 return not tutorial_complete and profile.checkpoint.is_empty() and profile.history.is_empty() and profile.unlocked==["p9"] and profile.xp==0

func show_menu(message: String="") -> void:
 clear_scene()
 in_run=false
 ended=false
 Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
 var entrance:=MenuBackground.instantiate()
 entrance.reduced_motion=reduced_motion
 world=entrance
 add_child(world)
 ui=CanvasLayer.new()
 add_child(ui)
 var menu:=MenuScreen.instantiate()
 ui.add_child(menu)
 var resumable:=not profile.checkpoint.is_empty() and Checkpoint.valid(profile.checkpoint)
 var first:=needs_first_expedition()
 var caption:="Enter garage"
 var primary_action:=func(): build_world(false)
 var description:=""
 if resumable:
  caption="Continue"
  primary_action=resume_checkpoint
  description=loc("Sector %d of %d")%[profile.checkpoint.sector,SECTORS]
 elif first:
  caption="Start game"
  description=loc("Learn the route from the garage")
 var nav: Array=[
  ["MainGarage",loc("Garage"),func(): build_world(false)],
  ["MainTraining",loc("Training"),show_training_menu],
  ["MainSettings",loc("Settings"),show_controls],
  ["MainMore",loc("More"),show_more_menu]
 ]
 var error:=loc(message)
 if not can_save:
  error=loc(store.error) if message.is_empty() else error+"\n"+loc(store.error)
 menu.setup(loc(caption),primary_action,description,nav,loc("Quit"),func(): get_tree().quit(),
  "",func(): pass,error,true)

func show_training_menu() -> void:
 var panel:=records_panel("Training")
 button(panel,"Guided training",open_tutorial)
 button(panel,"Training range",open_practice)
 button(panel,"Back",show_menu)

func show_more_menu() -> void:
 var panel:=records_panel("More")
 button(panel,"Challenges",show_challenges)
 button(panel,"Expedition records",show_history)
 button(panel,"Field archive",open_menu_archive)
 if not first_launch_complete:
  button(panel,"First-run preferences",show_first_launch)
 if not profile.checkpoint.is_empty():
  var replace:=button(panel,"New expedition...",func(): build_world(false))
  replace.name="ReplaceExpedition"
  replace.disabled=not can_save
  var discard:=button(panel,"Discard checkpoint...",func(): confirm_discard_checkpoint(panel))
  discard.disabled=not can_save
 button(panel,"Back",show_menu)

func confirm_discard_checkpoint(panel: VBoxContainer) -> void:
 if panel.has_node("ConfirmDiscard"):
  return
 var confirm:=button(panel,"Confirm discard",func():
  if discard_checkpoint():
   show_menu.call_deferred()
  else:
   show_menu.call_deferred("SAVE FAILED"))
 confirm.name="ConfirmDiscard"
 confirm.grab_focus()

func finish_guided_training() -> void:
 if not tutorial_complete and needs_first_expedition():
  tutorial_complete=true
  first_launch_complete=true
  save_controls()
 build_world(false)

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
func show_briefing(from_hub: bool=false,replace_existing: bool=false,first_expedition: bool=false) -> void:
 briefing_from_hub=from_hub
 var replacing:=replace_existing and not profile.checkpoint.is_empty()
 var panel:=records_panel("EXPEDITION BRIEFING")
 dossier_line(panel,"Choose class, risk level and seed. Permanent research determines available loot.",17)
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
 var risk:=OptionButton.new()
 risk.name="DifficultyChoice"
 for title in RunConfig.NAMES: risk.add_item(loc(title))
 risk.select(0)
 panel.add_child(risk)
 var details:=dossier_line(panel,loc(RunConfig.DETAILS[0]),16)
 risk.item_selected.connect(func(index: int): details.text=loc(RunConfig.DETAILS[index]))
 var seed_field:=LineEdit.new()
 seed_field.name="SeedInput"
 seed_field.placeholder_text=loc("Random seed (blank), or 0–4294967295")
 seed_field.max_length=10
 panel.add_child(seed_field)
 var notice:=dossier_line(panel,("Your saved expedition will be replaced only after a new checkpoint is successfully saved." if replacing else "Existing checkpoint must be discarded from the main menu.") if not profile.checkpoint.is_empty() else (store.error if not can_save else ""),15,Color(0.94,0.65,0.43))
 var confirmation: CheckButton
 if replacing:
  confirmation=CheckButton.new()
  confirmation.name="ConfirmReplacement"
  confirmation.text=loc("I understand that the previous expedition will be lost.")
  panel.add_child(confirmation)

 var start:=Button.new()
 start.name="StartExpedition"
 start.text=loc("Replace checkpoint and begin") if replacing else loc("Begin descent")
 if first_expedition:
  start.text=loc("Start first expedition")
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
  if not start_configured(id,RunConfig.IDS[risk.selected],parsed,replacing and confirmation.button_pressed,from_hub):
   notice.text=loc("Cannot start: invalid configuration, existing checkpoint or save failure."))
 button(panel,"Back",func():
  if briefing_from_hub: build_world(false)
  else: show_menu())
func start_configured(id: String,risk: String,seed_value: int,replace_confirmed: bool=false,garage_route: bool=false) -> bool:
 if in_run or not can_save or (not profile.checkpoint.is_empty() and not replace_confirmed) or not RunConfig.valid(risk) or not profile.class_available(id) or seed_value< -1 or seed_value>4294967295:
  return false
 var old_class:=profile.selected_class
 var old_checkpoint:=profile.checkpoint.duplicate(true)
 profile.selected_class=id
 var first:=needs_first_expedition()
 build_world(true,seed_value,false,{},risk,false,false,garage_route)
 if not in_run or not last_world_checkpoint_saved:
  profile.selected_class=old_class
  profile.checkpoint=old_checkpoint
  show_menu("Unable to save new expedition. Previous progress retained.")
  return false
 if first:
  tutorial_complete=true
  first_launch_complete=true
  save_controls()
 return true
func open_menu_archive() -> void:
 archive_from_hub=false
 show_archive()
func open_hub_archive() -> void:
 archive_from_hub=true
 show_archive()
func exit_archive() -> void:
 if archive_from_hub:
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
 var panel:=records_panel("FIELD ARCHIVE")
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
 scroll.custom_minimum_size=Vector2(panel.custom_minimum_size.x,minf(420,get_viewport().get_visible_rect().size.y*0.52))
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
 var old_pending:=profile.pending_xp
 var old_claims: Array[String]=profile.challenge_claims.duplicate()
 if not profile.claim_challenge(id,grant_profile_xp_reward):
  return false
 if not store.save_profile(profile):
  profile.xp=old_xp
  profile.pending_xp=old_pending
  profile.challenge_claims.assign(old_claims)
  return false
 return true
func show_challenges() -> void:
 clear_scene()
 in_run=false
 ended=false
 Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
 var panel:=make_ui()
 screen_backdrop(panel)
 var title:=Label.new()
 title.text=loc("FIELD CHALLENGES  /  XP %d")%profile.xp
 title.add_theme_font_size_override("font_size",26)
 panel.add_child(title)
 var scroll:=ScrollContainer.new()
 scroll.custom_minimum_size=Vector2(650,420)
 panel.add_child(scroll)
 var rows:=VBoxContainer.new()
 scroll.add_child(rows)
 for id in Challenges.DATA:
  var data: Array=Challenges.DATA[id]
  var count:=int(profile.challenge_progress.get(id,0))
  if Challenges.SECRET_REWARDS.has(id) and count<int(data[1]):
   continue
  var row:=HBoxContainer.new()
  rows.add_child(row)
  var label:=Label.new()
  label.custom_minimum_size.x=420
  label.text=loc("%s   %d/%d")%[loc(str(data[0])),count,data[1]]
  if Challenges.SECRET_REWARDS.has(id):
   label.text+="\n"+loc("Secret discovery: ")+loc(str(Classes.spec(Challenges.SECRET_REWARDS[id])[0]))
  row.add_child(label)
  var claim:=Button.new()
  claim.text=loc("CLAIM %d XP")%data[2] if not id in profile.challenge_claims else loc("CLAIMED")
  if Challenges.SECRET_REWARDS.has(id) and not id in profile.challenge_claims:
   claim.text+=loc(" + CLASS")
  claim.disabled=not can_save or id in profile.challenge_claims or count<int(data[1])
  row.add_child(claim)
  claim.pressed.connect(func():
   if claim_challenge(id):
    show_challenges.call_deferred()
   else:
    claim.text=loc("SAVE FAILED"))
 button(panel,"Back",show_menu)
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
func station(pos: Vector3,title: String,stage: int,art: String="") -> void:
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
 var model: String=art if not art.is_empty() else IOArt.STATIONS.get(stage,"")
 if model in ["cache","reserve"]:
  IOArt.fit_case(body,model,AABB(Vector3(-0.65,-0.7,-0.4),Vector3(1.30,1.4,0.8)))
  body.get_child(0).hide()
 elif model=="access_key":
  IOArt.replace_box(body,model)
  var visual:=body.get_node("InteractiveArt_access_key") as Node3D
  visual.position.y+=0.82
 elif not model.is_empty():
  IOArt.replace_box(body,model,PI if stage==-3 else 0.0)
func discard_checkpoint() -> bool:
 if in_run or not can_save:
  return false
 var old:=profile.checkpoint.duplicate(true)
 var waiting:=uncollected_combat_xp(old.get("combat_xp",{}))
 profile.pending_xp+=waiting
 profile.checkpoint={}
 if not store.save_profile(profile):
  profile.pending_xp-=waiting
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
 return write_run_checkpoint(Checkpoint.capture(self))

func write_run_checkpoint(snapshot: Dictionary) -> bool:
 var old:=profile.checkpoint
 var waiting:=0 if has_run_checkpoint else uncollected_combat_xp(old.get("combat_xp",{}))
 profile.pending_xp+=waiting
 profile.checkpoint=snapshot
 if not store.save_profile(profile):
  profile.pending_xp-=waiting
  profile.checkpoint=old
  return false
 has_run_checkpoint=true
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
  if node is Enemy and not node.dead and (sorting_awake or not sorting_group.has(node)):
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
 if not write_run_checkpoint(snapshot):
  status="Save failed; previous checkpoint retained"
  return false
 status="Safe-room checkpoint saved"
 return true
func save_and_exit() -> void:
 if save_safe_checkpoint():
  show_menu.call_deferred()
 else:
  if is_instance_valid(pause_overlay):
   var message:=Label.new()
   message.text=status
   pause_overlay.get_child(0).add_child(message)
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
func build_world(run: bool, requested_seed: int = -1, continuing: bool=false, restored: Dictionary={},requested_difficulty: String="standard",training: bool=false,guided: bool=false,garage_route: bool=false) -> void:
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
 var carry_rewards: Array[Dictionary]=[]
 if keep:
  carry_rewards=reward_snapshot()
 var event_count: int=int(restored.get("event_count",0)) if resuming else (layout.event_count if keep else 2)
 var catalog_version: int=int(restored.get("event_catalog",1)) if resuming else (event_catalog if keep else 2)
 var encounter_version: int=int(restored.get("boss_version",1)) if resuming else (boss_version if keep else 2)
 var chosen_geometry: int=int(restored.get("geometry_version",1)) if resuming else (geometry_version if keep else (SORTING_ROUTE_VERSION if garage_route else CURRENT_GEOMETRY_VERSION))
 var chosen_difficulty: String=restored.get("difficulty","standard") if resuming else (difficulty if keep else requested_difficulty)
 clear_scene()
 if not keep:
  combat_xp=restored.get("combat_xp",{}).duplicate(true)
  has_run_checkpoint=resuming
 combat_xp_retry=0.0
 difficulty=chosen_difficulty
 geometry_version=chosen_geometry
 event_catalog=catalog_version
 boss_version=encounter_version
 in_run=run
 practice_mode=training
 tutorial_active=guided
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
 if run and geometry_version>=GARAGE_ROUTE_VERSION and sector==1:
  e.background_color=Color(0.30,0.36,0.37)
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
 var grey := Color(0.36,0.40,0.39)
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
  run_state.reward_sink=drop_credits
  run_state.loot_sink=drop_loot
  run_state.reward_origin=Vector3.INF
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
  if sector==1:
   trade_art=TradeArt.new()
   world.add_child(trade_art)
   trade_art.arrange(layout)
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
   if is_instance_valid(trade_art):
    trade_art.dress_offer(pedestal,offset.z<0.0,geometry_version>=GARAGE_ROUTE_VERSION)
   pedestal.set_meta("stage",-10-i)
   stations.append(pedestal)
   pedestals.append(pedestal)
  station(shop_center+Vector3(4,0.7,4.0),"Reroll" if run_state.location_level>=3 else "Reroll / locked",-3)
  if is_instance_valid(trade_art):
   trade_art.dress_reroll(stations.back())
  refresh_shop()
  fortune=Fortune.new(run_state,seed_value+103)
  wheel=Wheel.new()
  if is_instance_valid(trade_art):
   wheel.industrial=true
   var facing:=Vector3(-0.45,0,1.0)
   for edge in layout.links:
    if 6 in [edge.x,edge.y]:
     var neighbor:=edge.y if edge.x==6 else edge.x
     facing+=(layout.center(neighbor)-layout.center(6)).normalized()
   wheel.face_angle=clampf(atan2(facing.x,maxf(facing.z,0.25)),-0.68,0.68)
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
  var supply_case: Node3D=stations.back()
  if run_state.location_level>=4:
   extra_cache=Cache.new()
   extra_cache.room_id=8
   extra_cache.cache_id="%d:8:extra"%sector
   extra_cache.reward="ammo"
   world.add_child(extra_cache)
   extra_cache.position=layout.center(8)+Vector3(0,0,-3)
   extra_cache.dress_case()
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
  var arrival_choice:=geometry_version>=GARAGE_ROUTE_VERSION and sector==2
  var card_center:=layout.center(0) if arrival_choice else choice_center
  for i in range(3):
   var stand:=Pedestal.new()
   world.add_child(stand)
   stand.position=card_center+(Vector3([-2.35,0.0,2.35][i],0,-0.65) if arrival_choice else Vector3([-4.5,-2.0,2.0][i],0,3.5))
   if arrival_choice:
    TradeArt.present_drum(stand)
    stand.hover_height=1.55
   stand.set_meta("stage",-20-i)
   stations.append(stand)
   choice_pedestals.append(stand)
  station(card_center+Vector3(4.3,0.7,0.0) if arrival_choice else choice_center+Vector3(-3,0.7,-3),"Decline card group",-23)
  if arrival_choice:
   route_choice_line=Node3D.new()
   world.add_child(route_choice_line)
   route_choice_line.position=card_center
   RouteArt.line(route_choice_line,Vector3(-2.35,0,-0.65),Vector3(2.35,0,-0.65),RouteArt.BLUE)
   RouteArt.plaque(route_choice_line,loc("Choose one"),Vector3(0,2.52,-0.58),2.65)
   RouteArt.lift(world,card_center+Vector3(0,0,4.50),loc(SECTOR_NAMES[1]),PI)
   if not resuming:
    player.position=card_center+Vector3(0,0.10,5.55)
    open_arrival_lift(card_center)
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
  station(layout.center(4)+Vector3(3,0.7,-3.0),"Next sector" if sector<SECTORS else "Evacuation",-2,"sector" if sector<SECTORS else "evac")
  if is_instance_valid(sector_approach_art):
   var exit_center:=layout.center(4)
   sector_approach_art.dress_transfer(stations.back(),(layout.center(3)-exit_center).normalized(),exit_center,layout.module(4).half,geometry_version<GARAGE_ROUTE_VERSION)
   if geometry_version>=GARAGE_ROUTE_VERSION:
    var lift_target: Vector3=stations.back().position
    RouteArt.lift(world,Vector3(lift_target.x,0,lift_target.z-1.15),loc(SECTOR_NAMES[1]))
  cleanse_index=0
  room_enemies={1:2,2:3,3:1}
  remaining=6
  visited[0]=true
  current_room=0
  if not world_save.is_empty():
   SectorSnapshot.restore(self,world_save)
   if is_instance_valid(trade_art):
    trade_art.sync(shop,hp>=max_hp,true)
  if has_sorting_module() and not cleared.has(2):
   spawn_floor_enemies(2,true)
  update_first_arena_signs()
  restore_route_gate()
  refresh_sector_approach()
  IOArt.show_open(supply_case,supply_used)
  if resuming:
   for reward in restored.get("pickups",[]):
    spawn_reward_pickup(reward.kind,reward.amount,reward.position,reward.get("heal",0),reward.get("item",""),reward.get("token",""))
  elif keep:
   var credits_waiting:=0
   var ammo_waiting:=0
   var healing_waiting:=0
   for reward in carry_rewards:
    if reward.kind=="cr":
     credits_waiting+=int(reward.amount)
    elif reward.kind=="supplies":
     ammo_waiting+=int(reward.amount)
     healing_waiting+=int(reward.heal)
    else:
     spawn_reward_pickup(reward.kind,reward.amount,layout.center(0)+Vector3(0,0.38,0),0,reward.item,reward.token)
   spawn_reward_pickup("cr",credits_waiting,layout.center(0)+Vector3(-1.8,0.38,0))
   spawn_reward_pickup("supplies",ammo_waiting,layout.center(0)+Vector3(1.8,0.38,0),healing_waiting)
  for id: Vector3i in combat_xp:
   var reward: Dictionary=combat_xp[id]
   if not reward.collected:
    spawn_combat_xp(id,reward.position if id.x==sector else layout.center(0)+Vector3(0,0.83,0))
  apply_effects()
  var sector_name: String=SECTOR_NAMES[sector-1]
  if resuming:
   set_status_message("Expedition resumed · %s",[sector_name])
  elif save_sector_checkpoint():
   last_world_checkpoint_saved=true
   set_status_message("Entered sector · %s" if keep else "Expedition started · %s",[sector_name])
  else:
   status="CHECKPOINT SAVE FAILED"
 elif tutorial_active:
  build_tutorial_route()
 elif practice_mode:
  build_practice_room()
 else:
  SurfaceArt.archive_corner(box_at(Vector3(0,-0.25,0),Vector3(24,0.5,24),grey),"floor")
  SurfaceArt.archive_corner(box_at(Vector3(0,2,-12),Vector3(24,4,0.5),grey),"wall")
  surface_box(Vector3(0,2,12),Vector3(24,4,0.5),grey,"garage","wall")
  wall(Vector3.ZERO,Vector2i(-1,0),true,Vector2(12,12),4.0,RouteArt.CONCRETE,"garage")
  surface_box(Vector3(-22.5,-0.25,0),Vector3(21,0.5,24),grey,"garage","floor")
  for z in [-12.0,12.0]:
   surface_box(Vector3(-22.5,2,z),Vector3(21,4,0.4),RouteArt.CONCRETE,"garage","wall")
  surface_box(Vector3(-33,2,0),Vector3(0.4,4,24),RouteArt.CONCRETE,"garage","wall")
  surface_box(Vector3(-22.5,4.25,0),Vector3(21,0.5,24),RouteArt.STEEL,"garage","ceiling")
  SurfaceArt.archive_corner(box_at(Vector3(0,4.25,0),Vector3(24,0.5,24),RouteArt.STEEL),"ceiling")
  RouteArt.jamb(world,Vector3(-11.78,0,0),PI*0.5,loc("XP workshop"))
  RouteArt.line(world,Vector3(-0.7,0,2.7),Vector3(-11.2,0,0),RouteArt.AMBER)
  for x in [-28.0,-20.0,-14.0]:
   RouteArt.lamp(world,Vector3(x,3.70,0),true)
  for z in [2.0,-3.5,-8.3]:
   RouteArt.lamp(world,Vector3(0,3.70,z),false)
  RouteArt.jamb(world,Vector3(0,0.0,-2.15),0.0,loc("Agent hall"))
  RouteArt.line(world,Vector3(0.75,0,-2.1),Vector3(6.65,0,-0.5),RouteArt.BLUE)
  RouteArt.jamb(world,Vector3(0,0.0,-7.43),0.0,loc("Expedition airlock"))
  RouteArt.line(world,Vector3(0.75,0,2.7),Vector3(0.75,0,-7.2),RouteArt.BLUE)
  SurfaceArt.archive_corner(box_at(Vector3(12,2,0),Vector3(0.5,4,24),grey),"wall")
  garage_return_art=GarageReturnArt.new()
  world.add_child(garage_return_art)
  for i in range(4):
   var x := -29.5+i*5.0
   station(Vector3(x,0.7,-8),"Research %d" % (i+1),i)
   box_at(Vector3(x-2.2,1.5,-8),Vector3(0.3,3,5),grey)
   box_at(Vector3(x+2.2,1.5,-8),Vector3(0.3,3,5),grey)
   gates[i] = box_at(Vector3(x,1.5,-5.7),Vector3(4.0,3,0.3),Color(0.44,0.49,0.46))
   garage_return_art.dress_gate(gates[i],i)
   if i==0:
    garage_return_art.dress_first_station(stations.back())
   CoreAssetArt.workshop(stations.back(),false)
   update_gate(i)
  for i in range(Catalog.RESEARCH.size()):
   var x: float=-30.0+i*4.2
   station(Vector3(x,0.7,9.3),str(Catalog.RESEARCH_NAMES[i])+" research",100+i)
   box_at(Vector3(x-2.1,1.5,9.3),Vector3(0.25,3,4.5),grey)
   box_at(Vector3(x+2.1,1.5,9.3),Vector3(0.25,3,4.5),grey)
   card_gates[i]=box_at(Vector3(x,1.5,7.0),Vector3(3.9,3,0.3),Color(0.32,0.42,0.44))
   var sign:=Label3D.new()
   sign.position=Vector3(x,3.55,6.8)
   sign.rotation.y=PI
   sign.font_size=28
   sign.pixel_size=0.005
   world.add_child(sign)
   card_gate_labels[i]=sign
   CoreAssetArt.workshop(stations.back(),true)
   IOArt.replace_box(card_gates[i],"pressure_door",PI,IOArt.LEAF,true)
   update_card_gate(i,false)
  station(Vector3(-7,0.7,4.5),"Economy research",105)
  station(Vector3(7,0.7,4.5),"Location research",106)
  station(Vector3(0,0.7,-8.2),"Expedition airlock",-1)
  garage_return_art.build(stations.back())
  station(Vector3(7,0.7,1),"Character terminal",-8)
  RouteArt.plaque(world,loc("Agent selection"),Vector3(7,2.51,0.60),2.70)
  station(Vector3(-7,0.7,1),"Grenade research",-9)
  station(Vector3(8,0.7,-7.1),"Field archive",107)
  var archive: Node3D=stations.back()
  IOArt.mount(archive,"ArchiveCRT",AABB(Vector3(-0.29,0.55,-0.34),Vector3(0.58,0.34,0.40)))
  station(Vector3(0,0.7,5.5),"Training range",108)
  spawn_reward_pickup("xp",profile.pending_xp,GarageReturnArt.CLAIM_POINT)
  refresh_garage_return()
  class_index=Classes.IDS.find(profile.selected_class)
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
 prompt.mouse_filter=Control.MOUSE_FILTER_IGNORE
 ui.add_child(prompt)
 crosshair=HitReticle.new()
 ui.add_child(crosshair)
 if run:
  run_notice=Label.new()
  run_notice.mouse_filter=Control.MOUSE_FILTER_IGNORE
  run_notice.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
  run_notice.modulate=Color(0.98,0.81,0.55)
  run_notice.add_theme_constant_override("outline_size",4)
  ui.add_child(run_notice)
  heading.resized.connect(place_run_notice)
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
 apply_hud_layout()
 Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
func open_tutorial() -> void:
 if in_run: return
 build_world(false,-1,false,{},"standard",true,true)
func build_tutorial_route() -> void:
 var steel:=Color(0.28,0.36,0.39)
 player.position=Vector3(COURSE_X,0.1,5.5)
 tutorial_origin=player.position
 shot_rng.seed=19271
 practice_ids.append("p9")
 surface_box(Vector3(COURSE_X,-0.25,-30),Vector3(6.8,0.5,73),steel,"a04","floor")
 surface_box(Vector3(COURSE_X,3.8,-30),Vector3(6.8,0.3,73),steel,"a04","ceiling")
 for side in [-1,1]:
  surface_box(Vector3(COURSE_X+side*3.4,1.9,-30),Vector3(0.3,3.8,73),steel,"a04","wall")
  surface_box(Vector3(COURSE_X+side*1.55,1.9,-8.25),Vector3(0.25,3.8,29.5),steel,"a04","wall")
 for z in [6.5,-66.5]:
  surface_box(Vector3(COURSE_X,1.9,z),Vector3(6.8,3.8,0.3),steel,"a04","wall")
 for z in [-23.0,-35.0,-45.0,-55.0,-58.0]:
  var center:=Vector3(COURSE_X,0,z)
  wall(center,Vector2i(0,-1),true,Vector2(3.4,0),3.8,steel,"a04")
  tutorial_gates.append(box_at(center+Vector3.UP*1.5,Vector3(3.4,3.0,0.3),Color(0.65,0.43,0.18) if z==TUTORIAL_AIRLOCK.z else Color(0.29,0.59,0.58)))
 for i in [3,4]:
  IOArt.replace_box(tutorial_gates[i],"pressure_door",0.0,IOArt.LEAF,true)
 tutorial_airlock=tutorial_gates.back()
 build_practice_course()
 add_practice_target(Vector3(COURSE_X+1.5,0,-31))
 practice_targets[0].label.hide()
 dress_tutorial_gate(tutorial_gates[0],false)
 dress_tutorial_gate(tutorial_gates[1],false)
 var range_art:=TutorialRouteArt.new()
 range_art.name="ShootingRangeArt"
 world.add_child(range_art)
 range_art.position=Vector3(COURSE_X,0,-29)
 range_art.shooting_range()
 station(Vector3(COURSE_X+1.7,0.7,-39),"",111)
 dress_tutorial_supply_room(stations.back(),tutorial_gates[2])
 var research_art:=TutorialRouteArt.new()
 research_art.name="ResearchEntryArt"
 world.add_child(research_art)
 research_art.position=Vector3(COURSE_X,0,-47.6)
 research_art.research_entry()
 build_tutorial_shop()
 research_art.finish_research_console(stations.back())
 station(Vector3(COURSE_X,0.7,-64),"",109,"evac")

func dress_tutorial_gate(gate: StaticBody3D,supply: bool) -> Node3D:
 var gate_art:=SupplyGate.instantiate() as Node3D
 world.add_child(gate_art)
 gate_art.position=gate.position
 # Only the leaf follows the existing moving physics body.
 var leaf: Node3D=gate_art.get_node("Leaf")
 if not supply:
  gate_art.get_node("Frame/SERVICE PASSAGE").hide()
  leaf.get_node("A-04").hide()
 leaf.reparent(gate,false)
 (gate.get_child(0) as MeshInstance3D).hide()
 return gate_art

func dress_tutorial_supply_room(terminal: StaticBody3D,gate: StaticBody3D) -> void:
 var room:=SupplyRoomArt.instantiate() as Node3D
 world.add_child(room)
 room.position=Vector3(COURSE_X,0,-40)
 var gate_art:=dress_tutorial_gate(gate,true)
 (terminal.get_child(0) as MeshInstance3D).hide()
 terminal.add_child(SupplyTerminal.instantiate())
 tutorial_refill_label=terminal.get_child(2) as Label3D
 tutorial_refill_label.text=loc("Ammunition")
 tutorial_refill_label.modulate=Color(1.0,0.87,0.59)
 tutorial_supply_exit=Label3D.new()
 tutorial_supply_exit.text=loc("Research")
 tutorial_supply_exit.font_size=42
 tutorial_supply_exit.pixel_size=0.005
 tutorial_supply_exit.modulate=Color(0.61,1.0,0.92)
 gate_art.add_child(tutorial_supply_exit)
 tutorial_supply_exit.position=Vector3(0,1.85,0.32)
 tutorial_supply_exit.hide()

func tutorial_key(action: String) -> String:
 return binding_label(int(control_keys.get(action,DEFAULT_KEYS.get(action,KEY_NONE))))
func tutorial_hint() -> String:
 match tutorial_step:
  0: return loc("%s — walk to the green line")%tutorial_key("forward")
  1:
   match course_step:
    0: return loc("%s — walk to the green line")%tutorial_key("forward")
    1: return loc("%s — jump over the orange hurdle")%tutorial_key("jump")
    2: return loc("%s — crouch under the low beam")%tutorial_key("crouch")
    _: return loc("%s — cross the ramp and reach the green line")%tutorial_key("forward")
  2:
   if weapon.magazine==0:
    return loc("%s — reload to try again")%tutorial_key("reload")
   return loc("%s — hit the target between the orange bars")%loc(tutorial_key("fire"))
  3: return loc("%s — reload after hitting the target")%tutorial_key("reload")
  4: return loc("%s — turn on the flashlight")%tutorial_key("flashlight")
  5: return loc("%s — refill at the right-hand console in the next room")%tutorial_key("interact")
  6: return loc("%s — buy Calibration at the gold pedestal (45 CR)")%tutorial_key("interact")
  7: return loc("%s — research the blueprint past the open gate")%tutorial_key("interact")
  8: return loc("%s — equip Compact SMG at the blue pedestal (80 CR)")%tutorial_key("interact")
  9: return loc("%s — walk through the airlock")%tutorial_key("forward") if tutorial_airlock_open else loc("Open the training airlock with %s")%tutorial_key("interact")
 return loc("%s — use the exit console to prepare your first expedition")%tutorial_key("interact")
func update_tutorial() -> void:
 match tutorial_step:
  0:
   if course_step>=1: tutorial_step=1
  1:
   if course_step==5:
    tutorial_step=2
    open_training_gate(0)
  2:
   if shots_hit>0: tutorial_step=3
  3:
   if tutorial_reloads>0 and weapon.reload_left<=0.0:
    tutorial_step=4
    if player.flashlight_enabled: player.toggle_flashlight()
  4:
   if player.flashlight_enabled:
    tutorial_step=5
    open_training_gate(1)
  9:
   if tutorial_airlock_open and player.is_on_floor() and player.position.z<TUTORIAL_AIRLOCK.z-1:
    tutorial_step=TUTORIAL_TOTAL
func open_training_gate(index: int) -> void:
 tutorial_gates[index].position.y=5.5
func open_tutorial_airlock() -> bool:
 if not tutorial_active or tutorial_step!=9 or tutorial_airlock_open or not is_instance_valid(tutorial_airlock):
  return false
 tutorial_airlock_open=true
 open_training_gate(4)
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
  pedestal.position=Vector3(COURSE_X-1.6,0,-42.0 if i==0 else -52.0)
  tutorial_pedestals.append(pedestal)
 station(Vector3(COURSE_X+1.7,0.7,-49),"",112,"research")
 update_tutorial_shop()
func update_tutorial_shop() -> void:
 for i in range(tutorial_pedestals.size()):
  var offer: Dictionary=tutorial_shop.offers[i]
  var active:=tutorial_step==(6 if i==0 else 8)
  tutorial_pedestals[i].present(loc("Calibration") if active and i==0 else "",offer.kind if active else "empty")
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
  open_training_gate(2)
  tutorial_supply_exit.show()
  status="Calibration purchased — training weapon damage increased"
 else:
  if tutorial_run.weapon not in practice_ids:
   practice_ids.append(tutorial_run.weapon)
  practice_reset(tutorial_run.weapon)
  tutorial_step=9
  open_training_gate(3)
  status="Blueprint equipped — proceed to the training airlock"
 update_tutorial_shop()
 return true
func open_practice() -> void:
 if in_run: return
 build_world(false,-1,false,{},"standard",true)

func build_practice_room() -> void:
 var concrete:=Color(0.32,0.39,0.40)
 surface_box(Vector3(0,-0.25,-6),Vector3(18,0.5,36),concrete,"archive","floor")
 surface_box(Vector3(0,2.5,-24),Vector3(18,5,0.4),concrete,"archive","wall")
 surface_box(Vector3(0,2.5,12),Vector3(18,5,0.4),concrete,"archive","wall")
 for side in [-1,1]:
  surface_box(Vector3(9*side,2.5,-6),Vector3(0.4,5,36),concrete,"archive","wall")
 for id in Weapon.DATA:
  if id=="p9" or id in profile.unlocked:
   practice_ids.append(id)
 weapon=Weapon.new()
 shot_rng.seed=19271
 for p in [Vector3(0,0,-6),Vector3(-3,0,-12),Vector3(3,0,-18)]:
  add_practice_target(p)
 station(Vector3(-3,0.7,2),"T / E: Weapon selection",110,"training")
 station(Vector3(3,0.7,2),"Reset ammunition / metrics",111,"ammo")
 station(Vector3(0,0.7,7),"Return to main menu",109,"evac")
 build_practice_course()
 build_vertical_training()
 status="Practice only: no XP, discoveries or run progress"

func add_practice_target(p: Vector3) -> void:
 var dummy:=Enemy.new()
 dummy.hp=1000000
 dummy.objective_name="TRAINING TARGET"
 world.add_child(dummy)
 dummy.position=p
 dummy.set_physics_process(false)
 dummy.label.text=loc("TRAINING TARGET / %.0f m")%player.position.distance_to(p)
 dummy.damaged.connect(practice_hit.bind(dummy))
 practice_targets.append(dummy)

func stair_flight(start: Vector3,count: int,rise: float,tread: float,width: float,color: Color,z_direction: float=-1.0) -> Array[StaticBody3D]:
 var steps: Array[StaticBody3D]=[]
 for i in range(count):
  var h:=float(i+1)*rise
  var body:=box_at(start+Vector3(0,h*0.5,(float(i)+0.5)*tread*z_direction),Vector3(width,h,tread),color.lightened(0.06 if i%2==0 else 0.0))
  body.set_meta("walk_step",true)
  steps.append(body)
 return steps
func build_vertical_training() -> void:
 var steel:=Color(0.39,0.44,0.46)
 practice_steps=stair_flight(Vector3(-6.8,0,8.5),5,0.2,0.55,2.6,steel)
 box_at(Vector3(-6.8,0.5,4.85),Vector3(2.6,1.0,1.8),steel)
 course_sign(Vector3(-6.8,2.5,7.2),"STAIRS / WALK WITHOUT JUMPING")
 # West lane, physically separated from target lanes.
 box_at(Vector3(-4.95,1.35,-10.5),Vector3(0.25,2.7,23),steel)
 box_at(Vector3(-6.8,1.2,-6.5),Vector3(2.8,2.4,3.0),steel)
 practice_ladder=Ladder.new()
 practice_ladder.position=Vector3(-6.8,0,-5.0)
 world.add_child(practice_ladder)
 course_sign(Vector3(-6.8,3.6,-5.0),"E / W S / SPACE: LADDER")
 # Walkable landing and a shuttle at ground level beyond the ladder.
 box_at(Vector3(-6.8,1.1,-9),Vector3(2.8,2.2,2),steel)
 course_sign(Vector3(-6.8,3.4,-9.5),"Drop to shuttle / jump aboard")
 practice_platform=TrainingPlatform.new()
 practice_platform.position=Vector3(-6.8,0.15,-13.0)
 practice_platform.travel=Vector3(0,0,-7)
 world.add_child(practice_platform)
 course_sign(Vector3(-6.8,2.4,-15.5),"MOVING PLATFORM / SHUTTLE")

func course_sign(pos: Vector3,caption: String) -> void:
 if tutorial_active: return
 var sign:=Label3D.new()
 sign.text=caption
 sign.billboard=BaseMaterial3D.BILLBOARD_ENABLED
 sign.font_size=32
 sign.pixel_size=0.005
 world.add_child(sign)
 sign.position=pos

func course_marker(z: float,caption: String) -> void:
 box_at(Vector3(COURSE_X,0.012,z),Vector3(2.6,0.024,0.18),Color(0.55,0.72,0.39))
 course_sign(Vector3(COURSE_X,2.4,z),caption)

func build_practice_course() -> void:
 var metal:=Color(0.42,0.48,0.46)
 var safety:=Color(0.65,0.43,0.18)
 # Separate movement lane from the shooting lanes; enter from the south.
 if not tutorial_active:
  box_at(Vector3(4.95,1.35,-10.5),Vector3(0.25,2.7,23),metal)
 course_marker(3.0,"MOVEMENT / START")
 box_at(Vector3(COURSE_X,0.18,-1),Vector3(2.8,0.36,0.6),safety)
 course_sign(Vector3(COURSE_X,2.4,-1),"SPACE / JUMP")
 for side in [-1,1]:
  box_at(Vector3(COURSE_X+side*1.35,0.675,-5),Vector3(0.24,1.35,3.0),metal)
 box_at(Vector3(COURSE_X,1.48,-5),Vector3(2.9,0.26,3.0),metal)
 course_sign(Vector3(COURSE_X,2.4,-4),"CTRL / CROUCH")
 var ascent:=box_at(Vector3(COURSE_X,0.50,-11.5),Vector3(2.8,0.22,sqrt(17.44)),metal)
 ascent.rotation.x=atan2(1.2,4.0)
 box_at(Vector3(COURSE_X,0.6,-15),Vector3(2.8,1.2,3.0),metal)
 course_sign(Vector3(COURSE_X,3.2,-14.5),"RAMP / HIGH PLATFORM")
 var descent:=box_at(Vector3(COURSE_X,0.50,-18),Vector3(2.8,0.22,sqrt(10.44)),metal)
 descent.rotation.x=-atan2(1.2,3.0)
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

func tick_practice(delta: float) -> void:
 weapon.tick(delta)
 update_practice_course(delta)
 if shots_fired>0: practice_elapsed+=delta
 if fire_blocked and not Input.is_action_pressed("fire"): fire_blocked=false
 if Input.is_action_just_pressed("reload"):
  if tutorial_active and tutorial_step in [2,3] and weapon.reserve==0:
   weapon.reserve=int(weapon.spec()[4])
  var before_reload: float=weapon.reload_left
  weapon.reload()
  if tutorial_active and tutorial_step==3 and before_reload<=0 and weapon.reload_left>0:
   tutorial_reloads+=1
 var spec: Array=weapon.spec()
 var wants_fire:=Input.is_action_pressed("fire") if bool(spec[6]) else Input.is_action_just_pressed("fire")
 if wants_fire and not fire_blocked and (not tutorial_active or tutorial_step==2): practice_fire()
 weapon_view.update(delta,player.aiming,weapon.reload_left>0 or weapon.equip_left>0)
 if tutorial_active:
  tick_tutorial()
  return
 heading.text=loc("TRAINING / NO PROGRESSION\n%s | %d / %d %s | %s\nShots %d | Hits %d | Damage %d | Avg DPS %.1f\n%s fire / %s aim / %s reload / %s stations\n%s")%[spec[0],weapon.magazine,weapon.reserve,weapon.ammo_type(),loc(weapon.state_name()),shots_fired,shots_hit,practice_damage,practice_damage/maxf(0.1,practice_elapsed),tutorial_key("fire"),tutorial_key("aim"),tutorial_key("reload"),tutorial_key("interact"),loc(status)]
 heading.text+=loc("\nMovement: %s | %.2fs | Best %s")%[loc(COURSE_NAMES[course_step]),course_time,("%.2fs"%course_best if course_best>0 else "—")]
 prompt.text=""
 prompt.size.y=0
 prompt.position.y=get_viewport().get_visible_rect().size.y*0.55
 if is_instance_valid(player.ladder):
  prompt.text=loc("%s / %s climb | %s / %s detach")%[tutorial_key("forward"),tutorial_key("back"),tutorial_key("interact"),tutorial_key("jump")]
  return
 if player.nearby_ladder()!=null:
  prompt.text=tutorial_key("interact")+": "+loc("Mount ladder")
  return
 var hit:=ray(2.5)
 if hit.is_empty(): return
 if not hit.collider in stations: return
 var stage: int=hit.collider.get_meta("stage")
 match stage:
  109:
   prompt.text=tutorial_key("interact")+": "+loc("Return to main menu")
   if Input.is_action_just_pressed("interact"): show_menu.call_deferred()
  110:
   var next: String=practice_ids[posmod(practice_ids.find(weapon.id)+1,practice_ids.size())]
   prompt.text=tutorial_key("interact")+" / "+tutorial_key("cycle")+": "+loc("Next researched blueprint — %s")%str(Weapon.DATA[next][0])
   if Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("cycle"):
    if not practice_reset(next): status="Wait for projectile to settle"
  111:
   prompt.text=tutorial_key("interact")+": "+loc("Refill ammunition and clear metrics")
   if Input.is_action_just_pressed("interact"):
    if not practice_reset(weapon.id): status="Wait for projectile to settle"

func tick_tutorial() -> void:
 update_tutorial()
 prompt.text=""
 handle_tutorial_interaction()
 heading.text=loc("Guided training %d/%d")%[mini(tutorial_step+1,TUTORIAL_TOTAL),TUTORIAL_TOTAL]+"\n"+tutorial_hint()

func handle_tutorial_interaction() -> void:
 var pressed:=Input.is_action_just_pressed("interact")
 if not pressed and tutorial_step not in [5,6,7]:
  return
 var target: Variant=ray(2.5).get("collider")
 if target==tutorial_airlock:
  if pressed: open_tutorial_airlock()
 elif target is Pedestal and target in tutorial_pedestals:
  var index:=tutorial_pedestals.find(target)
  if tutorial_step==6 and index==0:
   prompt.text=tutorial_key("interact")+": "+loc("Buy Calibration")
  if pressed and tutorial_purchase(index):
   prompt.text=""
 elif target in stations:
  match target.get_meta("stage"):
   111:
    if tutorial_step==5:
     prompt.text=tutorial_key("interact")+": "+loc("Refill ammunition")
     if pressed and practice_reset(weapon.id):
      tutorial_step=6
      tutorial_refill_label.hide()
      update_tutorial_shop()
      prompt.text=""
   112:
    if tutorial_step==7:
     prompt.text=tutorial_key("interact")+": "+loc("Research blueprint")
     if pressed and tutorial_research():
      prompt.text=""
   109:
    if pressed and tutorial_step==TUTORIAL_TOTAL: finish_guided_training.call_deferred()

func surface_box(pos: Vector3,size: Vector3,color: Color,profile: String,role: String) -> StaticBody3D:
 var body:=box_at(pos,size,color)
 if not profile.is_empty():
  SurfaceArt.paint(body,profile,role)
 return body

func wall(center: Vector3,direction: Vector2i,opening: bool,half: Vector2,height: float,color: Color,profile: String="") -> void:
 var normal:=Vector3(direction.x,0,direction.y)
 var tangent:=Vector3(-direction.y,0,direction.x)
 var base:=center+normal*(half.x if direction.x!=0 else half.y)+Vector3.UP*height*0.5
 var length:=2.0*(half.y if direction.x!=0 else half.x)+0.4
 if not opening:
  surface_box(base,Vector3(0.4,height,length) if direction.x!=0 else Vector3(length,height,0.4),color,profile,"wall")
 else:
  var segment: float=(length-3.4)/2.0
  var size:=Vector3(0.4,height,segment) if direction.x!=0 else Vector3(segment,height,0.4)
  for sign_value in [-1,1]:
   surface_box(base+tangent*float(sign_value)*(1.7+segment/2.0),size,color,profile,"wall")
  var header_height:=height-3.0
  var header:=Vector3(0.4,header_height,3.4) if direction.x!=0 else Vector3(3.4,header_height,0.4)
  surface_box(center+normal*(half.x if direction.x!=0 else half.y)+Vector3.UP*(3.0+header_height*0.5),header,color,profile,"wall")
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
func update_first_arena_signs() -> void:
 if is_instance_valid(first_arena_art):
  first_arena_art.update_signs(loc("Transit").to_upper(),loc("Supplies").to_upper(),loc("Ammunition").to_upper())
  update_first_arena_state()

func update_first_arena_state() -> void:
 if is_instance_valid(first_arena_art):
  var done:=cleared.has(1)
  first_arena_art.update_state(done,loc("Clear" if done else "Danger").to_upper())

func refresh_sector_approach() -> void:
 if not is_instance_valid(sector_approach_art):
  return
 var ready:=cleared.has(1) and cleared.has(2)
 var exit_ready:=cleared.has(3)
 var cleared_count:=int(cleared.has(1))+int(cleared.has(2))
 var boss_status:=loc("Access clear") if ready else loc("Combat interlock\n%d / 2 rooms clear")%cleared_count
 var exit_status:=loc("Transfer ready") if exit_ready else loc("Guardian interlock")
 var exit_color:=SectorApproachArt.GREEN if exit_ready else SectorApproachArt.AMBER
 if has_manual_guardian_exit():
  exit_status=guardian_interlock_status()
  if not exit_ready and is_instance_valid(boss_encounter):
   var rules: BossRules=boss_encounter.boss.boss_rules
   if rules.objectives>0:
    exit_color=Color(0.23,0.68,0.94)
 sector_approach_art.show_gates(ready,exit_ready,boss_status,exit_status,loc("Containment"),loc("Sector 02 transfer"),exit_color,has_manual_guardian_exit())

func has_manual_guardian_exit() -> bool:
 return sector==1 and geometry_version>=GARAGE_ROUTE_VERSION and boss_version>=2

func guardian_interlock_status() -> String:
 if cleared.has(3):
  return loc("Transfer ready") if guardian_exit_open else loc("%s: Open transfer shutter")%tutorial_key("interact")
 if not is_instance_valid(boss_encounter):
  return loc("Guardian interlock")
 var rules: BossRules=boss_encounter.boss.boss_rules
 if rules.objectives>0:
  return loc("Shield active · %d targets left")%rules.objectives
 if rules.phase==3:
  return loc("Core exposed · attack")
 if rules.phase==2:
  return loc("Shield down · attack")
 return loc("Guardian interlock")

func open_guardian_exit() -> void:
 if guardian_exit_open or not cleared.has(3) or not is_instance_valid(exit_gate):
  return
 guardian_exit_open=true
 exit_gate.set_deferred("position",Vector3(exit_gate.position.x,5.6,exit_gate.position.z))
 refresh_sector_approach()

func build_floor() -> void:
 if sector==1:
  sector_approach_art=SectorApproachArt.new()
  sector_approach_art.name="SectorApproach"
  world.add_child(sector_approach_art)
 for i in range(layout.rooms.size()):
  var center := layout.center(i)
  var kind: String=layout.rooms[i].kind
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
  var authored:=sector==1 and geometry_version>=GARAGE_ROUTE_VERSION and i in [1,2]
  var first_arena:=sector==1 and i==1
  var mid_arena:=sector==1 and i==2
  var intake:=sector==2 and geometry_version>=3 and i==1
  var intake_start:=sector==2 and geometry_version>=3 and i==0
  if first_arena:
   color=Color(0.27,0.31,0.29)
   wall_color=Color(0.39,0.43,0.39)
  if mid_arena:
   color=Color(0.30,0.33,0.31)
   wall_color=Color(0.34,0.40,0.42)
  if intake or intake_start:
   color=Color(0.35,0.36,0.32)
   wall_color=IntakeArt.WALL
  var outdoors: bool=(authored and i==1) or (geometry_version>=3 and sector==3 and kind in ["combat","boss","explore","event"])
  var profile:=SurfaceArt.room_profile(sector,kind,i,outdoors)
  var wall_finish:=SurfaceArt.wall_profile(profile,sector,i,layout.seed_value,layout.rooms[i].variant)
  surface_box(center+Vector3(0,-0.25,0),Vector3(half.x*2+0.4,0.5,half.y*2+0.4),color,profile,"floor")
  if not outdoors:
   surface_box(center+Vector3.UP*(height+0.15),Vector3(half.x*2+0.4,0.3,half.y*2+0.4),wall_color,profile,"ceiling")
  var lamp := OmniLight3D.new()
  lamp.omni_range=13.0
  lamp.light_energy=0.62 if intake or intake_start else (0.72 if first_arena or mid_arena else 1.1)
  lamp.light_color=[Color(0.89,0.95,1.0),Color(1.0,0.82,0.62),Color(0.83,0.79,1.0)][sector-1]
  world.add_child(lamp)
  lamp.position=center+Vector3.UP*(height-0.5)
  if first_arena:
   first_arena_art=FirstArenaArt.new()
   first_arena_art.name="ExtractionRoomArt"
   world.add_child(first_arena_art)
   first_arena_art.position=center
   if not authored:
    first_arena_art.build(half,height)
   first_arena_art.passage((layout.center(2)-center).normalized(),half,false)
   if layout.connected(1,5):
    first_arena_art.passage((layout.center(5)-center).normalized(),half,true)
  if mid_arena and not authored:
   var incoming: Vector3=(layout.center(1)-center).normalized()
   var outgoing: Vector3=(layout.center(3)-center).normalized()
   var axis: float=Modules.vertical_route(layout.rooms[i].variant,sector).x if geometry_version>=10 else 0.0
   sector_approach_art.dress_approach(center,half,height,incoming,outgoing,axis)
  var obstacles: Array=[]
  if authored:
   build_loading_module(i,center,half,obstacles)
  if intake or intake_start:
   var dressing:=IntakeArt.new()
   dressing.name="DistributionBay" if intake else "MaintenanceArrival"
   world.add_child(dressing)
   dressing.position=center
   if intake:
    dressing.chamber(half,height,(layout.center(0)-center).normalized())
    var screen:=box_at(center+IntakeArt.SCREEN_POSITION,IntakeArt.SCREEN_SIZE,IntakeArt.DARK)
    screen.set_meta("module_structure",i)
    var position:=Vector2(IntakeArt.SCREEN_POSITION.x,IntakeArt.SCREEN_POSITION.z)
    var footprint:=Vector2(IntakeArt.SCREEN_SIZE.x,IntakeArt.SCREEN_SIZE.z)
    obstacles.append(Rect2(position-footprint*0.5,footprint))
   else:
    var toward: Vector3=(layout.center(1)-center).normalized()
    var reach:=half.x if absf(toward.x)>0.5 else half.y
    var corridor: Dictionary=Modules.corridor(center,layout.center(1),half,layout.module(1).half)
    dressing.portal(toward*(reach-0.11),toward,corridor.length)
    dressing.floor_track(toward*2.4,toward*(reach-0.15),IntakeArt.ZINC,0.11)
  var existing_props:=[] if authored else Modules.architecture(kind,layout.rooms[i].variant,sector,geometry_version)
  for prop in existing_props:
   var architecture_body:=box_at(center+prop.position,prop.size,prop.color)
   architecture_body.set_meta("module_structure",i)
   if float(prop.position.y)-float(prop.size.y)*0.5<1.8:
    var footprint:=Vector2(prop.size.x,prop.size.z)
    obstacles.append(Rect2(Vector2(prop.position.x,prop.position.z)-footprint*0.5,footprint))
  if kind=="combat":
   var existing_cover:=[] if authored else Modules.cover(layout.rooms[i].variant,sector,geometry_version)
   for spec in existing_cover:
    var p: Vector3=spec.position
    var size: Vector3=spec.size
    var footprint:=Vector2(size.x,size.z)
    obstacles.append(Rect2(Vector2(p.x,p.z)-footprint*0.5,footprint))
    if spec.form=="trunk":
     tree_trunk(center+p,size,spec.color)
    else:
     var cover_body:=box_at(center+p,size,spec.color)
     if first_arena or mid_arena:
      FirstArenaArt.dress_cover(cover_body,size)
   if geometry_version>=3 and sector==2:
    var zone:=ElectricalZone.new()
    zone.recessed_grate=intake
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
    obstacles.append(Rect2(Vector2(p.x,p.z)-footprint*0.5,footprint))
    box_at(center+p,Vector3(footprint.x,p.y*2,footprint.y),[Color(0.35,0.46,0.53),Color(0.35,0.44,0.29),Color(0.43,0.34,0.53)][sector-1])
  if geometry_version>=10 and kind in ["combat","boss"] and not authored:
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
    stair.set_meta("arena_vertical",i)
    stair.set_meta("module_structure",i)
    if mid_arena:
     sector_approach_art.dress_stair(stair,stair_width,stair_tread,(stair_index+1)*stair_rise)
    var stair_z: float=route_start_z+route_direction*(float(stair_index)+0.5)*stair_tread
    obstacles.append(Rect2(Vector2(route_x,stair_z)-Vector2(stair_width*0.5,stair_tread*0.5),Vector2(stair_width,stair_tread)))
   var landing_y: float=stair_rise*float(stair_count)-0.09
   var stair_landing:=box_at(center+Vector3(route_x,landing_y,landing_z),Vector3(stair_width,0.18,landing_depth),wall_color)
   stair_landing.set_meta("arena_vertical",i)
   stair_landing.set_meta("arena_landing",true)
   stair_landing.set_meta("module_structure",i)
   stair_landing.set_meta("walk_step",true)
   if first_arena:
    FirstArenaArt.dress_landing(stair_landing,stair_width,landing_depth)
   elif mid_arena:
    sector_approach_art.dress_deck(stair_landing,stair_width,landing_depth)
   obstacles.append(Rect2(Vector2(route_x,landing_z)-Vector2(stair_width*0.5,landing_depth*0.5),Vector2(stair_width,landing_depth)))
  if geometry_version>=8 and kind=="event":
   obstacles.append(Rect2(Vector2(2.35,-3.4),Vector2(1.3,0.8)))
   obstacles.append(Rect2(Vector2(-5.45,-5.45),Vector2(1.3,1.3)))
  if kind in ["combat","boss"] or (geometry_version>=8 and kind=="event"):
   navigation_rooms[i]=Navigation.new(center,obstacles,half if geometry_version>=3 else Vector2(7,7))
  for dir in Layout.DIRS:
   wall(center,dir,layout.has_opening(i,dir),half,height,wall_color,wall_finish)
  # Room identity is displayed in HUD and map, not oversized world-space debug text.
 for edge in layout.links:
  var first := layout.center(edge.x)
  var second := layout.center(edge.y)
  var corridor:=Modules.corridor(first,second,layout.module(edge.x).half,layout.module(edge.y).half)
  var middle: Vector3=corridor.middle
  var along_x: bool=corridor.along_x
  var length: float=corridor.length
  var size := Vector3(length,0.5,3.8) if along_x else Vector3(3.8,0.5,length)
  surface_box(middle+Vector3.DOWN*0.25,size,Color(0.33,0.38,0.37),"transit","floor")
  surface_box(middle+Vector3.UP*4.15,Vector3(size.x,0.3,size.z),Color(0.26,0.30,0.30),"transit","ceiling")
  var side := Vector3(0,0,1.9) if along_x else Vector3(1.9,0,0)
  var wall_size := Vector3(length,4,0.4) if along_x else Vector3(0.4,4,length)
  for sign_value in [-1,1]:
   surface_box(middle+Vector3.UP*2+side*float(sign_value),wall_size,Color(0.29,0.34,0.34),"transit","wall")
  if sector==1 and geometry_version>=GARAGE_ROUTE_VERSION and edge==Vector2i(1,2):
   var gate_size:=Vector3(0.36,3.20,3.42) if along_x else Vector3(3.42,3.20,0.36)
   route_gate=box_at(middle+Vector3.UP*1.60,gate_size,RouteArt.STEEL)
   route_gate.set_meta("stage",-40)
   var front: Vector3=(first-second).normalized()
   IOArt.replace_box(route_gate,"pressure_door",atan2(front.x,front.z),IOArt.LEAF,true)
   stations.append(route_gate)
   var toward: Vector3=(first-second).normalized()
   var frame:=RouteArt.jamb(world,middle,atan2(toward.x,toward.z),"")
   route_outline=RouteArt.gate_marks(frame)
  if edge==Vector2i(2,3):
   var gate_size := Vector3(0.4,3.2,3.4) if along_x else Vector3(3.4,3.2,0.4)
   boss_gate=box_at(middle+Vector3.UP*1.6,gate_size,Color(0.65,0.29,0.19))
   if is_instance_valid(sector_approach_art):
    sector_approach_art.shutter(boss_gate,(first-second).normalized(),false)
   else:
    IOArt.replace_box(boss_gate,"pressure_door",PI*0.5 if along_x else 0.0,IOArt.LEAF,true)
  elif edge==Vector2i(3,4) and boss_version>=2:
   var gate_size := Vector3(0.4,3.2,3.4) if along_x else Vector3(3.4,3.2,0.4)
   exit_gate=box_at(middle+Vector3.UP*1.6,gate_size,Color(0.46,0.25,0.25))
   if is_instance_valid(sector_approach_art):
    sector_approach_art.shutter(exit_gate,(first-second).normalized(),true)
    if has_manual_guardian_exit():
     exit_gate.set_meta("stage",-41)
     stations.append(exit_gate)
   else:
    IOArt.replace_box(exit_gate,"pressure_door",PI*0.5 if along_x else 0.0,IOArt.LEAF,true)
func open_arrival_lift(center: Vector3) -> void:
 for side in [-1,1]:
  var leaf:=box_at(center+Vector3(side*0.875,1.38,4.50),Vector3(1.75,2.76,0.13),RouteArt.STEEL)
  IOArt.replace_box(leaf,"pressure_door",0.0,["Door leaf %d"%int(side>0)],true)
  var tween:=leaf.create_tween()
  tween.tween_property(leaf,"position:x",leaf.position.x+side*1.80,0.65).set_trans(Tween.TRANS_SINE)
  tween.tween_callback(leaf.queue_free)

func route_block(center: Vector3, at: Vector3, size: Vector3, obstacles: Array) -> StaticBody3D:
 var block:=box_at(center+at,size,RouteArt.CONCRETE)
 var width:=Vector2(size.x,size.z)
 obstacles.append(Rect2(Vector2(at.x,at.z)-width*0.5,width))
 return block

func build_loading_module(room: int, center: Vector3, half: Vector2, obstacles: Array) -> void:
 if room==1:
  for side in [-1,1]:
   var x:=float(side)*4.65
   route_block(center,Vector3(x,0.33,0.85),Vector3(2.55,0.66,2.90),obstacles)
   var steps:=stair_flight(center+Vector3(x,0,4.22),4,0.165,0.48,1.44,RouteArt.CONCRETE)
   for i in range(steps.size()):
    var step: StaticBody3D=steps[i]
    obstacles.append(Rect2(Vector2(x-0.72,3.74-0.48*i),Vector2(1.44,0.48)))
   RouteArt.line(world,center+Vector3(x-1.16,0,2.27),center+Vector3(x+1.16,0,2.27),RouteArt.AMBER,0.66)
   for z in [-0.54,2.26]:
    FirstArenaArt.block(world,center+Vector3(x,0.54,z),Vector3(2.53,0.19,0.065),RouteArt.STEEL)
   for t in [-1.05,-0.75,-0.45,0.45,0.75,1.05]:
    FirstArenaArt.block(world,center+Vector3(x+t,0.52,2.305),Vector3(0.09,0.11,0.012),RouteArt.AMBER)
   for z in [-4.0,0.0,4.0]:
    var wall_x: float=side*(half.x-0.17)
    FirstArenaArt.block(world,center+Vector3(wall_x,2.18,z),Vector3(0.22,4.34,0.24),RouteArt.STEEL)
   FirstArenaArt.block(world,center+Vector3(side*(half.x-0.36),3.87,0),Vector3(0.70,0.16,half.y*1.68),RouteArt.STEEL)
  route_block(center,Vector3(0.0,0.47,0.35),Vector3(0.26,0.94,3.1),obstacles)
  FirstArenaArt.block(world,center+Vector3(0,0.955,0.35),Vector3(0.29,0.045,3.10),RouteArt.STEEL)
  for z in [-1.05,1.75]:
   FirstArenaArt.block(world,center+Vector3(0,0.47,z),Vector3(0.28,0.91,0.16),RouteArt.AMBER)
  var containers: Array[Vector3]=[Vector3(-4.82,0.79,-3.9),Vector3(4.62,0.63,-3.8)]
  for where in containers:
   var box_size:=Vector3(1.55,where.y*2.0,1.10)
   var crate:=route_block(center,where,box_size,obstacles)
   FirstArenaArt.dress_cover(crate,box_size)
  for x in [-half.x+0.55,half.x-0.55]:
   RouteArt.line(world,center+Vector3(x,0,-3.8),center+Vector3(x,0,4.5),RouteArt.AMBER)
  RouteArt.plaque(world,loc("Loading yard"),center+Vector3(0,2.48,-half.y+0.22),3.25)
  return
 if has_sorting_module():
  build_sorting_module(center,half,obstacles)
  return
 for x in [-4.25,4.25]:
  for z in [-2.8,2.8]:
   route_block(center,Vector3(x,1.58,z),Vector3(0.76,3.16,0.70),obstacles)
   FirstArenaArt.block(world,center+Vector3(x,0.33,z),Vector3(0.79,0.27,0.73),RouteArt.STEEL)
   FirstArenaArt.block(world,center+Vector3(x,2.86,z),Vector3(0.79,0.14,0.73),RouteArt.STEEL)
   for side in [-1,1]:
    FirstArenaArt.block(world,center+Vector3(x,0.99,z+side*0.356),Vector3(0.57,0.12,0.014),RouteArt.AMBER)
  FirstArenaArt.block(world,center+Vector3(x,3.20,0),Vector3(0.82,0.33,6.8),RouteArt.STEEL)
 for z in [-2.8,2.8]:
  box_at(center+Vector3(0,3.12,z),Vector3(9.36,0.29,0.72),RouteArt.STEEL)
  RouteArt.lamp(world,center+Vector3(0,2.91,z),false)
 RouteArt.plaque(world,loc("Technical basement"),center+Vector3(0,2.50,-half.y+0.23),3.40)

func has_sorting_module() -> bool:
 return geometry_version>=SORTING_ROUTE_VERSION and sector==1

func build_sorting_module(center: Vector3, half: Vector2, obstacles: Array) -> void:
 var lane:=route_block(center,Vector3(4.395,0.61,3.49),Vector3(2.65,1.22,5.70),obstacles)
 lane.get_child(0).hide()
 CoreAssetArt.sorting_prop(lane,CoreAssetArt.LANE,-0.61)
 var desk:=route_block(center,Vector3(-3.7,0.43,-3.9),Vector3(1.9,0.86,1.0),obstacles)
 CoreAssetArt.sorting_prop(desk,CoreAssetArt.CRT,0.43)
 var crate:=route_block(center,Vector3(-4.0,0.395,2.7),Vector3(1.11,0.79,0.92),obstacles)
 crate.get_child(0).hide()
 CoreAssetArt.sorting_prop(crate,CoreAssetArt.CRATE,-0.395)
 for at in [Vector3(-5.9,1.55,-2.3),Vector3(5.9,1.55,-2.3),Vector3(-5.9,1.55,3.4)]:
  route_block(center,at,Vector3(0.52,3.1,0.61),obstacles)
 FirstArenaArt.block(world,center+Vector3(0,3.05,-2.3),Vector3(12.2,0.29,0.55),RouteArt.STEEL)
 RouteArt.lamp(world,center+Vector3(-2.2,2.81,-2.3),false)
 RouteArt.lamp(world,center+Vector3(3.3,2.81,2.2),true)
 RouteArt.line(world,center+Vector3(2.96,0,0.6),center+Vector3(2.96,0,6.2),RouteArt.AMBER)
 RouteArt.plaque(world,"SORTING 07",center+Vector3(3.75,2.36,-half.y+0.23),2.65)

func open_route_gate() -> void:
 if route_gate_open or not is_instance_valid(route_gate):
  return
 route_gate_open=true
 route_gate.set_deferred("position",route_gate.position+Vector3.UP*3.36)

func restore_route_gate() -> void:
 if not is_instance_valid(route_gate):
  return
 route_outline.visible=cleared.has(1)
 if visited.has(2):
  open_route_gate()

func discover_room() -> void:
 var id := layout.room_at(player.global_position)
 if id<0:
  return
 current_room=id
 if id==2 and has_sorting_module() and not sorting_awake:
  var local:=player.global_position-layout.center(id)
  var half: Vector2=layout.module(id).half
  if absf(local.x)>half.x-1.25 or absf(local.z)>half.y-1.25:
   return
  sorting_awake=true
  for foe in sorting_group:
   foe.dormant=false
   foe.collision_layer=1
   foe.set_physics_process(true)
   run_state.events.publish("enemy_seen",{"enemy":foe.archetype,"boss":false,"boss_id":""})
 if visited.has(id):
  return
 visited[id]=true
 run_state.events.publish("room_entered",{"room":id,"sector":sector})
 if room_enemies.has(id) and not (id==2 and has_sorting_module()):
  spawn_floor_enemies(id)

func spawn_floor_enemies(id: int,sleeping: bool=false) -> void:
 var kind: String=layout.rooms[id].kind
 var center:=layout.center(id)
 var offsets:=[Vector3(-3,0.1,-2),Vector3(3,0.1,-2),Vector3(0,0.1,3)]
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
  foe.compact_label=sector==1 and id in [1,2] and ExpeditionEnemyArt.supports(foe.archetype)
  world.add_child(foe)
  foe.position=center+(Vector3(0,0.1,0) if foe.boss else offsets[i])
  if foe.compact_label:
   ExpeditionEnemyArt.new().build(foe)
  elif (sector==1 and id in [1,2]) or (sector==2 and geometry_version>=3 and id==1):
   FirstArenaArt.dress_enemy(foe)
  foe.damaged.connect(on_enemy_damage)
  foe.defeated.connect(on_kill.bind(id,foe,i))
  foe.strike.connect(on_damage)
  if sleeping:
   sorting_group.append(foe)
   foe.dormant=true
   foe.collision_layer=0
   foe.set_physics_process(false)
  else:
   run_state.events.publish("enemy_seen",{"enemy":foe.archetype,"boss":foe.boss,"boss_id":Discoveries.BOSSES[sector-1] if foe.boss else ""})
  if foe.boss and foe.boss_rules!=null:
   boss_encounter=BossEncounter.new()
   world.add_child(boss_encounter)
   boss_encounter.setup(foe,player,center,sector)
   boss_encounter.pattern_scale=RunConfig.pattern_scale(difficulty)
   boss_encounter.auxiliary_spawned.connect(connect_boss_auxiliary)
   boss_encounter.auxiliary_defeated.connect(on_boss_auxiliary_killed)
   boss_encounter.damage.connect(on_damage)
   if has_manual_guardian_exit():
    boss_encounter.add_guardian_cues()
    boss_encounter.interlock_changed.connect(refresh_sector_approach)
    refresh_sector_approach()
func connect_boss_auxiliary(foe: Enemy) -> void:
 foe.damaged.connect(on_enemy_damage)
 foe.strike.connect(on_damage)
 if foe.objective_name.is_empty():
  run_state.events.publish("enemy_seen",{"enemy":foe.archetype,"boss":false})
func on_boss_auxiliary_killed(foe: Enemy) -> void:
 if ended or not foe.objective_name.is_empty(): return
 kills+=1
 drop_combat_xp(foe,3,foe.get_meta("boss_spawn_slot")+1)
 run_state.grant_credits(Effects.kill_credits(run_state,Economy.kill_reward(false,true)),foe.global_position+Vector3.UP*0.38)
 heal(Effects.kill_heal(run_state))
 spawn_reward_pickup("supplies",2*Catalog.count(run_state.cards,"scavenger"),foe.global_position+Vector3.UP*0.38)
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
 label.text="%s %d/%d\n%s"%[Catalog.RESEARCH_NAMES[stage],current,total,"COMPLETE" if current==total else ("OPEN" if profile.card_stage_available(stage) else "LOCKED")]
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
 refresh_garage_return()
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
func on_kill(room_id: int,foe: Enemy,slot: int) -> void:
 if ended or not room_enemies.has(room_id) or int(room_enemies[room_id])<=0:
  return
 kills += 1
 drop_combat_xp(foe,room_id,slot)
 run_state.grant_credits(Effects.kill_credits(run_state,Economy.kill_reward(not foe.elite.is_empty())),foe.global_position+Vector3.UP*0.38)
 heal(Effects.kill_heal(run_state))
 spawn_reward_pickup("supplies",2*Catalog.count(run_state.cards,"scavenger"),foe.global_position+Vector3.UP*0.38)
 spread_burning_death(foe)
 ability.cooldown=maxf(0.0,ability.cooldown-Catalog.count(run_state.cards,"synchrony"))
 remaining -= 1
 room_enemies[room_id]=int(room_enemies[room_id])-1
 if room_enemies[room_id]==0:
  cleared[room_id]=true
  if room_id==1:
   update_first_arena_state()
   if is_instance_valid(route_outline):
    route_outline.show()
  refresh_sector_approach()
  run_state.events.publish("room_cleared",{"room":room_id,"sector":sector})
  run_state.grant_credits(Economy.room_reward(room_id==3),foe.global_position+Vector3(0.44,0.38,0))
  status="Room cleared — reward cache available"
  if room_id!=3:
   ability.refill_grenades(Catalog.count(run_state.cards,"replenish"))
  spawn_cache.call_deferred(room_id,sector)
  if room_id!=3 and cleared.has(1) and cleared.has(2) and is_instance_valid(boss_gate):
   boss_gate.set_deferred("position",boss_gate.position+Vector3.UP*4.0)
  if room_id==3:
   if not has_manual_guardian_exit():
    open_guardian_exit()
   status="Guardian defeated. Find sector exit."
 if remaining==0:
  status="Sector cleared. Find exit."
func spawn_cache(room_id: int,expected_sector: int) -> void:
 if not in_run or ended or sector!=expected_sector or caches.has(room_id):
  return
 var cache:=Cache.new()
 cache.room_id=room_id
 cache.configure(Loot.generate(run_state,layout.seed_value+room_id*9109,room_id==3),"%d:%d:main"%[sector,room_id])
 world.add_child(cache)
 cache.position=layout.center(room_id)+Vector3(3,0,3)
 if room_id==1 and is_instance_valid(first_arena_art):
  first_arena_art.dress_cache(cache)
 else:
  cache.dress_case()
 cache.set_meta("stage",-7)
 caches[room_id]=cache
 stations.append(cache)
 if run_state.location_level>=2 and room_id!=3:
  var bonus:=Cache.new()
  bonus.room_id=room_id
  bonus.cache_id="%d:%d:bonus"%[sector,room_id]
  bonus.reward="credits"
  world.add_child(bonus)
  bonus.position=layout.center(room_id)+Vector3(-3,0,3)
  bonus.dress_case()
  bonus.set_meta("stage",-7)
  bonus_caches[room_id]=bonus
  stations.append(bonus)
 if rule_cache_enabled and room_id!=3:
  var bonus:=Cache.new()
  bonus.room_id=room_id
  bonus.configure(Loot.generate(run_state,layout.seed_value+room_id*9109+19937),"%d:%d:hoarder"%[sector,room_id])
  world.add_child(bonus)
  bonus.position=layout.center(room_id)+Vector3(3,0,-3)
  bonus.dress_case()
  bonus.set_meta("stage",-7)
  rule_caches[room_id]=bonus
  stations.append(bonus)
func claim_cache(cache: Cache) -> bool:
 if not in_run or ended or not is_instance_valid(cache) or not cache in stations or (cache!=extra_cache and not cleared.has(cache.room_id)):
  return false
 run_state.reward_origin=station_reward_point(cache)
 var result:=cache.claim(run_state)
 if result.is_empty():
  return false
 if result.weapon:
  weapon.equip(run_state.weapon)
  weapon_view.equip(weapon.id)
 spawn_reward_pickup("supplies",int(result.ammo),station_reward_point(cache),int(result.heal))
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
 var panel := make_ui()
 screen_backdrop(panel)
 var viewport_size:=get_viewport().get_visible_rect().size
 panel.custom_minimum_size.x=minf(viewport_size.x-48.0,690.0)
 panel.position=Vector2((viewport_size.x-panel.custom_minimum_size.x)*0.5,viewport_size.y*0.10)
 var result := Label.new()
 result.add_theme_font_size_override("font_size",20)
 var earned := RunConfig.xp(completed_sectors,won,difficulty)
 run_state.events.publish("run_finished",{"won":won,"class":ability.class_id,"sectors":completed_sectors})
 var combat_total:=0
 var collected_combat:=0
 for reward_entry in combat_xp.values():
  combat_total+=int(reward_entry.amount)
  if reward_entry.collected:
   collected_combat+=int(reward_entry.amount)
 var completion_xp:=maxi(0,earned-combat_total)
 var record:=History.capture(self,won,reason,completion_xp+combat_total)
 record["combat_xp"]=combat_total
 var saved_progress:=false
 var new_discoveries:=0
 if can_save:
  var old_counts:=profile.challenge_progress.duplicate(true)
  var old_checkpoint:=profile.checkpoint
  var old_history: Array[Dictionary]=profile.history.duplicate(true)
  var old_discoveries:=profile.discoveries.duplicate(true)
  record["discoveries"]=Discoveries.difference(old_discoveries,run_state.discoveries.seen)
  new_discoveries=Discoveries.merge(profile.discoveries,run_state.discoveries.seen)
  profile.checkpoint={}
  History.append(profile.history,record)
  profile.merge_challenges(run_state.challenges.progress)
  var previous_xp:=profile.xp
  var previous_pending_xp:=profile.pending_xp
  var waiting:=completion_xp+uncollected_combat_xp(combat_xp)
  if not has_run_checkpoint:
   waiting+=uncollected_combat_xp(old_checkpoint.get("combat_xp",{}))
  grant_profile_xp_reward(waiting)
  if store.save_profile(profile):
   saved_progress=true
  else:
   profile.xp=previous_xp
   profile.pending_xp=previous_pending_xp
   profile.challenge_progress=old_counts
   profile.checkpoint=old_checkpoint
   profile.history.assign(old_history)
   profile.discoveries=old_discoveries
   new_discoveries=0
 result.name="ExpeditionResults"
 result.text=loc(History.reason_name(reason)).to_upper()
 result.add_theme_font_size_override("font_size",30)
 result.add_theme_color_override("font_color",Color(0.88,0.89,0.78))
 panel.add_child(result)
 dossier_line(panel,loc("Sectors %d/%d · Eliminations %d · %s")%[completed_sectors,SECTORS,kills,History.duration(elapsed)],17)
 dossier_line(panel,loc("Combat XP already collected: %d")%collected_combat,21,Color(0.63,0.81,0.69))
 dossier_line(panel,loc("XP to pick up in the hub: %d")%profile.pending_xp,21,Color(0.57,0.80,0.91)).name="PendingHubXP"
 dossier_line(panel,loc("Temporary CR at finish: %d · stays in this expedition")%run_state.credits,17,Color(0.78,0.72,0.57))
 if saved_progress:
  dossier_line(panel,garage_next_step(profile.xp+profile.pending_xp,profile.pending_xp>0),17).name="ResultsNextStep"
 else:
  dossier_line(panel,"Profile write failed or disabled; XP/challenges not saved.",16)
 dossier_line(panel,loc("Shots %d · Hits %d · Accuracy %s")%[shots_fired,shots_hit,History.accuracy(shots_fired,shots_hit)],16)
 dossier_line(panel,loc("Damage %d dealt / %d received")%[record.metrics.totals.dealt,record.metrics.totals.received],16)
 dossier_line(panel,loc("Seed %d · %s · %s")%[run_seed,loc(Classes.spec(ability.class_id)[0]),loc(Weapon.DATA[weapon.id][0])],16)
 dossier_line(panel,loc("%s difficulty · Rooms %d visited / %d cleared · Bosses %d")%[loc(RunConfig.name_for(difficulty)),record.metrics.totals.visited,record.metrics.totals.cleared,record.metrics.totals.bosses],16)
 dossier_line(panel,loc("New archive discoveries: %d")%new_discoveries,16)
 if saved_progress or profile.checkpoint.is_empty():
  var return_button:=button(panel,"Return to hub",func(): build_world(false))
  return_button.modulate=Color(0.77,0.96,0.89)
  return_button.grab_focus.call_deferred()
 if saved_progress:
  button(panel,"View full expedition record",func(): show_record(0))
 button(panel,"Main menu",show_menu)
func next_garage_stage() -> int:
 for i in range(Progression.STAGES.size()):
  if profile.available(i) and profile.level(i)<Progression.STAGES[i].size():
   return i
 return -1

func garage_next_step(xp: int, picking_up: bool) -> String:
 var stage:=next_garage_stage()
 var step: String
 if stage<0:
  step=loc("Weapon research is complete. Use the briefing terminal for a new expedition.")
 else:
  var price: int=Progression.COSTS[stage]
  var id: String=Progression.STAGES[stage][profile.level(stage)]
  if xp>=price:
   step=loc("Garage %02d: research %s for %d XP.")%[stage+1,loc(Weapon.DATA[id][0]),price]
  else:
   step=loc("Need %d more XP. Start another expedition and pick up XP after combat.")%(price-xp)
 return loc("Pick up XP at the blue-lit return point.")+" "+step if picking_up else step

func garage_station_terms(stage: int) -> String:
 var level:=profile.level(stage)
 var items: Array=Progression.STAGES[stage]
 if not profile.available(stage):
  return loc("Garage %02d is locked · finish Garage %02d first (%d/%d).")%[stage+1,stage,profile.level(stage-1),Progression.STAGES[stage-1].size()]
 if level==items.size():
  if stage+1<Progression.STAGES.size():
   return loc("Research complete · Garage %02d is open.")%(stage+2)
  return loc("Weapon research is complete. Use the briefing terminal for a new expedition.")
 var price: int=Progression.COSTS[stage]
 var result:=loc("%s — %d XP · %d/%d researched")%[loc(Weapon.DATA[items[level]][0]),price,level,items.size()]
 result+="\n"+loc("Adds the blueprint to future expeditions.")
 if stage+1<Progression.STAGES.size():
  result+="\n"+loc("Garage %02d opens at %d/%d.")%[stage+2,items.size(),items.size()]
 if profile.xp<price:
  return result+"\n"+garage_next_step(profile.xp+profile.pending_xp,profile.pending_xp>0)
 return result+"\n"+loc("%s: Research")%tutorial_key("interact")

func refresh_garage_return() -> void:
 if not is_instance_valid(garage_return_art):
  return
 for i in range(Progression.STAGES.size()):
  var level:=profile.level(i)
  var total: int=Progression.STAGES[i].size()
  var lead:=loc("GARAGE %02d")%(i+1)
  var detail: String
  if not profile.available(i):
   detail=loc("LOCKED · GARAGE %02d %d/%d")%[i,profile.level(i-1),Progression.STAGES[i-1].size()]
  elif level==total:
   detail=loc("COMPLETE · %d/%d")%[level,total]
  else:
   detail=loc("OPEN · %d/%d")%[level,total]
  garage_return_art.set_gate_state(i,lead+"\n"+detail,GarageReturnArt.GREEN if profile.available(i) else GarageReturnArt.DIM)
 var level:=profile.level(0)
 var station_text:=loc("Research complete") if level==Progression.STAGES[0].size() else "%s\n%d XP · %d/%d"%[loc(Weapon.DATA[Progression.STAGES[0][level]][0]),Progression.COSTS[0],level,Progression.STAGES[0].size()]
 garage_return_art.set_research_state(station_text,profile.xp>=Progression.COSTS[0])
 garage_return_art.set_pickup_state(loc("XP RETURN") + ("\n%d XP"%profile.pending_xp if profile.pending_xp>0 else ""),profile.pending_xp>0)
 garage_return_art.launch_label.text=loc("EXPEDITION")
 garage_return_art.launch_pilot.text=loc("BRIEFING")
 for body in stations:
  if not body.has_meta("workshop_v9"):
   continue
  var stage: int=body.get_meta("stage")
  var cards:=stage>=100
  var index:=stage-100 if cards else stage
  var pool: Array=Catalog.RESEARCH[index] if cards else Progression.STAGES[index]
  var unlocked: int=profile.card_stage_level(index) if cards else profile.level(index)
  var available: bool=profile.card_stage_available(index) if cards else profile.available(index)
  var price: int=-1
  var title:=loc("Research complete")
  if not available:
   title=loc("Locked")
  elif unlocked<pool.size():
   price=Catalog.RESEARCH_COSTS[index] if cards else Progression.COSTS[index]
   title=loc(Catalog.DATA[pool[unlocked]][0] if cards else Weapon.DATA[pool[unlocked]][0])
  CoreAssetArt.workshop_state(body,title,price,profile.xp,available)

func research(stage: int) -> void:
 if not can_save:
  status = store.error
  return
 var before: int = profile.xp
 var ids: Array[String] = profile.unlocked.duplicate()
 if not profile.purchase(stage):
  if not profile.available(stage):
   status=garage_station_terms(stage)
  elif profile.level(stage)==Progression.STAGES[stage].size():
   status="Research complete"
  else:
   status=garage_next_step(profile.xp+profile.pending_xp,profile.pending_xp>0)
  return
 if not store.save_profile(profile):
  profile.xp = before
  profile.unlocked.assign(ids)
  status = "Save failed; purchase rolled back"
  return
 status = "Blueprint unlocked: "+profile.unlocked.back()
 for i in gates:
  update_gate(i)
 refresh_garage_return()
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
 if id=="ammo" and is_instance_valid(first_arena_art):
  var parent:=1 if layout.connected(1,5) else 2
  var toward_entry: Vector3=(layout.center(parent)-layout.center(5)).normalized()
  first_arena_art.dress_ammo(body,toward_entry)
 elif id in ["armory","armor","grenades"] and is_instance_valid(trade_art):
  trade_art.dress_service(body,id)
 if is_instance_valid(trade_art) and id in ["ammo","armory","armor","grenades"]:
  body.move_child(sign,-1)
  sign.hide()
 else:
  IOArt.replace_box(body,id)
func update_service_labels() -> void:
 if is_instance_valid(trade_art):
  trade_art.sync(shop,hp>=max_hp)
 for id in service_bodies:
  var body: Node3D=service_bodies[id]
  var sign: Label3D=body.get_child(body.get_child_count()-1)
  var distance: float=player.camera.global_position.distance_to(sign.global_position)
  sign.pixel_size=clampf(distance*0.0012,0.0011,0.0038)
  sign.visible=distance<9.5 and not (is_instance_valid(first_arena_art) and id in ["ammo","armory","armor","grenades"])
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
  if id=="ammo" and is_instance_valid(first_arena_art) and is_instance_valid(first_arena_art.ammo_pilot):
   first_arena_art.ammo_pilot.hide()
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
 if model==shop and is_instance_valid(trade_art):
  trade_art.sync(model,hp>=max_hp,true)
  return
 for i in range(stands.size()):
  var offer: Dictionary = model.offers[i]
  var tier:=int(Catalog.DATA[offer.id][3]) if offer.kind=="card" else -1
  var title:=model.describe(i)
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
 IOArt.replace_box(secret_panel,"secret_hatch",PI,["Removable painted panel","Pull mount","Pull bar"],true)
 station(c+Vector3(-4.5,0.7,5.75),"Maintenance reserve / 45 CR + 18 ammo",-903)
 secret_terminal=stations.back()
 secret_terminal.set_meta("exploration","secret_reward")
func refresh_exploration() -> void:
 if exploration==null: return
 key_terminal.get_child(key_terminal.get_child_count()-1).text="Key collected" if exploration.key_taken else "Access key / upper platform"
 key_terminal.get_node("InteractiveArt_access_key").visible=not exploration.key_taken
 vault_terminal.get_child(vault_terminal.get_child_count()-1).text="Reserve collected" if exploration.claimed else ("Reserve / 70 CR + 24 ammo" if exploration.key_taken else "Reserve locked")
 IOArt.show_open(vault_terminal,exploration.claimed)
 vault_gate.position.y=4.65 if exploration.key_taken else 1.45
 if exploration.has_secret:
  secret_panel.position.y=4.45 if exploration.secret_open else 1.4
  IOArt.show_open(secret_terminal,exploration.secret_claimed)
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
   run_state.grant_credits(45)
   spawn_reward_pickup("supplies",18,run_state.reward_origin)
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
   run_state.grant_credits(70)
   spawn_reward_pickup("supplies",24,run_state.reward_origin)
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
 IOArt.replace_box(body,event.kind)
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
   IOArt.mount(marker,"route_pad",AABB(Vector3(-0.65,-0.02,-0.65),Vector3(1.3,0.08,1.3)),0.0,[],true)
   marker.mesh=null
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
  foe.defeated.connect(event_enemy_killed.bind(id,foe,i))
  foes.append(foe)
  run_state.events.publish("enemy_seen",{"enemy":foe.archetype,"boss":false})
 event_enemies[id]=foes
func event_enemy_killed(id: int,foe: Enemy,slot: int) -> void:
 if ended or not world_events.has(id) or world_events[id].state!="active": return
 kills+=1
 drop_combat_xp(foe,id,slot)
 heal(Effects.kill_heal(run_state))
 spawn_reward_pickup("supplies",2*Catalog.count(run_state.cards,"scavenger"),foe.global_position+Vector3.UP*0.38)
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
 spawn_reward_pickup("supplies",int(result.ammo),station_reward_point(event_bodies[id]),int(result.heal))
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
   run_state.reward_origin=station_reward_point(event_bodies[id])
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
  prompt.text+="\nE again: confirm" if confirmation_item==item and confirmation_left>0 else "\nRequires confirmation"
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
  station(center+Vector3(4,0.7,4),"Bonus shop / Reroll",-500-id,"reroll")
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
  var caption:=card_choice.describe(i,true)
  if is_instance_valid(route_choice_line):
   var offer: Dictionary=card_choice.offers[i]
   caption=loc("CLOSED") if card_choice.resolved else (loc("Unknown card") if offer.hidden else loc(Catalog.DATA[offer.id][0]) if not offer.id.is_empty() else loc("Supply voucher"))
  choice_pedestals[i].present(caption,kind,card_choice.tier(i))
 if is_instance_valid(route_choice_line):
  route_choice_line.visible=not card_choice.resolved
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
func show_first_shop_offer(index: int) -> void:
 var offer: Dictionary=shop.offers[index]
 var reason:=TradeArt.unavailable(offer,shop,hp>=max_hp)
 var item_title:=TradeArt.offer_title(offer)
 if offer.sold or offer.kind=="empty":
  prompt.text=item_title+" · "+loc(reason) if not offer.sold else loc("SOLD")
  return
 var price: int=Effects.price(run_state,int(offer.price))
 prompt.text=loc("%s — %d CR")%[item_title,price]
 if not reason.is_empty():
  prompt.text+="\n"+loc(reason)
  return
 var details:=shop.describe(index).split("\n")
 if offer.kind=="card":
  prompt.text+="\n"+loc(Catalog.DATA[offer.id][1])
 elif offer.kind=="mystery" and not offer.get("revealed",false):
  prompt.text+="\n"+loc("One researched card, identity revealed after purchase")
 else:
  for line in details.slice(1):
   if not line.ends_with(" CR"):
    prompt.text+="\n"+loc(line)
 var action: String=tutorial_key("interact")
 if offer.kind in ["weapon","mystery"] and confirmation_left>0:
  prompt.text+="\n"+loc("%s again: confirm purchase")%action
 else:
  prompt.text+="\n"+loc("%s: Buy")%action

func show_first_reroll() -> void:
 if run_state.location_level<3:
  prompt.text=loc("Locked: research Locations III in hub")
  return
 prompt.text=loc("%s: Reroll — %d CR")%[tutorial_key("interact"),shop.reroll_cost()]
 if run_state.location_level>=5:
  if Input.is_action_just_pressed("cycle"):
   shop.next_category()
  prompt.text+="\n"+loc("%s: Assortment — %s")%[tutorial_key("cycle"),loc(Shop.CATEGORIES[shop.category])]
 if run_state.credits<shop.reroll_cost():
  prompt.text+="\n"+loc("Insufficient credits")

func first_wheel_blocker() -> String:
 if fortune.pending>=0:
  return "Spinning…"
 if wheel_pending():
  return "Another wheel is spinning"
 if fortune.spins>=Fortune.MAX_SPINS:
  return "No spins remaining"
 if run_state.credits<fortune.cost():
  return "Insufficient credits"
 return ""

func show_first_wheel() -> void:
 var blocker:=first_wheel_blocker()
 if fortune.pending>=0:
  prompt.text=loc(blocker)
  return
 if Input.is_action_just_pressed("cycle") and confirmation_left>0:
  clear_confirmation()
  status="Spin cancelled"
  return
 var terms:=str(fortune.spins)+":"+str(fortune.cost())
 var armed:=confirmation_stage==-4 and confirmation_left>0 and confirmation_terms==terms
 prompt.text=loc("%d CR · %s")%[fortune.cost(),loc("Hidden sectors" if fortune.hidden else "Open sectors")]
 if fortune.spins>0:
  prompt.text=loc("Last result: %s")%Wheel.translated_result(fortune.last)+"\n"+prompt.text
 if not blocker.is_empty():
  prompt.text+="\n"+loc(blocker)
 elif armed:
  prompt.text+="\n"+loc("%s: Confirm spin / %s: Cancel")%[tutorial_key("interact"),tutorial_key("cycle")]
 else:
  prompt.text+="\n"+loc("%s: Prepare spin")%tutorial_key("interact")
 if not fortune.hidden and blocker.is_empty():
  fortune.refresh()
  for i in range(Fortune.NAMES.size()):
   prompt.text+=("\n" if i%2==0 else "  |  ")+loc(Fortune.NAMES[i])+" %.1f%%"%(fortune.weights[i]/fortune.total_weight()*100.0)

func confirm_first_wheel() -> void:
 if not first_wheel_blocker().is_empty():
  clear_confirmation()
  status="Spin unavailable"
  return
 var terms:=str(fortune.spins)+":"+str(fortune.cost())
 if confirmation_stage==-4 and confirmation_left>0 and confirmation_terms==terms:
  clear_confirmation()
  if not start_spin():
   status="Spin unavailable"
  return
 confirmation_stage=-4
 confirmation_item=wheel
 confirmation_left=4.0
 confirmation_terms=terms

func shop_terms(index: int,model: Shop=null) -> String:
 if model==null:
  model=shop
 if index<0 or index>=model.offers.size():
  return "Unavailable"
 var text:=model.describe(index)
 if model.offers[index].kind=="medical" and hp>=max_hp and not model.offers[index].sold:
  text+="\nFULL HP — no purchase"
 return text
func confirm_shop(stage: int,index: int,model: Shop=null) -> bool:
 if model==null:
  model=shop
 if index<0 or index>=model.offers.size():
  return false
 var offer: Dictionary=model.offers[index]
 if offer.sold or offer.kind not in ["weapon","mystery"]:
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
 run_state.reward_origin=station_reward_point(visual)
 var result := model.tick(delta)
 if not result.is_empty():
  visual.finish_animation()
  spawn_reward_pickup("supplies",0,station_reward_point(visual),int(result.heal))
  status=str(result.text)
  apply_effects()
 visual.update(model)
func bonus_interaction(item: Node3D,stage: int) -> bool:
 if item.has_meta("shop_room"):
  var id: int=item.get_meta("shop_room")
  var model: Shop=bonus_shops[id]
  if item.has_meta("offer_index"):
   var index: int=item.get_meta("offer_index")
   prompt.text+="\nE: "+shop_terms(index,model)
   if not model.offers[index].sold and model.offers[index].kind in ["weapon","mystery"]:
    prompt.text+="\nE again: confirm" if confirmation_left>0 else "\nRequires confirmation"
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
  player.global_position=tutorial_origin if tutorial_active else Vector3(0,0.12,3)
  player.velocity=Vector3.ZERO
  player.recoil_offset=0.0
  player.leave_ladder()
  player.camera.rotation.x=player.pitch
  if practice_mode and course_step in [1,2,3,4]:
   course_step=0
   course_time=0.0
  status="Returned to safe spawn"
 return true

func localized_status(value: String) -> String:
 if value.begins_with("Entered "):
  var kind:=value.trim_prefix("Entered ")
  return loc("Entered %s")%loc("Fortune wheel" if kind=="wheel" else kind.capitalize())
 var blueprint_id:=value.trim_prefix("Blueprint unlocked: ")
 if blueprint_id!=value and Weapon.DATA.has(blueprint_id):
  return loc("Blueprint unlocked: %s")%loc(Weapon.DATA[blueprint_id][0])
 var translated:=loc(value)
 if translated!=value:
  return translated
 var prefixes: Array=[["Unlocked ","Unlocked %s"],["Blueprint unlocked: ","Blueprint unlocked: %s"],["Class unlocked: ","Class unlocked: %s"],["Selected ","Selected %s"],["Ability: ","Ability: %s"],["Removed ","Removed %s"],["Grenade: ","Grenade: %s"],["Card researched: ","Card researched: %s"],["Discovered: ","Discovered: %s"]]
 for pair in prefixes:
  var prefix: String=pair[0]
  if value.begins_with(prefix):
   return loc(pair[1])%loc(value.substr(prefix.length()))
 if value.ends_with(" thrown"):
  return loc("%s thrown")%loc(value.trim_suffix(" thrown"))
 if value.ends_with(" deployed"):
  return loc("%s deployed")%loc(value.trim_suffix(" deployed"))
 return value
func set_status_message(key: String, args: Array) -> void:
 status=key
 status_args=args

func status_text() -> String:
 if status_args.is_empty():
  return localized_status(status)
 var translated: Array=[]
 for value in status_args:
  translated.append(loc(value) if value is String else value)
 return loc(status)%translated

func place_run_notice() -> void:
 if is_instance_valid(run_notice):
  run_notice.position=heading.position+Vector2(0,heading.size.y+4.0)

func build_run_heading() -> String:
 if in_run:
  var clears:=int(cleared.has(1))+int(cleared.has(2))
  var objective:=loc("Find exit") if cleared.has(3) else (loc("Defeat guardian") if clears==2 else loc("Clear combat rooms · %d/2")%clears)
  var result:=objective+"\n"+loc("Sector %d/%d · CR %d · XP %d")%[sector,SECTORS,run_state.credits,profile.xp]
  if current_room==3 and is_instance_valid(boss_encounter) and not boss_encounter.stopped:
   result+="\n"+loc(boss_encounter.description())
  return result
 var result:=loc("HUB | XP %d | Blueprints %d | Cards %d/%d | Class: %s")%[profile.xp,profile.unlocked.size(),profile.card_pool().size(),Catalog.DATA.size(),loc(Classes.spec(profile.selected_class)[0])]
 if is_instance_valid(garage_return_art):
  if needs_first_expedition():
   result+="\n"+loc("Follow the blue line to agents and the airlock · XP workshop on the left")
   result+="\n"+loc("%s: Move forward · %s: Use terminals")%[tutorial_key("forward"),tutorial_key("interact")]
  else:
   result+="\n"+garage_next_step(profile.xp+profile.pending_xp,profile.pending_xp>0)
 return result+"\n"+status_text()

func _physics_process(delta: float) -> void:
 if paused or not is_instance_valid(player) or not player.active or ended:
  return
 if handle_out_of_bounds(): return
 tick_reward_pickups(delta)
 if in_run:
  run_state.reward_origin=Vector3.INF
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
  if Input.is_action_just_pressed("map"):
   floor_map.expanded=not floor_map.expanded
   apply_hud_layout()
  floor_map.current=current_room
  floor_map.player_position=player.global_position
  floor_map.player_yaw=player.rotation.y
  floor_map.visible=Effects.count(run_state,"oblivion")==0
  floor_map.queue_redraw()
  advance_wheel(delta)
  if ability.tick(delta):
   if ability.class_id=="bastion":
    shield=0
   apply_effects()
   ability_feedback("ABILITY EXPIRED")
  if Input.is_action_just_pressed("ability"):
   activate_ability()
  if Input.is_action_just_pressed("grenade_cycle"):
   cycle_grenade()
  if Input.is_action_just_pressed("grenade"):
   throw_grenade()
  if Input.is_action_just_pressed("deploy"):
   deploy_portable()
  var was_reloading:=weapon.reload_left>0
  weapon.tick(delta)
  if was_reloading and weapon.reload_left<=0:
   run_state.events.publish("reload",{"weapon":weapon.id,"magazine":weapon.magazine})
  dry_timer=maxf(0,dry_timer-delta)
  if fire_blocked and not Input.is_action_pressed("fire"):
   fire_blocked=false
  if Input.is_action_just_pressed("reload"):
   if weapon.reload():
    if weapon.jammed:
     status="Clearing jam"
   elif weapon.magazine<weapon.capacity() and weapon.reserve<=0 and not weapon.jammed:
    status="No reserve ammunition"
  var spec: Array = weapon.spec()
  var wants_fire := Input.is_action_pressed("fire") if bool(spec[6]) else Input.is_action_just_pressed("fire")
  if fire_blocked:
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
  var run_heading:=build_run_heading()
  if heading.text!=run_heading:
   heading.text=run_heading
   heading.size.y=0.0
  status_left=maxf(0.0,status_left-delta)
  run_notice.text=status_text() if status_left>0.0 else ""
  run_notice.visible=not run_notice.text.is_empty()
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
  ability_hud.device_name=loc(str(Devices.spec(run_state.portable_id)[6])) if run_state.portable_charges>0 else "—"
  ability_hud.grenade_name=loc(str(Grenades.spec(grenade_kind)[0]))
  ability_hud.gun_name=loc(str(spec[0]))
  ability_hud.ammo=loc("%d / %d  %s") % [weapon.magazine,weapon.reserve,loc(weapon.ammo_type())]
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
 prompt.text=""
 prompt.size.y=0
 if is_instance_valid(player.ladder):
  prompt.text=loc("%s / %s climb | %s / %s detach")%[tutorial_key("forward"),tutorial_key("back"),tutorial_key("interact"),tutorial_key("jump")]
  clear_confirmation()
  return
 if player.nearby_ladder()!=null:
  prompt.text=tutorial_key("interact")+": Mount ladder"
  clear_confirmation()
  return
 var target := ray(2.5)
 if target.is_empty() or not target.collider in stations:
  clear_confirmation()
  return
 var item: Node3D = target.collider
 if in_run:
  var drop_point: Vector3=target.position
  drop_point+=0.3*(player.global_position-drop_point).normalized()
  run_state.reward_origin=drop_point
 var stage: int = item.get_meta("stage")
 if confirmation_stage!=stage or (is_instance_valid(confirmation_item) and confirmation_item!=item):
  clear_confirmation()
 if exploration_interaction(item):
  return
 if event_interaction(item,stage):
  return
 if bonus_interaction(item,stage):
  return
 if stage==-41:
  prompt.text=guardian_interlock_status()
  if Input.is_action_just_pressed("interact"):
   open_guardian_exit()
  return
 if stage==-40:
  prompt.text=loc("%s: Open mandatory exit")%tutorial_key("interact") if cleared.has(1) else loc("Locked until the yard is clear")
  if Input.is_action_just_pressed("interact") and cleared.has(1):
   open_route_gate()
  return
 if stage==108 and not in_run:
  prompt.text+="\nE: Enter isolated training range"
 elif stage==107:
  prompt.text+="\nE: Browse field archive"
 elif stage==105:
  var n:=profile.economy_level
  prompt.text+="\nEconomy %d/3 | Starting %d CR"%[n,profile.starting_credits()]
  prompt.text+="\nE: +10 starting CR — %d XP"%Progression.ECONOMY_COSTS[n] if n<Progression.ECONOMY_COSTS.size() else "\nResearch complete"
 elif stage==106:
  var n:=profile.location_level
  prompt.text+="\nLocation research %d/%d"%[n,Progression.LOCATION_COSTS.size()]
  prompt.text+="\nE: %s — %d XP"%[Progression.LOCATION_NAMES[n],Progression.LOCATION_COSTS[n]] if n<Progression.LOCATION_COSTS.size() else "\nCurrent research complete"
 elif stage>=100:
  var card_stage:=stage-100
  var index:=profile.card_stage_level(card_stage)
  var entries: Array=Catalog.RESEARCH[card_stage]
  if not profile.card_stage_available(card_stage):
   prompt.text+="\nComplete the previous card workshop"
  elif index>=entries.size():
   prompt.text+="\nAll cards in this workshop researched"
  else:
   prompt.text+="\n"+Catalog.describe(entries[index])+"\nE: Research — %d XP (%d/%d)"%[Catalog.RESEARCH_COSTS[card_stage],index,entries.size()]
 elif stage >= 0:
  prompt.text=garage_station_terms(stage)
 elif stage<=-30 and stage>=-39:
  var service_id: String=Services.IDS[-30-stage]
  if Input.is_action_just_pressed("cycle"):
   services.cycle(service_id)
   clear_confirmation()
  var terms:=service_terms(service_id)
  if confirmation_left>0 and confirmation_terms!=terms:
   clear_confirmation()
  prompt.text+="\n"+terms
  if needs_service_confirmation(service_id) and terms.contains("E:"):
   prompt.text+="\nE again: confirm" if confirmation_left>0 else "\nRequires confirmation"
 elif stage==-25:
  prompt.text+="\nStarter already claimed" if run_state.starter_claimed else "\nE: Free starting blueprint — "+str(Weapon.DATA[starter_offer][0])
 elif stage==-24:
  prompt.text+="\nExtra cache empty" if item.claimed else "\nE: Open extra supply cache"
 elif stage==-23:
  prompt.text+="\nCard group closed" if card_choice.resolved else "\nE: Decline all cards%s"%(" / +%d CR"%(20*Catalog.count(run_state.cards,"recycler")) if Catalog.count(run_state.cards,"recycler")>0 else "")
 elif stage<=-20 and stage>=-22:
  prompt.text+="\n"+card_choice.describe(-20-stage)
 elif stage <= -10 and is_instance_valid(trade_art):
  prompt.position.y=get_viewport().get_visible_rect().size.y*0.69
  prompt.size.y=float(prompt.get_theme_font_size("font_size")*6)
  show_first_shop_offer(-10-stage)
 elif stage <= -10:
  var index: int=-10-stage
  prompt.text+="\nE: "+shop_terms(index)
  if index>=0 and index<shop.offers.size() and not shop.offers[index].sold and shop.offers[index].kind in ["weapon","mystery"]:
   prompt.text+="\nE again: confirm" if confirmation_left>0 else "\nRequires confirmation"
 elif stage == -3 and is_instance_valid(trade_art):
  show_first_reroll()
 elif stage == -3:
  if run_state.location_level>=5:
   if Input.is_action_just_pressed("cycle"):
    shop.next_category()
   prompt.text+="\nT: next assortment — "+str(Shop.CATEGORIES[shop.category])
  prompt.text += "\nE: Reroll — %d CR" % shop.reroll_cost() if run_state.location_level>=3 else "\nLocked: research Locations III in hub"
 elif stage == -4 and is_instance_valid(trade_art):
  show_first_wheel()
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
  var id: String=Classes.IDS[class_index]
  var c: Array=Classes.spec(id)
  prompt.text+="\nT: browse | %s %s\nHP %d / Armor %d / Speed %.1f\n%s | %s\n%s" % [c[0],"SELECTED" if id==profile.selected_class else "",c[1],c[2],c[3],c[6],c[7],"E: Select" if profile.class_available(id) else "E: Research — "+Classes.requirement(id)]
 elif stage == -7:
  prompt.text+="\n"+item.describe()
  if not item.claimed and not item.declined:
   if item.requires_confirmation():
    prompt.text+="\nE again: confirm" if confirmation_item==item and confirmation_left>0 else "\nRequires confirmation"
   if Input.is_action_just_pressed("cycle"):
    item.decline()
    clear_confirmation()
    status="Reward declined"
 elif stage == -6:
  prompt.text += "\nSupply cache empty" if supply_used else "\nE: take 30 HP and 36 reserve ammo"
 elif stage == -1:
  prompt.text=loc("%s: Prepare expedition")%tutorial_key("interact")
 elif stage==-2 and is_instance_valid(sector_approach_art):
  prompt.text=loc("%s: Transfer to Sector 02")%tutorial_key("interact") if remaining==0 else loc("Guardian interlock")
 else:
  prompt.text += ("\nE: Next sector" if sector<SECTORS else "\nE: Evacuate") if remaining == 0 else "\nEliminate remaining enemies"
 if Input.is_action_just_pressed("interact"):
  if stage == -1:
   show_briefing.call_deferred(true,not profile.checkpoint.is_empty(),needs_first_expedition())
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
  elif stage == -4 and is_instance_valid(trade_art):
   confirm_first_wheel()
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
    IOArt.show_open(item,true)
    spawn_reward_pickup("supplies",36,station_reward_point(item),30)
    status="Supplies released"
  elif stage==108 and not in_run:
   open_practice.call_deferred()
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
 clear_confirmation()
 if paused:
  world.process_mode=Node.PROCESS_MODE_DISABLED
  player.active=false
  Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
  pause_overlay=ColorRect.new()
  pause_overlay.color=Color(0.025,0.04,0.045,0.9)
  pause_overlay.size=get_viewport().get_visible_rect().size
  ui.add_child(pause_overlay)
  var panel:=VBoxContainer.new()
  panel.position=pause_overlay.size*0.5-Vector2(150,90)
  panel.custom_minimum_size=Vector2(300,0)
  pause_overlay.add_child(panel)
  var title:=Label.new()
  title.text=loc("PAUSED")
  title.add_theme_font_size_override("font_size",28)
  panel.add_child(title)
  button(panel,"Resume",func(): set_paused(false))
  button(panel,"Settings",show_controls)
  if in_run:
   var save_button:=Button.new()
   save_button.text=loc("Save safe room and exit")
   save_button.modulate=Color(0.75,0.95,0.85)
   var reason:=safe_save_reason()
   save_button.disabled=not reason.is_empty()
   panel.add_child(save_button)
   save_button.pressed.connect(save_and_exit)
   if not reason.is_empty():
    var unavailable:=Label.new()
    unavailable.text=loc(reason)
    panel.add_child(unavailable)
   var exit_save:=Button.new()
   exit_save.text=loc("Exit to previous checkpoint...")
   exit_save.disabled=not can_save or profile.checkpoint.is_empty()
   panel.add_child(exit_save)
   exit_save.pressed.connect(func():
    exit_save.disabled=true
    var note:=Label.new()
    note.text=loc("Resume from the previous checkpoint.\nCombat XP is retained.")
    panel.add_child(note)
    button(panel,"Confirm exit to menu",show_menu))
   var confirm:=Button.new()
   confirm.text=loc("Abandon expedition...")
   confirm.modulate=Color(1.0,0.68,0.62)
   panel.add_child(confirm)
   confirm.pressed.connect(func():
    confirm.disabled=true
    var warning:=Label.new()
    warning.text=loc("Current sector progress is lost.\nEarned XP is retained.")
    panel.add_child(warning)
    button(panel,"Confirm abandon",func():
     set_paused(false)
     ended=true
     finish_run(false,"abandoned")))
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
 if finish_display_preview.is_valid() and event is InputEventKey and event.pressed and not event.echo and (event.keycode==KEY_ESCAPE or event.physical_keycode==KEY_ESCAPE):
  get_viewport().set_input_as_handled()
  finish_display_preview.call(false)
  return
 if capture_binding(event):
  get_viewport().set_input_as_handled()
  return
 if not is_instance_valid(player) or ended or not event.is_pressed() or event.is_echo():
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
   set_paused(not paused)
