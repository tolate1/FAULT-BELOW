extends SceneTree
const Enemy=preload("res://src/enemy.gd")
const Effects=preload("res://src/effects.gd")
const Cache=preload("res://src/reward_cache.gd")
const CP=preload("res://src/checkpoint.gd")
const Device=preload("res://src/combat_device.gd")
const Grenade=preload("res://src/grenade.gd")
const Modules=preload("res://src/room_modules.gd")
func _initialize() -> void:
 call_deferred("run_test")
func capture(name: String) -> void:
 await RenderingServer.frame_post_draw
 if OS.get_environment("FAULT_BELOW_CAPTURE")!="1":
  return
 var image := root.get_texture().get_image()
 if image==null or image.is_empty() or image.save_png("res://captures/"+name+".png")!=OK:
  push_error("Capture failed: "+name)
func go(scene: Node,id: int,offset: Vector3=Vector3(0,0.1,4)) -> void:
 scene.player.position=scene.layout.center(id)+offset
 scene.player.rotation.y=0
 scene.player.velocity=Vector3.ZERO
 await physics_frame
 await physics_frame
 await process_frame
func check(ok: bool, message: String) -> bool:
 if not ok:
  push_error(message)
  quit(1)
 return ok
func corridor_checks(scene: Node,gate_open: bool) -> bool:
 # Sweep a player-sized real collision body across the corridor between
 # interior points; check ground coverage at 1m intervals.
 for edge in scene.layout.links:
  var a: Vector3=scene.layout.center(edge.x)
  var b: Vector3=scene.layout.center(edge.y)
  var direction := (b-a).normalized()
  var start := a+direction*5.0+Vector3.UP*0.06
  var end := b-direction*5.0+Vector3.UP*0.06
  var collision: bool=scene.player.test_move(Transform3D(Basis.IDENTITY,start),end-start,null,0.001)
  var expected: bool = (edge==Vector2i(2,3) and not gate_open) or (edge==Vector2i(3,4) and scene.boss_version>=2 and not scene.cleared.has(3))
  if not check(collision==expected,"Corridor collision mismatch: "+str(edge)):
   return false
  for i in range(11):
   var p := start.lerp(end,float(i)/10.0)
   var ray := PhysicsRayQueryParameters3D.create(p+Vector3.UP,p-Vector3.UP*0.3)
   ray.exclude=[scene.player.get_rid()]
   var hit: Dictionary=scene.player.get_world_3d().direct_space_state.intersect_ray(ray)
   if not check(not hit.is_empty() and absf(hit.position.y)<0.02 or (expected and i==5),"Missing corridor floor: "+str(edge)):
    return false
 return true
func kill_rooms(scene: Node) -> bool:
 for id in [1,2]:
  await go(scene,id)
  var expected_count: int=scene.RunConfig.threat_counts(scene.run_mode,scene.floor_depth())[id]
  var n := 0
  for node in scene.world.get_children():
   if node is Enemy and node.room_center==scene.layout.center(id):
    n+=1
    node.hurt(1000)
  if not check(n==expected_count and scene.cleared.has(id),"Combat room reward"):
   return false
  await process_frame
  await physics_frame
  if not check(scene.caches.has(id),"Reward cache spawned"):
   return false
  var cache: Cache=scene.caches[id]
  if cache.requires_confirmation():
   if not check(cache.decline() and not scene.claim_cache(cache),"Risk reward can be declined"):
    return false
   continue
  if not check(scene.claim_cache(cache) and not scene.claim_cache(cache),"One-time cache reward"):
   return false
 await physics_frame
 if not check(scene.boss_gate.position.y>4.0,"Boss gate failed"):
  return false
 if not corridor_checks(scene,true):
  return false
 await go(scene,3)
 if scene.sector==1:
  await capture("07-boss")
 var boss_count := 0
 for node in scene.world.get_children():
  if node is Enemy and node.boss:
   boss_count+=1
   if not await defeat_guardian(scene,node):
    return false
 await process_frame
 await physics_frame
 await process_frame
 if not check(boss_count==1 and scene.cleared.has(3) and scene.remaining==0,"Boss completion: count=%d cleared=%s remaining=%d"%[boss_count,str(scene.cleared),scene.remaining]):
  return false
 if not check(is_instance_valid(scene.exit_gate) and scene.exit_gate.position.y>4.0,"Physical exit opens after deferred update: "+str(scene.exit_gate.position)):
  return false
 return corridor_checks(scene,true)
func defeat_guardian(scene: Node,foe: Enemy) -> bool:
 foe.set_physics_process(false)
 foe.hurt(100000)
 if not check(foe.phase==2 and not foe.dead and foe.hp==ceili(foe.max_hp*0.7) and foe.boss_rules.objectives>0,"Large hit stops at phase two"):
  return false
 var saved_hp:=foe.hp
 if not check(not foe.hurt(100000) and foe.hp==saved_hp and not scene.cleared.has(3),"Shield blocks every damage source"):
  return false
 var encounter=scene.boss_encounter
 var objective_count: int=foe.boss_rules.objectives
 if not check(encounter.minions.size()==objective_count and encounter.pending_objectives.is_empty(),"Physical phase objectives"):
  return false
 for helper in encounter.minions:
  helper.set_physics_process(false)
  helper.hurt(100000)
 if not check(foe.boss_rules.objectives==0 and not scene.cleared.has(3),"Objectives cleared without mandatory room reward"):
  return false
 foe.hurt(100000)
 if not check(foe.phase==3 and not foe.dead and foe.hp==ceili(foe.max_hp*0.35),"Large hit stops at phase three"):
  return false
 foe.hurt(100000)
 return check(foe.dead and encounter.stopped,"Boss defeat cleans hazards")
func use_exit(scene: Node,extract: bool=false) -> bool:
 await go(scene,4,Vector3(3,0.1,-1.1))
 var depth: int=scene.floor_depth()
 scene.player.pitch=-0.25
 scene.player.camera.rotation.x=-0.25
 await physics_frame
 var target: Dictionary=scene.ray(2.5)
 if not check(not target.is_empty() and target.collider.get_meta("stage",0)==-2,"Exit raycast"):
  return false
 # Exercise the actual station bindings after a controlled approach.
 var action: String="cycle" if extract else "interact"
 Input.action_press(action)
 await physics_frame
 await process_frame
 Input.action_release(action)
 await physics_frame
 await process_frame
 if extract:
  if not check(not scene.results_shown and scene.confirmation_terms=="endless_extract","Extraction needs a second press"):
   return false
  Input.action_press(action)
  await physics_frame
  await process_frame
  Input.action_release(action)
  await physics_frame
  await process_frame
  return check(scene.completed_sectors==depth and scene.results_shown,"Repeat interaction extracts on the current floor")
 return check(scene.completed_sectors==depth and (scene.floor_depth()==depth+1 or scene.results_shown),"E sector transition")
# Controlled approach to each actual 3D interaction target; E is real input.
func training_interact(scene: Node,body: Node3D,target_y: float) -> void:
 scene.player.position=Vector3(body.position.x,0.10,body.position.z+1.8)
 scene.player.velocity=Vector3.ZERO
 scene.player.rotation.y=0.0
 scene.player.recoil_offset=0.0
 for frame in range(12): await physics_frame
 scene.player.pitch=atan2(target_y-scene.player.camera.global_position.y,1.8)
 scene.player.camera.rotation.x=scene.player.pitch
 await physics_frame
 Input.action_press("interact")
 await physics_frame
 await process_frame
 Input.action_release("interact")
 await physics_frame
func display_settings_smoke(scene: Node) -> bool:
 scene.show_av_settings()
 var resolution: OptionButton=scene.ui.find_child("DisplayResolution",true,false)
 var fullscreen: CheckButton=scene.ui.find_child("DisplayFullscreen",true,false)
 var apply: Button=scene.ui.find_child("ApplyDisplay",true,false)
 var keep: Button=scene.ui.find_child("KeepDisplayMode",true,false)
 var timer: Timer=scene.ui.find_child("DisplayPreviewTimer",true,false)
 var feedback: Label=scene.ui.find_child("DisplayFeedback",true,false)
 var previous_size:=DisplayServer.window_get_size()
 var previous_position:=DisplayServer.window_get_position()
 var before:=FileAccess.get_file_as_string(scene.settings_path)
 var small:=Vector2i(960,540)
 var small_option: int=scene.WINDOW_SIZE_OPTIONS.find(small)
 resolution.select(small_option)
 apply.pressed.emit()
 await process_frame
 if not check(keep.is_visible_in_tree() and DisplayServer.window_get_size()==small and scene.display_window_size==Vector2i.ZERO and FileAccess.get_file_as_string(scene.settings_path)==before and timer.time_left>14.0,"Window resize is previewed before writing settings"):
  return false
 await capture("54-display-preview")
 timer.start(0.05)
 await create_timer(0.15).timeout
 if not check(not keep.is_visible_in_tree() and resolution.selected==0 and DisplayServer.window_get_size()==previous_size and DisplayServer.window_get_position()==previous_position,"Display preview timeout restores native window and selection"):
  return false
 resolution.select(small_option)
 apply.pressed.emit()
 var escape:=InputEventKey.new()
 escape.physical_keycode=KEY_ESCAPE
 escape.pressed=true
 Input.parse_input_event(escape)
 Input.flush_buffered_events()
 await process_frame
 if not check(not keep.is_visible_in_tree() and DisplayServer.window_get_size()==previous_size and FileAccess.get_file_as_string(scene.settings_path)==before,"Escape cancels the preview without saving"):
  return false
 resolution.select(small_option)
 apply.pressed.emit()
 var settings_path: String=scene.settings_path
 scene.settings_path="user://missing-display-settings-directory/controls.cfg"
 keep.pressed.emit()
 scene.settings_path=settings_path
 await process_frame
 if not check(DisplayServer.window_get_size()==previous_size and scene.display_window_size==Vector2i.ZERO and feedback.text.begins_with("Save failed") and FileAccess.get_file_as_string(settings_path)==before,"Failed display confirmation restores previous window and saved preferences"):
  return false
 resolution.select(small_option)
 apply.pressed.emit()
 keep.pressed.emit()
 scene.display_window_size=Vector2i.ZERO
 scene.load_controls()
 if not check(scene.display_window_size==small and DisplayServer.window_get_size()==small,"Confirmed display resolution persists on reload"):
  return false
 fullscreen.button_pressed=true
 apply.pressed.emit()
 await process_frame
 # CI uses bare Xvfb, which has no window manager to honor fullscreen requests.
 if not check(keep.is_visible_in_tree() and not scene.display_fullscreen,"Fullscreen requests require confirmation before saving"):
  return false
 keep.pressed.emit()
 scene.display_fullscreen=false
 scene.load_controls()
 if not check(scene.display_fullscreen and scene.display_window_size==small,"Confirmed fullscreen preserves the windowed resolution"):
  return false
 fullscreen.button_pressed=false
 resolution.select(0)
 apply.pressed.emit()
 keep.pressed.emit()
 await process_frame
 if not check(DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_WINDOWED and not scene.display_fullscreen and scene.display_window_size==Vector2i.ZERO,"Saved automatic mode returns to windowed display"):
  return false
 print("Display settings: real resize, fullscreen, timeout, Escape, failed write rollback and disk roundtrip")
 return true
func combat_audio_smoke(scene: Node) -> bool:
 scene.show_av_settings()
 var effects: HSlider=scene.ui.find_child("SfxVolume",true,false)
 var captions: CheckButton=scene.ui.find_child("SoundCaptions",true,false)
 var apply: Button=scene.ui.find_child("ApplyDisplay",true,false)
 var bus:=AudioServer.get_bus_index(&"SFX")
 if not check(bus>0 and AudioServer.get_bus_send(bus)==&"Master" and effects.value==100 and not captions.button_pressed,"Separate SFX bus and legacy defaults"):
  return false
 effects.value=0
 captions.button_pressed=true
 var settings_path: String=scene.settings_path
 scene.settings_path="user://missing-sound-settings/controls.cfg"
 apply.pressed.emit()
 scene.settings_path=settings_path
 if not check(not AudioServer.is_bus_mute(bus) and not scene.sound_captions and scene.sfx_volume==1.0,"Failed audio save preserves mix and captions"):
  return false
 apply.pressed.emit()
 scene.sound_captions=false
 scene.sfx_volume=1.0
 scene.load_controls()
 if not check(AudioServer.is_bus_mute(bus) and not AudioServer.is_bus_mute(0) and scene.sfx_volume==0.0 and scene.sound_captions,"SFX mute and captions persist independently of master"):
  return false
 scene.open_practice()
 await physics_frame
 await physics_frame
 var audio: Node=scene.combat_audio
 var gun: AudioStreamPlayer=audio.players["fire"]
 scene.weapon.tick(1.0)
 if not check(scene.practice_fire() and not gun.playing and gun.stream.get_length()>0.0,"Practice firing uses the muted effects bus"):
  return false
 Input.action_press("reload")
 await physics_frame
 await process_frame
 Input.action_release("reload")
 if not check(audio.caption_label.visible and audio.caption_label.text=="[Reloading]" and not audio.players["reload"].playing,"Reload emits a caption even while SFX is muted"):
  return false
 scene.report_sound("damage")
 scene.report_sound("hit")
 if not check(audio.caption_label.text=="[Taking damage]","Damage caption has priority over hit confirmation"):
  return false
 var caption_deadline: int=audio.caption_deadline_ms
 while Time.get_ticks_msec()<caption_deadline+50:
  await process_frame
 await process_frame
 if not check(not audio.caption_label.visible,"Sound caption expires by wall time despite rendering variability"):
  return false
 scene.set_paused(true)
 scene.show_av_settings()
 effects=scene.ui.find_child("SfxVolume",true,false)
 captions=scene.ui.find_child("SoundCaptions",true,false)
 apply=scene.ui.find_child("ApplyDisplay",true,false)
 effects.value=50
 captions.button_pressed=false
 apply.pressed.emit()
 scene.set_paused(false)
 scene.report_sound("gate")
 var sound: AudioStreamPlayer=audio.players["gate"]
 if not check(sound.playing and sound.bus==&"SFX" and is_equal_approx(AudioServer.get_bus_volume_db(bus),linear_to_db(0.5)) and not audio.caption_label.visible,"Unmuted cue starts at the saved SFX level while captions are off"):
  return false
 scene.show_menu()
 if not check(not sound.playing and audio.caption_label==null,"Leaving a run stops gameplay audio and clears its caption"):
  return false
 scene.sfx_volume=1.0
 scene.apply_av_settings()
 if not check(scene.save_controls(),"Restore SFX defaults after checks"):
  return false
 print("Combat audio: runtime cue playback, separate SFX mix, muted captions, rollback and expiry")
 return true

func settings_smoke(scene: Node) -> bool:
 # Exercise the actual first-launch UI and settings file on an isolated path.
 var volume: HSlider=scene.ui.find_child("FirstVolume",true,false)
 var brightness: HSlider=scene.ui.find_child("FirstBrightness",true,false)
 var language: OptionButton=scene.ui.find_child("FirstLanguage",true,false)
 var skip: Button=scene.ui.find_child("FirstSkip",true,false)
 if not check(not scene.first_launch_complete and is_instance_valid(volume) and is_instance_valid(brightness) and is_instance_valid(language) and is_instance_valid(skip),"Clean first launch opens setup"):
  return false
 volume.value=72
 brightness.value=115
 language.select(1)
 language.item_selected.emit(1)
 if not check(skip.text=="Сохранить и пропустить обучение" and scene.ui_language=="en" and volume.value==72 and brightness.value==115,"Language preview preserves edits and does not commit"):
  return false
 var setup_path: String=scene.settings_path
 scene.settings_path="user://missing-onboarding-smoke/controls.cfg"
 skip.pressed.emit()
 if not check(not scene.first_launch_complete and scene.ui_language=="en" and is_equal_approx(scene.master_volume,1.0) and is_equal_approx(scene.graphics_brightness,1.0),"Failed onboarding write rolls back all settings"):
  return false
 scene.settings_path=setup_path
 skip.pressed.emit()
 await process_frame
 if not check(scene.first_launch_complete and FileAccess.file_exists(scene.settings_path) and is_equal_approx(scene.master_volume,0.72) and is_equal_approx(scene.graphics_brightness,1.15),"First launch preferences saved"):
  return false
 var training_button: Button=scene.ui.find_child("GuidedTraining",true,false)
 if not check(is_instance_valid(training_button) and training_button.text=="Обучение" and not scene.practice_mode,"Skip opens the localized main menu"):
  return false
 scene.first_launch_complete=false
 scene.ui_language="en"
 scene.load_controls()
 if not check(scene.first_launch_complete and scene.ui_language=="ru","First launch completion and language persist"):
  return false
 var config:=ConfigFile.new()
 if not check(config.load(setup_path)==OK,"Language config readable"):
  return false
 config.set_value("accessibility","language",42)
 var invalid_path: String=setup_path+".invalid_locale"
 if not check(config.save(invalid_path)==OK,"Invalid locale fixture"):
  return false
 scene.settings_path=invalid_path
 scene.load_controls()
 if not check(scene.ui_language=="en" and scene.first_launch_complete,"Invalid locale falls back without reopening setup"):
  return false
 DirAccess.remove_absolute(ProjectSettings.globalize_path(invalid_path))
 scene.settings_path=setup_path
 scene.load_controls()
 var settings: Button=scene.ui.find_child("MainSettings",true,false)
 settings.pressed.emit()
 var open_language: Button=scene.ui.find_child("OpenLanguage",true,false)
 open_language.pressed.emit()
 var picker: OptionButton=scene.ui.find_child("SettingsLanguage",true,false)
 var apply_language: Button=scene.ui.find_child("ApplyLanguage",true,false)
 if not check(picker.selected==1,"Language settings show the saved language"):
  return false
 picker.select(0)
 scene.settings_path="user://missing-onboarding-smoke/controls.cfg"
 apply_language.pressed.emit()
 if not check(scene.ui_language=="ru","Failed language change retains the current language"):
  return false
 scene.settings_path=setup_path
 apply_language.pressed.emit()
 scene.ui_language="ru"
 scene.load_controls()
 if not check(scene.ui_language=="en" and scene.first_launch_complete and is_equal_approx(scene.master_volume,0.72),"Changing language preserves other saved preferences"):
  return false
 config.erase_section_key("accessibility","language")
 config.erase_section_key("onboarding","complete")
 if not check(config.save(invalid_path)==OK,"Legacy onboarding config fixture"):
  return false
 scene.settings_path=invalid_path
 scene.first_launch_complete=false
 scene.load_controls()
 if not check(scene.ui_language=="en" and scene.first_launch_complete,"Legacy settings keep the menu launch path"):
  return false
 DirAccess.remove_absolute(ProjectSettings.globalize_path(invalid_path))
 scene.first_launch_complete=false
 scene.show_first_launch()
 var train: Button=scene.ui.find_child("FirstTraining",true,false)
 var fresh_language: OptionButton=scene.ui.find_child("FirstLanguage",true,false)
 fresh_language.select(1)
 fresh_language.item_selected.emit(1)
 await capture("56-first-launch-russian")
 train.pressed.emit()
 await physics_frame
 await physics_frame
 if not check(scene.first_launch_complete and scene.ui_language=="ru" and scene.tutorial_active and scene.tutorial_step==0,"Save and start enters localized tutorial on first launch"):
  return false
 DirAccess.remove_absolute(ProjectSettings.globalize_path(invalid_path))
 scene.settings_path=setup_path
 scene.load_controls()
 scene.show_menu()
 print("Localization: live onboarding, failed writes, language settings and config fallback")
 if not await display_settings_smoke(scene):
  return false
 if not await combat_audio_smoke(scene):
  return false
 scene.show_controls()
 var fov: HSlider=scene.ui.find_child("ControlFOV",true,false)
 var sensitivity: HSlider=scene.ui.find_child("ControlSensitivity",true,false)
 var invert: CheckButton=scene.ui.find_child("ControlInvert",true,false)
 var crouch: CheckButton=scene.ui.find_child("ToggleCrouch",true,false)
 var aim: CheckButton=scene.ui.find_child("ToggleAim",true,false)
 var sprint: CheckButton=scene.ui.find_child("ToggleSprint",true,false)
 var apply: Button=scene.ui.find_child("ApplyControls",true,false)
 if not check(is_instance_valid(fov) and is_instance_valid(sensitivity) and is_instance_valid(invert) and is_instance_valid(crouch) and is_instance_valid(aim) and is_instance_valid(sprint) and is_instance_valid(apply),"Control settings widgets"):
  return false
 fov.value=92
 sensitivity.value=1.5
 invert.button_pressed=true
 crouch.button_pressed=true
 aim.button_pressed=true
 sprint.button_pressed=true
 apply.pressed.emit()
 if not check(scene.control_fov==92.0 and scene.control_invert and scene.control_toggle_crouch and scene.control_toggle_aim and scene.control_toggle_sprint,"Control settings apply"):
  return false
 scene.control_fov=75.0
 scene.control_sensitivity=1.0
 scene.control_invert=false
 scene.control_toggle_aim=false
 scene.load_controls()
 if not check(scene.control_fov==92.0 and is_equal_approx(scene.control_sensitivity,1.5) and scene.control_invert and scene.control_toggle_aim,"Control settings disk roundtrip"):
  return false
 var real_path: String=scene.settings_path
 scene.settings_path="user://missing-settings-smoke-directory/controls.cfg"
 fov.value=100
 apply.pressed.emit()
 if not check(scene.control_fov==92.0,"Failed settings write rolls back"):
  return false
 scene.settings_path=real_path
 var legacy: Dictionary=scene.DEFAULT_KEYS.duplicate()
 legacy.erase("fire")
 legacy.erase("aim")
 legacy["flashlight"]=KEY_Z
 var migrated: Dictionary=scene.migrate_bindings(legacy)
 if not check(migrated.flashlight==KEY_Z and migrated.fire==-MOUSE_BUTTON_LEFT and migrated.aim==-MOUSE_BUTTON_RIGHT,"Legacy keyboard settings migrate"):
  return false
 scene.show_bindings()
 scene.binding_buttons["flashlight"].pressed.emit()
 var conflict:=InputEventKey.new()
 conflict.physical_keycode=KEY_E
 conflict.pressed=true
 if not check(scene.capture_binding(conflict) and scene.binding_capture=="flashlight" and scene.pending_keys.flashlight==KEY_F,"Conflicting binding rejected"):
  return false
 var cancel:=InputEventKey.new()
 cancel.physical_keycode=KEY_ESCAPE
 cancel.pressed=true
 if not check(scene.capture_binding(cancel) and scene.binding_capture.is_empty(),"Binding capture cancel"):
  return false
 scene.binding_buttons["flashlight"].pressed.emit()
 var mouse:=InputEventMouseButton.new()
 mouse.button_index=MOUSE_BUTTON_MIDDLE
 mouse.pressed=true
 if not check(scene.capture_binding(mouse) and scene.pending_keys.flashlight==-MOUSE_BUTTON_MIDDLE,"Mouse button capture"):
  return false
 var apply_keys: Button=scene.ui.find_child("ApplyBindings",true,false)
 apply_keys.pressed.emit()
 var events: Array[InputEvent]=InputMap.action_get_events("flashlight")
 if not check(events.size()==1 and events[0] is InputEventMouseButton and events[0].button_index==MOUSE_BUTTON_MIDDLE,"Remapped action installed"):
  return false
 scene.open_practice()
 await physics_frame
 await physics_frame
 if not check(scene.player.base_fov==92.0 and scene.player.toggle_crouch and scene.player.toggle_aim and scene.player.toggle_sprint,"Saved options applied to new controller"):
  return false
 Input.parse_input_event(mouse)
 Input.flush_buffered_events()
 await physics_frame
 await process_frame
 var mouse_up:=InputEventMouseButton.new()
 mouse_up.button_index=MOUSE_BUTTON_MIDDLE
 mouse_up.pressed=false
 Input.parse_input_event(mouse_up)
 Input.flush_buffered_events()
 await physics_frame
 if not check(scene.player.flashlight_enabled,"Remapped physical mouse event drives flashlight"):
  return false
 Input.action_press("crouch")
 await physics_frame
 await process_frame
 Input.action_release("crouch")
 await physics_frame
 if not check(scene.player.crouched,"Toggle crouch remains after release"):
  return false
 Input.action_press("crouch")
 await physics_frame
 await process_frame
 Input.action_release("crouch")
 await physics_frame
 if not check(not scene.player.crouched,"Toggle crouch releases"):
  return false
 Input.action_press("aim")
 await physics_frame
 await process_frame
 Input.action_release("aim")
 await physics_frame
 if not check(scene.player.aiming,"Toggle aim remains after release"):
  return false
 Input.action_press("aim")
 await physics_frame
 await process_frame
 Input.action_release("aim")
 await physics_frame
 if not check(not scene.player.aiming,"Toggle aim releases"):
  return false
 Input.action_press("forward")
 Input.action_press("sprint")
 await physics_frame
 await process_frame
 Input.action_release("sprint")
 await physics_frame
 if not check(scene.player.sprint_latched and absf(scene.player.velocity.z)>6.0,"Toggle sprint remains while moving"):
  Input.action_release("forward")
  return false
 Input.action_release("forward")
 await physics_frame
 await physics_frame
 if not check(not scene.player.sprint_latched,"Toggle sprint stops at rest"):
  return false
 # Pause settings must retain the actual world/player, not build another scene.
 var retained_world: Node3D=scene.world
 var retained_player: Node3D=scene.player
 scene.set_paused(true)
 scene.show_controls()
 if not check(scene.paused and scene.world==retained_world and scene.player==retained_player and is_instance_valid(scene.pause_settings_panel),"Pause settings retain live scene"):
  return false
 var reset: Button=scene.ui.find_child("ResetControls",true,false)
 var apply_paused: Button=scene.ui.find_child("ApplyControls",true,false)
 reset.pressed.emit()
 apply_paused.pressed.emit()
 if not check(scene.player.base_fov==75.0 and not scene.player.toggle_crouch and not scene.player.toggle_aim and not scene.player.toggle_sprint,"Reset controls applies during pause"):
  return false
 scene.settings_back()
 if not check(scene.paused and not is_instance_valid(scene.pause_settings_panel),"Back returns to pause"):
  return false
 scene.set_paused(false)
 if not check(scene.player.active and scene.world==retained_world,"Resume retains same player world"):
  return false
 scene.show_menu()
 scene.show_bindings()
 var reset_keys: Button=scene.ui.find_child("ResetBindings",true,false)
 var apply_defaults: Button=scene.ui.find_child("ApplyBindings",true,false)
 reset_keys.pressed.emit()
 apply_defaults.pressed.emit()
 if not check(scene.control_keys==scene.DEFAULT_KEYS,"Restore default keyboard and mouse"):
  return false
 scene.master_volume=1.0
 scene.graphics_brightness=1.0
 scene.apply_av_settings()
 if not check(scene.save_controls(),"Restore default smoke settings"):
  return false
 scene.show_menu()
 await process_frame
 print("Settings smoke: onboarding, disk roundtrip, failure rollback, migration, mouse remap, toggle controls, pause preservation")
 return true
func graphics_settings_smoke(scene: Node) -> bool:
 var viewport_size:=root.get_visible_rect().size
 var original_size:=DisplayServer.window_get_size()
 var main_world: Node3D=scene.world
 var main_run: RefCounted=scene.run_state
 var hud: Control=scene.ability_hud
 var map: Control=scene.floor_map
 var view: Node3D=scene.weapon_view
 var old_font: int=scene.heading.get_theme_font_size("font_size")
 scene.set_paused(true)
 scene.show_controls()
 var graphics: Button=scene.ui.find_child("OpenGraphics",true,false)
 graphics.pressed.emit()
 var scale: HSlider=scene.ui.find_child("HudScale",true,false)
 var contrast: CheckButton=scene.ui.find_child("HighContrastHud",true,false)
 var flashes: CheckButton=scene.ui.find_child("DisableMuzzleFlashes",true,false)
 var motion: CheckButton=scene.ui.find_child("ReduceRecoilMotion",true,false)
 var apply: Button=scene.ui.find_child("ApplyGraphics",true,false)
 var reset: Button=scene.ui.find_child("ResetGraphics",true,false)
 var feedback: Label=scene.ui.find_child("GraphicsFeedback",true,false)
 if not check(scale.value==100 and not contrast.button_pressed and not flashes.button_pressed and not motion.button_pressed,"Existing config defaults to standard graphics accessibility"):
  return false
 scale.value=150
 contrast.button_pressed=true
 flashes.button_pressed=true
 motion.button_pressed=true
 var settings_path: String=scene.settings_path
 var saved_before:=FileAccess.get_file_as_string(settings_path)
 scene.settings_path="user://missing-graphics-settings-directory/controls.cfg"
 apply.pressed.emit()
 scene.settings_path=settings_path
 if not check(not hud.high_contrast and not map.high_contrast and view.muzzle_flash_enabled and scene.hud_scale_percent==100 and feedback.text.begins_with("Save failed") and FileAccess.get_file_as_string(settings_path)==saved_before,"Failed graphics write preserves current HUD and effects"):
  return false
 scene.player.add_recoil(0.04)
 view.shot(0.04)
 view.update(0.0,false,false)
 if not check(view.flash.visible and view.kick>0.0 and scene.player.recoil_offset>0.0,"Standard weapon effects are visible"):
  return false
 apply.pressed.emit()
 if not check(scene.paused and scene.world==main_world and scene.run_state==main_run and hud.high_contrast and map.high_contrast and is_equal_approx(hud.hud_scale,1.5) and scene.heading.get_theme_font_size("font_size")>old_font and not view.flash.visible and view.flash_left==0.0 and view.kick==0.0 and scene.player.recoil_offset==0.0,"Apply updates the paused expedition and clears active effects"):
  return false
 scene.hud_scale_percent=100
 scene.high_contrast_hud=false
 scene.disable_muzzle_flashes=false
 scene.reduced_motion=false
 scene.load_controls()
 if not check(scene.hud_scale_percent==150 and scene.high_contrast_hud and scene.disable_muzzle_flashes and scene.reduced_motion,"Accessibility settings round trip on disk"):
  return false
 scene.set_paused(false)
 scene.hit_timer=0.15
 await physics_frame
 await process_frame
 if not check(scene.crosshair.text=="×" and scene.crosshair.modulate==Color.WHITE,"Hit confirmation has a high-contrast shape"):
  return false
 # Exercise the actual alternate binding without rebuilding the HUD.
 scene.control_keys["map"]=KEY_Z
 scene.install_bindings()
 var new_map_key:=InputEventKey.new()
 new_map_key.physical_keycode=KEY_Z
 new_map_key.pressed=true
 Input.parse_input_event(new_map_key)
 Input.flush_buffered_events()
 await physics_frame
 await process_frame
 new_map_key.pressed=false
 Input.parse_input_event(new_map_key)
 Input.flush_buffered_events()
 await physics_frame
 if not check(map.expanded and map.map_key=="Z" and scene.heading.text.contains("Z map"),"Expanded map and navigation help follow the reassigned physical key"):
  return false
 for window_size in [Vector2i(960,540),Vector2i(1260,540),original_size]:
  DisplayServer.window_set_size(window_size)
  await process_frame
  await process_frame
  if not check(DisplayServer.window_get_size()==window_size,"Native viewport resize during the expedition"):
   return false
  var visible_size:=root.get_visible_rect().size
  var map_bounds: Rect2=Rect2(map.position,map.display_size()*map.scale)
  var heading_bounds: Rect2=scene.hud_heading_panel.get_rect()
  var prompt_bounds: Rect2=scene.prompt.get_rect()
  var hud_scale_used: float=hud.layout_scale(visible_size)
  if not check(Rect2(Vector2.ZERO,visible_size).encloses(map_bounds) and not map_bounds.intersects(heading_bounds) and is_equal_approx(prompt_bounds.get_center().x,visible_size.x*0.5) and hud.MIN_ROW_WIDTH*hud_scale_used<=visible_size.x+0.01,"Accessibility HUD fits compact, wide and original window sizes"):
   return false
 if not check(hud.layout_scale(Vector2(960,540))<1.5 and is_equal_approx(hud.layout_scale(viewport_size),minf(1.5,minf(viewport_size.x/hud.MIN_ROW_WIDTH,viewport_size.y/(4.0*(hud.PANEL_HEIGHT+hud.MARGIN))))),"HUD fit limits size to the viewport"):
  return false
 await capture("57-accessibility-hud")
 scene.set_paused(true)
 scene.show_graphics_settings()
 reset=scene.ui.find_child("ResetGraphics",true,false)
 apply=scene.ui.find_child("ApplyGraphics",true,false)
 reset.pressed.emit()
 apply.pressed.emit()
 if not check(not scene.reduced_motion and not hud.high_contrast and not map.high_contrast and view.muzzle_flash_enabled and scene.hud_scale_percent==100,"Restore graphics defaults updates the world"):
  return false
 scene.control_keys["map"]=KEY_M
 scene.install_bindings()
 map.expanded=false
 scene.layout_hud()
 if not check(scene.save_controls(),"Save restored input defaults"):
  return false
 scene.set_paused(false)
 print("Accessibility smoke: transactional settings, hit shape, remapped map, compact and wide native windows")
 return true

func menu_and_journal_smoke(scene: Node) -> bool:
 scene.show_menu()
 var taken: Dictionary=scene.profile.checkpoint.duplicate(true)
 if not check(scene.ui.find_child("ContinueExpedition",true,false)==null and scene.ui.find_child("EmptyCheckpoint",true,false)!=null,"Empty main menu has a new expedition entry"):
  return false
 scene.profile.checkpoint={"broken":true}
 scene.show_menu()
 if not check(scene.ui.find_child("CheckpointError",true,false)!=null and scene.ui.find_child("ContinueExpedition",true,false)==null,"Invalid checkpoint has an explicit error and cannot continue"):
  return false
 var discard: Button=scene.ui.find_child("DiscardExpedition",true,false)
 discard.pressed.emit()
 var escape:=InputEventKey.new()
 escape.physical_keycode=KEY_ESCAPE
 escape.pressed=true
 Input.parse_input_event(escape)
 Input.flush_buffered_events()
 await process_frame
 if not check(scene.profile.checkpoint=={"broken":true} and scene.ui.find_child("DiscardExpedition",true,false)!=null,"Escape cancels checkpoint discard"):
  return false
 scene.profile.checkpoint=taken
 scene.can_save=false
 scene.store.error="Profile and backup unreadable; writes disabled."
 scene.show_menu()
 var disabled_new: Button=scene.ui.find_child("NewExpedition",true,false)
 if not check(disabled_new.disabled and scene.ui.find_child("ProfileError",true,false)!=null,"Read-only profile gets an actionable error"):
  return false
 scene.can_save=true
 scene.store.error=""
 scene.ui_language="ru"
 scene.show_briefing()
 var class_control: OptionButton=scene.ui.find_child("ClassChoice",true,false)
 var preview: SubViewportContainer=scene.ui.find_child("ClassPreview",true,false)
 var details: Label=scene.ui.find_child("ClassDetails",true,false)
 var start: Button=scene.ui.find_child("StartExpedition",true,false)
 class_control.select(3)
 class_control.item_selected.emit(3)
 if not check(class_control.item_count==6 and preview.visible_class=="phantom" and preview.visible_locked and preview.figure.get_child_count()>=8 and start.disabled and details.text.contains("75 опыта"),"Locked class is previewable with localized requirements"):
  return false
 start.pressed.emit()
 if not check(not scene.in_run and scene.profile.checkpoint==taken,"Locked class cannot start an expedition"):
  return false
 class_control.select(1)
 class_control.item_selected.emit(1)
 if not check(not start.disabled and preview.visible_class=="engineer" and not preview.visible_locked and details.text.contains("турель"),"Unlocked class has a working preview and abilities"):
  return false
 await capture("58-expedition-briefing")
 scene.ui_language="en"
 scene.show_history()
 var rows: VBoxContainer=scene.ui.find_child("JournalEntries",true,false)
 if not check(rows.get_child(0).text.contains("No completed"),"Empty journal text"):
  return false
 scene.show_menu()
 print("Menu and briefing: empty, corrupt and read-only profiles, Escape cancel, localized class models and locked launch guard")
 return true

func visit_record_from_journal(scene: Node) -> bool:
 scene.show_history()
 var seed: LineEdit=scene.ui.find_child("JournalSeed",true,false)
 var outcome: OptionButton=scene.ui.find_child("JournalOutcome",true,false)
 var rows: VBoxContainer=scene.ui.find_child("JournalEntries",true,false)
 seed.text="999999999999"
 seed.text_changed.emit(seed.text)
 if not check(rows.get_child_count()==1 and rows.get_child(0).text.contains("No expeditions match"),"Journal distinguishes empty filter results"):
  return false
 outcome.select(2)
 outcome.item_selected.emit(2)
 seed.text="42"
 seed.text_changed.emit(seed.text)
 var first: Button=scene.ui.find_child("JournalRecord0",true,false)
 if not check(is_instance_valid(first) and first.text.begins_with("#42"),"Journal filters a real persisted record"):
  return false
 first.pressed.emit()
 var replay: Button=scene.ui.find_child("ReplaySeed",true,false)
 replay.pressed.emit()
 var field: LineEdit=scene.ui.find_child("SeedInput",true,false)
 var risk: OptionButton=scene.ui.find_child("DifficultyChoice",true,false)
 if not check(field.text=="42" and risk.selected==0 and not scene.in_run and scene.profile.checkpoint.is_empty(),"Replay prefills the saved seed without launching"):
  return false
 var back: Button=scene.ui.find_child("ScreenBack",true,false)
 back.pressed.emit()
 if not check(scene.ui.find_child("RecordSeed",true,false)!=null,"Returning from replay preserves the selected record"):
  return false
 await capture("50-record-detail")
 back=scene.ui.find_child("ScreenBack",true,false)
 back.pressed.emit()
 seed=scene.ui.find_child("JournalSeed",true,false)
 outcome=scene.ui.find_child("JournalOutcome",true,false)
 if not check(seed.text=="42" and outcome.selected==2,"Journal remembers filters on return"):
  return false
 var original_history: Array[Dictionary]=scene.profile.history.duplicate(true)
 for index in range(10):
  var fixture:=original_history[0].duplicate(true)
  fixture.seed=4200+index
  scene.profile.history.append(fixture)
 seed.text=""
 seed.text_changed.emit(seed.text)
 var next: Button=scene.ui.find_child("JournalNext",true,false)
 var earlier: Button=scene.ui.find_child("JournalPrevious",true,false)
 if not check(not next.disabled and earlier.disabled,"Journal exposes additional pages"):
  return false
 next.pressed.emit()
 if not check(scene.journal_page==1 and not earlier.disabled and scene.ui.find_child("JournalRecord0",true,false)==null,"Journal displays the next page without duplicating records"):
  return false
 scene.profile.history.assign(original_history)
 scene.journal_outcome=0
 scene.journal_page=0
 scene.journal_seed=""
 print("Journal: seed and outcome filters, pagination, replay and return state")
 return true

func expedition_hud_smoke(scene: Node) -> bool:
 var viewport:=root.get_visible_rect().size
 var map: Control=scene.floor_map
 var objective: Label=scene.objective_label
 var economy: Label=scene.economy_label
 if not check(map.position.x<viewport.x*0.1 and is_equal_approx(objective.get_rect().get_center().x,viewport.x*0.5) and economy.position.x>viewport.x*0.7 and objective.size.y>=objective.get_line_height() and economy.size.y>=2*economy.get_line_height(),"HUD separates left map, centered objective and right economy"):
  return false
 if not check(objective.text=="Clear combat rooms" and economy.text.contains("100 CR") and map.objectives_in({0:true,1:true})==[1] and map.objectives_in({0:true}).is_empty(),"Map highlights only reachable objectives that are known"):
  return false
 var old_hp: int=scene.hp
 scene.hp=20
 scene.weapon.jammed=true
 await physics_frame
 await process_frame
 if not check(scene.ability_hud.low_health and scene.ability_hud.health_status.contains("Low HP") and scene.ability_hud.weapon_status.contains("R to clear"),"Low health and jam are readable without color alone"):
  return false
 scene.hp=old_hp
 scene.weapon.jammed=false
 scene.feedback_left=0.0
 scene.run_feedback("Damage notice",4)
 scene.run_feedback("Low-priority hint",1)
 if not check(scene.feedback_label.text=="Damage notice","Urgent notices win over routine messages"):
  return false
 scene.feedback_left=0.0
 var model: RefCounted=scene.fortune
 var hidden: bool=model.hidden
 model.hidden=false
 scene.show_wheel_odds(model)
 if not check(scene.wheel_odds_label.visible and scene.wheel_odds_label.text.count("%")==8,"Wheel odds use the side panel"):
  return false
 model.hidden=true
 scene.show_wheel_odds(model)
 if not check(not scene.wheel_odds_label.visible,"Hidden wheel odds stay hidden"):
  return false
 model.hidden=hidden
 scene.run_state.cards["damage"]=1
 scene.run_state.curses["weakness"]=1
 scene.toggle_build()
 var tabs: TabBar=scene.ui.find_child("DossierTabs",true,false)
 var rows: VBoxContainer=scene.ui.find_child("DossierRows",true,false)
 if not check(scene.paused and tabs.tab_count==4 and rows.get_child(0).text.contains("reserve"),"Dossier separates loaded and reserve ammunition"):
  return false
 tabs.current_tab=3
 var text_lines:=PackedStringArray()
 for label in rows.get_children(): text_lines.append(label.text)
 var rendered: String=" ".join(text_lines)
 if not check(rendered.contains("Without Weakness") and rendered.contains("Without Calibration") and scene.run_state.cards.damage==1 and scene.run_state.curses.weakness==1,"Dossier shows both sides of the actual stat without mutating it"):
  return false
 scene.toggle_build()
 scene.run_state.cards.clear()
 scene.run_state.curses.clear()
 scene.set_paused(true)
 var abandon: Button=scene.ui.find_child("AbandonExpedition",true,false)
 abandon.pressed.emit()
 var cancel: Button=scene.ui.find_child("CancelPauseAction",true,false)
 var escape:=InputEventKey.new()
 escape.physical_keycode=KEY_ESCAPE
 escape.pressed=true
 Input.parse_input_event(escape)
 Input.flush_buffered_events()
 var release: InputEventKey=escape.duplicate()
 release.pressed=false
 Input.parse_input_event(release)
 Input.flush_buffered_events()
 if not check(is_instance_valid(cancel) and not cancel.is_visible_in_tree() and scene.paused and scene.in_run,"Escape cancels abandon and keeps the expedition paused"):
  return false
 scene.set_paused(false)
 print("Expedition HUD: regions, known map objectives, low HP and jam, hidden odds, dossier sources and cancel-safe pause")
 return true

func endless_smoke(scene: Node) -> bool:
 scene.show_menu()
 var starting_xp: int=scene.profile.xp
 var challenges: Dictionary=scene.profile.challenge_progress.duplicate(true)
 scene.show_briefing()
 var mode: OptionButton=scene.ui.find_child("ModeChoice",true,false)
 var seed: LineEdit=scene.ui.find_child("SeedInput",true,false)
 var start: Button=scene.ui.find_child("StartExpedition",true,false)
 mode.select(1)
 mode.item_selected.emit(1)
 seed.text="20261202"
 start.pressed.emit()
 for frame in range(4): await process_frame
 await physics_frame
 if not check(scene.run_mode=="endless" and scene.sector==1 and scene.floor_depth()==1 and scene.profile.checkpoint.version==CP.ENDLESS_VERSION and not scene.request_exit(true),"Briefing starts Endless and extraction is gated"):
  return false
 var initial_seed: int=scene.layout.seed_value
 scene.run_state.credits=600
 scene.run_state.cards["damage"]=1
 for depth in range(1,4):
  if not await kill_rooms(scene):
   return false
  if not await use_exit(scene):
   return false
  if not check(scene.floor_depth()==depth+1 and scene.profile.checkpoint.depth==depth+1 and not scene.results_shown,"Endless advances without campaign settlement"):
   return false
 if not check(scene.sector==1 and scene.floor_depth()==4 and scene.layout.seed_value!=initial_seed and scene.remaining==7 and scene.run_state.cards.damage==1 and scene.run_state.credits>600 and scene.profile.xp==starting_xp,"Floor 4 loops biome, grows budget, carries the build and delays XP"):
  return false
 var disk: Dictionary=scene.profile.checkpoint.duplicate(true)
 scene.show_menu()
 var fresh=load("res://src/progression.gd").new()
 var loaded: bool=scene.store.load_profile(fresh)
 var saved: Dictionary=fresh.checkpoint.duplicate(true)
 # ConfigFile serializes seconds as decimal text.
 var same_elapsed:=is_equal_approx(float(saved.get("elapsed",-1.0)),float(disk.elapsed))
 saved.erase("elapsed")
 disk.erase("elapsed")
 if not check(loaded and same_elapsed and saved==disk,"Floor 4 checkpoint is readable on disk"):
  for key in disk:
   if disk[key]!=saved.get(key): print("Endless checkpoint differs: ",key," (",disk[key],", ",saved.get(key),")")
  return false
 scene.profile=fresh
 scene.resume_checkpoint()
 if not check(scene.floor_depth()==4 and scene.remaining==7 and scene.layout.seed_value!=initial_seed,"Endless resume rebuilds the exact floor budget"):
  return false
 if not await kill_rooms(scene):
  return false
 await go(scene,4,Vector3(3,0.1,-1.1))
 for frame in range(8): await physics_frame
 if not check(scene.save_safe_checkpoint() and scene.profile.checkpoint.version==CP.ENDLESS_SAFE_VERSION,"Endless safe-room snapshot after all seven enemies"):
  return false
 scene.show_menu()
 scene.resume_checkpoint()
 if not check(scene.remaining==0 and scene.cleared.size()==3 and scene.floor_depth()==4 and scene.exit_gate.position.y>4.0,"Safe resume preserves grown counts and the open exit"):
  return false
 if not await use_exit(scene,true):
  return false
 var record: Dictionary=scene.profile.history[0]
 if not check(record.mode=="endless" and record.depth==4 and record.sectors==4 and record.reason=="extracted" and not record.won and record.xp==80 and scene.profile.xp==starting_xp+80 and scene.profile.challenge_progress==challenges and scene.profile.checkpoint.is_empty(),"Single atomic Endless settlement with separate records and challenge progress"):
  return false
 scene.finish_run(false,"extracted")
 if not check(scene.profile.xp==starting_xp+80,"Repeat settlement pays no XP"):
  return false
 scene.show_history()
 var filter: OptionButton=scene.ui.find_child("JournalMode",true,false)
 filter.select(2)
 filter.item_selected.emit(2)
 var entry: Button=scene.ui.find_child("JournalRecord0",true,false)
 if not check(is_instance_valid(entry) and scene.journal_mode==2 and entry.text.contains(str(record.seed)),"History mode filter reveals extracted run in the current locale"):
  return false
 entry.pressed.emit()
 var replay: Button=scene.ui.find_child("ReplaySeed",true,false)
 replay.pressed.emit()
 mode=scene.ui.find_child("ModeChoice",true,false)
 if not check(mode.selected==1,"Endless seed replay preserves mode"):
  return false
 scene.show_menu()
 print("Endless smoke: four physical floors, loop budget, carryover, safe and entrance resume, extraction, journal and XP")
 return true

func scenario_modes_smoke(scene: Node) -> bool:
 scene.show_menu()
 var xp: int=scene.profile.xp
 var challenges: Dictionary=scene.profile.challenge_progress.duplicate(true)
 var discoveries: Dictionary=scene.profile.discoveries.duplicate(true)
 scene.show_challenges()
 var contracts: Button=scene.ui.find_child("OpenContracts",true,false)
 contracts.pressed.emit()
 var mode: OptionButton=scene.ui.find_child("ModeChoice",true,false)
 var preset: OptionButton=scene.ui.find_child("TrialChoice",true,false)
 var seed: LineEdit=scene.ui.find_child("SeedInput",true,false)
 var start: Button=scene.ui.find_child("StartExpedition",true,false)
 if not check(mode.selected==2 and preset.item_count==2 and preset.visible and not seed.visible,"Challenge screen opens fixed trial presets"):
  return false
 preset.select(1)
 preset.item_selected.emit(1)
 start.pressed.emit()
 for frame in range(4): await process_frame
 await physics_frame
 if not check(scene.run_mode=="trial" and scene.run_seed==314159 and scene.difficulty=="high" and scene.run_rules.trial=="last_reserve" and scene.run_state.credits==50 and scene.weapon.reserve==36,"Trial contract applies its fixed settings and supply rule"):
  return false
 var time_before: float=scene.elapsed
 scene.set_paused(true)
 for frame in range(4): await physics_frame
 if not check(scene.elapsed==time_before,"Trial timer pauses with the simulation"):
  return false
 scene.set_paused(false)
 for frame in range(8): await physics_frame
 scene.elapsed=37.0
 if not check(scene.save_safe_checkpoint() and scene.profile.checkpoint.version==CP.SCENARIO_SAFE_VERSION,"Trial saves elapsed time in a safe room"):
  return false
 scene.show_menu()
 scene.resume_checkpoint()
 if not check(scene.run_rules.trial=="last_reserve" and is_equal_approx(scene.elapsed,37.0),"Trial restores deadline and elapsed time"):
  return false
 if not await kill_rooms(scene):
  return false
 if not await use_exit(scene):
  return false
 var trial: Dictionary=scene.profile.history[0]
 if not check(trial.mode=="trial" and trial.won and trial.sectors==1 and trial.xp==0 and scene.profile.xp==xp and scene.profile.challenge_progress==challenges and scene.profile.discoveries==discoveries,"One-sector trial records a clear time without metaprogression"):
  return false
 scene.show_menu()
 if not check(scene.start_configured("operator","standard",42,false,"trial",{"trial":"rapid_clear"}),"Second trial launches with its own deadline"):
  return false
 scene.elapsed=179.999
 await physics_frame
 await physics_frame
 await process_frame
 var timeout: Dictionary=scene.profile.history[0]
 if not check(scene.results_shown and timeout.reason=="time_limit" and timeout.time==180.0 and timeout.xp==0 and scene.profile.checkpoint.is_empty(),"Trial times out exactly at the deadline"):
  return false
 scene.show_menu()
 scene.show_briefing()
 mode=scene.ui.find_child("ModeChoice",true,false)
 seed=scene.ui.find_child("SeedInput",true,false)
 start=scene.ui.find_child("StartExpedition",true,false)
 mode.select(3)
 mode.item_selected.emit(3)
 seed.text="20261204"
 for id in ["armored","marked","scarcity"]:
  var toggle: CheckButton=scene.ui.find_child("Modifier_"+id,true,false)
  if not check(toggle.is_visible_in_tree(),"Custom modifier has an actionable control"):
   return false
  toggle.button_pressed=true
 start.pressed.emit()
 for frame in range(4): await process_frame
 await physics_frame
 if not check(scene.run_mode=="custom" and scene.run_seed==20261204 and scene.run_state.credits==50 and scene.weapon.reserve==36 and scene.run_state.curses.get("mirror",0)==1,"Custom launch applies seed, scarcity and curse"):
  return false
 await go(scene,1)
 for node in scene.world.get_children():
  if node is Enemy and node.archetype=="infected":
   if not check(node.max_hp==roundi(float(Enemy.TYPES.infected[0])*1.5),"Custom reinforcement changes physical enemy HP"):
    return false
   break
 if not await kill_rooms(scene):
  return false
 if not await use_exit(scene):
  return false
 var rules: Dictionary=scene.run_rules.duplicate(true)
 scene.show_menu()
 scene.resume_checkpoint()
 if not check(scene.run_mode=="custom" and scene.floor_depth()==2 and scene.run_rules==rules and scene.mode_health_scale()==1.5,"Custom modifiers persist through a transition and disk save"):
  return false
 scene.finish_run(false,"abandoned")
 var custom: Dictionary=scene.profile.history[0]
 if not check(custom.mode=="custom" and custom.rules==rules and custom.sectors==1 and custom.xp==0 and scene.profile.xp==xp and scene.profile.challenge_progress==challenges and scene.profile.discoveries==discoveries,"Custom records remain isolated from permanent progression"):
  return false
 scene.show_record(0)
 var replay: Button=scene.ui.find_child("ReplaySeed",true,false)
 replay.pressed.emit()
 mode=scene.ui.find_child("ModeChoice",true,false)
 var armored: CheckButton=scene.ui.find_child("Modifier_armored",true,false)
 if not check(mode.selected==3 and armored.button_pressed,"Custom replay restores its modifier toggles"):
  return false
 scene.show_menu()
 print("Scenario modes: two challenge presets, timer and timeout, checkpoint resume, custom rules and progression isolation")
 return true

func run_test() -> void:
 var scene = load("res://main.tscn").instantiate()
 scene.settings_path="user://controls_smoke.cfg"
 for suffix in ["",".tmp"]:
  var controls_file: String=ProjectSettings.globalize_path(scene.settings_path+suffix)
  if FileAccess.file_exists(controls_file): DirAccess.remove_absolute(controls_file)
 root.add_child(scene)
 await process_frame
 # Isolate test XP from any real profile.
 scene.store.path="user://expedition_smoke.cfg"
 for suffix in ["",".bak",".tmp"]:
  var path: String=ProjectSettings.globalize_path(scene.store.path+suffix)
  if FileAccess.file_exists(path):
   DirAccess.remove_absolute(path)
 scene.profile.class_unlocks.clear()
 scene.profile.selected_class="operator"
 scene.profile.xp=0
 scene.profile.card_level=0
 scene.profile.economy_level=0
 scene.profile.location_level=0
 scene.profile.unlocked.assign(["p9","compact_smg"])
 scene.can_save=true
 if not await settings_smoke(scene):
  return
 if not await menu_and_journal_smoke(scene):
  return
 await capture("01-menu")
 scene.profile.checkpoint={}
 scene.build_world(false)
 await physics_frame
 await capture("02-hub")
 var hub_stages: Array=[]
 for body in scene.stations:
  hub_stages.append(body.get_meta("stage",0))
 if not check(not scene.in_run and not scene.practice_mode and scene.stations.size()==16 and hub_stages.count(108)==1,"Hub station regression: "+str(hub_stages)):
  return
 scene.build_world(true,42)
 await physics_frame
 await process_frame
 if not check(scene.remaining==6 and scene.visited.size()==1,"Floor startup"):
  return
 if not await graphics_settings_smoke(scene):
  return
 if not await expedition_hud_smoke(scene):
  return
 if not corridor_checks(scene,false):
  return
 await capture("03-start")
 # Walk through the first physical doorway via movement input (no teleport).
 Input.action_press("forward")
 Input.action_press("sprint")
 for i in range(180):
  await physics_frame
  if scene.visited.has(1):
   break
 Input.action_release("forward")
 Input.action_release("sprint")
 if not check(scene.visited.has(1),"Input traversal start to combat"):
  return
 await go(scene,5)
 await capture("04-shop")
 var credits: int=scene.run_state.credits
 if not check(scene.buy_offer(0) and scene.weapon.id=="compact_smg" and scene.run_state.credits<credits,"Blueprint integration"):
  return
 scene.run_state.credits=300
 if not check(scene.buy_offer(2),"Card integration"):
  return
 await go(scene,6,Vector3(3,0.1,2))
 await capture("05-wheel")
 if not check(scene.start_spin() and not scene.start_spin(),"Wheel integration"):
  return
 scene.advance_wheel(4.0)
 if not check(scene.fortune.pending==-1,"Wheel settlement"):
  return
 await go(scene,7,Vector3(3,0.1,1))
 await capture("06-cleanser")
 Effects.add_curse(scene.run_state,"burden")
 scene.apply_effects()
 scene.hp=81
 scene.armor=13
 scene.weapon.magazine=7
 scene.weapon.reserve=91
 if not check(not scene.request_exit(),"Premature exit blocked"):
  return
 for floor_index in range(1,4):
  if not await kill_rooms(scene):
   return
  var cards: Dictionary=scene.run_state.cards.duplicate()
  var curses: Dictionary=scene.run_state.curses.duplicate()
  var balance: int=scene.run_state.credits
  var hp: int=scene.hp
  var armor: int=scene.armor
  var magazine: int=scene.weapon.magazine
  var reserve: int=scene.weapon.reserve
  if not await use_exit(scene):
   return
  if floor_index<3:
   if not check(scene.sector==floor_index+1 and scene.visited.size()==1 and scene.remaining==6,"New floor reset"):
    return
   if not check(scene.run_state.cards==cards and scene.run_state.curses==curses and scene.run_state.credits==balance and scene.hp==hp and scene.armor==armor and scene.weapon.magazine==magazine and scene.weapon.reserve==reserve and scene.weapon.id=="compact_smg","Build carryover"):
    return
   if not corridor_checks(scene,false):
    return
   await capture("08-sector-%d"%scene.sector)
 if not check(scene.results_shown and scene.profile.xp==225 and scene.kills==21,"Final XP / kills: results=%s xp=%d kills=%d completed=%d sector=%d"%[str(scene.results_shown),scene.profile.xp,scene.kills,scene.completed_sectors,scene.sector]):
  return
 scene.finish_run(true)
 if not check(scene.profile.xp==225,"Duplicate reward"):
  return
 await capture("10-results")
 # Load actual saved profile with a fresh progression instance.
 var loaded=load("res://src/progression.gd").new()
 if not check(scene.store.load_profile(loaded) and loaded.xp==225,"Saved final XP"):
  return
 for suffix in ["",".bak",".tmp"]:
  var path: String=ProjectSettings.globalize_path(scene.store.path+suffix)
  if FileAccess.file_exists(path):
   DirAccess.remove_absolute(path)
 scene.build_world(true,42)
 await go(scene,1)
 var victim: Enemy
 for node in scene.world.get_children():
  if node is Enemy:
   node.set_physics_process(false)
   if victim==null:
    victim=node
 if not check(is_instance_valid(victim),"Input target"):
  return
 scene.player.position=scene.layout.center(1)+Vector3(0,0.1,4)
 scene.player.rotation.y=0
 scene.player.camera.rotation.x=-0.1
 scene.player.pitch=-0.1
 victim.position=scene.layout.center(1)+Vector3(0,0.1,0)
 await physics_frame
 await physics_frame
 var before_hp:=victim.hp
 Input.action_press("fire")
 await physics_frame
 await process_frame
 Input.action_release("fire")
 await physics_frame
 if not check(victim.hp==before_hp-24 and scene.weapon.magazine==11 and scene.shots_fired==1 and scene.shots_hit==1,"Actual input fire ray"):
  return
 Input.action_press("reload")
 await physics_frame
 await process_frame
 Input.action_release("reload")
 await physics_frame
 if not check(scene.weapon.reload_left>0,"Input reload"):
  return
 await capture("11-combat-input")
 # Ranged AI real attack resolution, controlled isolated placement.
 scene.build_world(true,42)
 await physics_frame
 var guard:=Enemy.new()
 guard.configure("guard",1)
 guard.target=scene.player
 scene.world.add_child(guard)
 guard.position=Vector3(0,0.1,-3)
 guard.set_physics_process(false)
 await physics_frame
 await physics_frame
 scene.hp=100
 scene.armor=0
 guard.begin_attack("shot",0.5)
 guard.resolve_attack()
 # Connect signal before actual attack for the next two checks.
 guard.strike.connect(scene.on_damage)
 guard.begin_attack("shot",0.5)
 guard.resolve_attack()
 if not check(scene.hp==86,"Ranged hit"):
  return
 guard.begin_attack("shot",0.5)
 scene.player.position.x=2.5
 await physics_frame
 await physics_frame
 guard.resolve_attack()
 if not check(scene.hp==86,"Locked aim dodge"):
  return
 scene.profile.checkpoint={}
 scene.build_world(false)
 if not check(scene.select_class("medic") and not scene.select_class("phantom"),"Class select / locked"):
  return
 var saved=load("res://src/progression.gd").new()
 if not check(scene.store.load_profile(saved) and saved.selected_class=="medic","Class persistence"):
  return
 await go_hub_terminal(scene)
 await capture("12-character-terminal")
 scene.build_world(true,42)
 await physics_frame
 if not check(scene.hp==110 and scene.armor==10 and not scene.select_class("operator"),"Medic base / run locked"):
  return
 scene.hp=50
 Input.action_press("ability")
 await physics_frame
 await process_frame
 Input.action_release("ability")
 await physics_frame
 if not check(scene.hp==94 and scene.ability.cooldown>0 and not scene.activate_ability(),"Medic Q / cooldown"):
  return
 Input.action_press("grenade")
 await physics_frame
 await process_frame
 Input.action_release("grenade")
 await physics_frame
 if not check(scene.ability.grenades==1 and scene.has_live_grenade(),"G grenade"):
  return
 await capture("13-ability-hud")
 scene.profile.checkpoint={}
 scene.build_world(false)
 if not check(scene.select_class("engineer"),"Engineer select"):
  return
 scene.build_world(true,42)
 await physics_frame
 if not check(scene.hp==90 and scene.armor==40 and is_equal_approx(scene.stats.technology,1.2),"Engineer base"):
  return
 if not check(scene.activate_ability(),"Turret deployment"):
  return
 var count:=0
 for node in scene.world.get_children():
  if node is Device:
   count+=1
 if not check(count==1 and not scene.activate_ability(),"One turret"):
  return
 # Exercise a device against a real collision target with an unobstructed ray.
 var turret: Device
 for node in scene.world.get_children():
  if node is Device:
   turret=node
 var dummy:=Enemy.new()
 dummy.target=scene.player
 scene.world.add_child(dummy)
 dummy.position=Vector3(0,0.1,-1.0)
 dummy.set_physics_process(false)
 await physics_frame
 await physics_frame
 var initial_hp:=dummy.hp
 turret.interval=0.0
 await physics_frame
 await physics_frame
 if not check(dummy.hp<initial_hp,"Turret causes actual damage"):
  return
 await capture("14-engineer-turret")
 # Controlled frag fixture: one target exposed, one behind solid geometry.
 scene.build_world(true,42)
 await physics_frame
 scene.player.position=Vector3(0,0.1,5)
 var exposed:=Enemy.new()
 exposed.target=scene.player
 scene.world.add_child(exposed)
 exposed.position=Vector3(-2,0.1,0)
 exposed.set_physics_process(false)
 var protected:=Enemy.new()
 protected.target=scene.player
 scene.world.add_child(protected)
 protected.position=Vector3(2,0.1,0)
 protected.set_physics_process(false)
 scene.box_at(Vector3(1,1.0,0),Vector3(0.3,2,2),Color(0.2,0.3,0.3))
 var frag:=Grenade.new()
 frag.owner_body=scene.player
 scene.world.add_child(frag)
 frag.position=Vector3(0,0.85,0)
 frag.set_physics_process(false)
 await physics_frame
 await physics_frame
 frag.explode()
 var after_blast:=exposed.hp
 frag.explode()
 if not check(after_blast<70 and exposed.hp==after_blast and protected.hp==70,"Frag LOS and single explosion"):
  return
 await process_frame
 scene.profile.checkpoint={}
 scene.build_world(false)
 if not check(scene.select_class("operator"),"Operator select"):
  return
 scene.build_world(true,42)
 await physics_frame
 if not check(scene.activate_ability() and is_equal_approx(scene.weapon.cadence_multiplier,1.35),"Operator overdrive"):
  return
 scene.ability.tick(6.0)
 scene.apply_effects()
 if not check(is_equal_approx(scene.weapon.cadence_multiplier,1.0) and scene.ability.cooldown>0,"Overdrive expiration"):
  return
 # Unlock all three advanced classes with a valid ordered research fixture.
 scene.profile.checkpoint={}
 scene.build_world(false)
 scene.profile.xp=1500
 for i in range(2):
  scene.profile.purchase(0)
 for i in range(4):
  scene.profile.purchase(1)
 for id in ["phantom","conductor","bastion"]:
  if not check(scene.unlock_class(id),"Advanced class research "+id):
   return
 if not check(not scene.unlock_class("phantom"),"No duplicate research"):
  return
 if not check(scene.select_class("phantom"),"Phantom selection"):
  return
 scene.build_world(true,42)
 await physics_frame
 await physics_frame
 scene.player.position=Vector3(0,0.1,3)
 scene.player.rotation.y=0
 await physics_frame
 var start_pos: Vector3=scene.player.position
 if not check(scene.activate_ability() and scene.player.position.distance_to(start_pos)>4.5,"Phantom actual dash"):
  return
 scene.ability.cooldown=0
 scene.box_at(scene.player.position+Vector3(0,0.9,-0.65),Vector3(3,2,0.3),Color.GRAY)
 await physics_frame
 await physics_frame
 if not check(not scene.activate_ability() and scene.ability.cooldown==0,"Dash wall blocked without cooldown"):
  return
 scene.profile.checkpoint={}
 scene.build_world(false)
 if not check(scene.select_class("conductor"),"Conductor selection"):
  return
 scene.build_world(true,42)
 await physics_frame
 if not check(not scene.activate_ability(),"Conductor no targets"):
  return
 var arc_target:=Enemy.new()
 arc_target.target=scene.player
 scene.world.add_child(arc_target)
 arc_target.position=Vector3(0,0.1,0)
 arc_target.set_physics_process(false)
 await physics_frame
 await physics_frame
 var activated: bool=scene.activate_ability()
 if not check(activated and arc_target.hp==12,"Conductor actual damage: activated=%s HP=%d" % [activated,arc_target.hp]):
  return
 scene.profile.checkpoint={}
 scene.build_world(false)
 if not check(scene.select_class("bastion"),"Bastion selection"):
  return
 scene.build_world(true,42)
 await physics_frame
 if not check(scene.hp==140 and scene.armor==60 and scene.activate_ability() and scene.shield==60,"Bastion shield"):
  return
 scene.on_damage(20)
 if not check(scene.shield==42 and scene.hp==140 and scene.armor==60,"Shield absorbs before armor"):
  return
 for i in range(500):
  await physics_frame
  if scene.ability.active_left<=0:
   break
 if not check(scene.shield==0 and scene.ability.cooldown>0,"Barrier expires"):
  return
 scene.run_state.cards["fortification"]=1
 scene.run_state.cards["composite"]=1
 scene.apply_effects()
 if not check(scene.max_hp==165 and scene.hp==165 and scene.armor==90,"New max stats"):
  return
 scene.hp=100
 scene.armor=20
 scene.apply_effects()
 if not check(scene.hp==100 and scene.armor==20,"Recalculation no refill"):
  return
 await capture("15-bastion-hud")
 var class_saved=load("res://src/progression.gd").new()
 if not check(scene.store.load_profile(class_saved) and class_saved.selected_class=="bastion" and class_saved.class_unlocks.size()==3,"Advanced class profile roundtrip"):
  return
 # Movement, aim, pause and technical gun view regression.
 scene.build_world(true,42)
 await physics_frame
 await physics_frame
 Input.action_press("crouch")
 for i in range(20):
  await physics_frame
 if not check(scene.player.crouched and scene.player.camera.position.y<1.1,"Crouch input"):
  return
 scene.box_at(scene.player.position+Vector3(0,1.55,0),Vector3(2,0.2,2),Color.GRAY)
 await physics_frame
 Input.action_release("crouch")
 await physics_frame
 await physics_frame
 if not check(scene.player.crouched,"Cannot stand beneath obstruction"):
  return
 scene.player.position.x=3
 await physics_frame
 await physics_frame
 if not check(not scene.player.crouched,"Stand after clearing obstacle"):
  return
 Input.action_press("aim")
 for i in range(20):
  await physics_frame
 if not check(scene.player.aiming and scene.player.camera.fov<60.0,"ADS input and FOV"):
  return
 await capture("16-aim")
 Input.action_release("aim")
 for i in range(20):
  await physics_frame
 if not check(not scene.player.aiming and scene.player.camera.fov>70.0,"ADS release"):
  return
 var previous_elapsed: float=scene.elapsed
 scene.set_paused(true)
 for i in range(10):
  await physics_frame
 if not check(scene.paused and not scene.player.active and scene.elapsed==previous_elapsed,"Pause freezes simulation"):
  return
 await capture("17-pause")
 scene.set_paused(false)
 await physics_frame
 await physics_frame
 if not check(not scene.paused and scene.player.active and scene.elapsed>previous_elapsed,"Resume simulation"):
  return
 if not check(is_instance_valid(scene.weapon_view) and scene.weapon_view.weapon_id==scene.weapon.id,"Technical weapon view"):
  return
 # Controlled navigation: actor has seen player, obstacle interrupts LOS.
 scene.build_world(true,42)
 await physics_frame
 await physics_frame
 scene.player.position=Vector3(3,0.1,0)
 scene.box_at(Vector3(0,1,0),Vector3(1,2,4),Color.GRAY)
 var navigator:=Enemy.new()
 navigator.target=scene.player
 navigator.confined=true
 navigator.room_center=Vector3.ZERO
 navigator.navigation=load("res://src/room_navigation.gd").new(Vector3.ZERO,[Rect2(-0.5,-2,1,4)])
 navigator.memory=5.0
 navigator.last_seen=scene.player.position
 scene.world.add_child(navigator)
 navigator.position=Vector3(-3,0.1,0)
 for i in range(240):
  await physics_frame
  if navigator.position.x>0.8:
   break
 if not check(navigator.position.x>0.8,"AI route around obstacle: "+str(navigator.position)):
  return
 await capture("18-navigation")
 # Shield elite absorbs damage; status cancels attack.
 var elite:=Enemy.new()
 elite.target=scene.player
 elite.set_elite("shielded")
 scene.world.add_child(elite)
 elite.position=Vector3(-4,0.1,-4)
 elite.set_physics_process(false)
 elite.hurt(30)
 if not check(elite.hp==70 and elite.elite_shield==10,"Elite shield"):
  return
 elite.begin_attack("melee",1.0)
 elite.apply_status("stun",2.0)
 if not check(elite.windup==0 and elite.stun_left==2.0,"Stun interrupts"):
  return
 # Test grenade research and all effect families in a controlled room.
 scene.profile.checkpoint={}
 scene.build_world(false)
 scene.profile.xp=2000
 for i in range(7):
  if not check(scene.research_grenade(),"Grenade research "+str(i)):
   return
 scene.build_world(true,42)
 await physics_frame
 scene.player.position=Vector3(0,0.1,4)
 var subject:=Enemy.new()
 subject.configure("drone",1)
 subject.target=scene.player
 scene.world.add_child(subject)
 subject.position=Vector3(0,0.1,-2)
 subject.set_physics_process(false)
 await physics_frame
 await physics_frame
 for kind in ["flash","fire","scan","cryo","emp","gravity","smoke"]:
  var item:=Grenade.new()
  item.kind=kind
  item.owner_body=scene.player
  scene.world.add_child(item)
  item.position=Vector3(0,0.65,0)
  item.set_physics_process(false)
  await physics_frame
  await physics_frame
  var prior_hp:=subject.hp
  var prior_pos:=subject.position
  item.explode()
  match kind:
   "flash":
    if not check(subject.stun_left>=2.5,"Flash effect"):
     return
   "fire":
    if not check(subject.burn_left>0 and subject.burn_damage>0,"Fire effect"):
     return
   "scan":
    if not check(subject.reveal_left>0,"Scan effect"):
     return
   "cryo":
    if not check(subject.slow_left>0 and subject.hp<prior_hp,"Cryo effect"):
     return
   "emp":
    if not check(subject.stun_left>=4 and subject.hp<prior_hp,"EMP effect"):
     return
   "gravity":
    if not check(subject.position.distance_to(prior_pos)>0.5,"Gravity movement"):
     return
   "smoke":
    if not check(subject.smoke_blocks(Vector3(0,0.65,-4),Vector3(0,0.65,4)),"Smoke blocks vision"):
     return
  await process_frame
 for i in range(24):
  await physics_frame
 await capture("19-grenade-smoke")
 subject.burn_left=0
 subject.burn_damage=50
 subject.apply_status("burn",2.0,7)
 if not check(subject.burn_damage==7,"Expired burn power must not carry over"):
  return
 if not check(scene.grenade_options.size()==8 and scene.grenade_kind=="frag","Unlocked grenade pool"):
  return
 Input.action_press("grenade_cycle")
 await physics_frame
 await process_frame
 Input.action_release("grenade_cycle")
 await physics_frame
 if not check(scene.grenade_kind=="flash","H cycles grenade"):
  return
 # Pulse through actual game fire input. A stationary target in open LOS.
 scene.build_world(true,42)
 await physics_frame
 await physics_frame
 scene.player.position=Vector3(0,0.1,4)
 scene.player.pitch=-0.08
 scene.player.camera.rotation.x=-0.08
 var pulse_target:=Enemy.new()
 pulse_target.hp=180
 pulse_target.target=scene.player
 scene.world.add_child(pulse_target)
 pulse_target.position=Vector3(0,0.1,-3)
 pulse_target.set_physics_process(false)
 scene.weapon.equip("pulse")
 scene.weapon.tick(1.0)
 scene.weapon_view.equip("pulse")
 await physics_frame
 await physics_frame
 Input.action_press("fire")
 await physics_frame
 await process_frame
 Input.action_release("fire")
 if not check(pulse_target.hp==180 and scene.shots_fired==1 and scene.shots_hit==0,"Pulse does not hit instantly"):
  return
 for i in range(40):
  await physics_frame
  if scene.shots_hit>0:
   break
 if not check(pulse_target.hp==95 and scene.shots_hit==1 and scene.weapon.magazine==7,"Pulse actual impact"):
  return
 await capture("20-pulse")
 # A wall prevents a second pulse from reaching the same target.
 scene.box_at(Vector3(0,1.5,0),Vector3(3,3,0.25),Color.GRAY)
 scene.weapon.tick(2.0)
 scene.player.recoil_offset=0
 scene.player.camera.rotation.x=-0.08
 await physics_frame
 await physics_frame
 Input.action_press("fire")
 await physics_frame
 await process_frame
 Input.action_release("fire")
 for i in range(40):
  await physics_frame
 if not check(pulse_target.hp==95 and scene.shots_hit==1 and scene.shots_fired==2,"Pulse wall occlusion"):
  return
 # Real cleanser interaction: locked curse cannot be bought out before both Lock copies.
 scene.build_world(true,42)
 scene.run_state.credits=500
 scene.run_state.cards={"red_deck":1}
 scene.run_state.curses={"lock":2,"mirror":1,"inflation":1}
 scene.apply_effects()
 await go(scene,7,Vector3(3,0.1,-1.1))
 scene.player.pitch=-0.25
 scene.player.camera.rotation.x=-0.25
 await physics_frame
 await physics_frame
 scene.cleanse_index=1
 if not check(scene.selected_curse()=="mirror" and scene.stats.luck==-50,"Locked curse fixture"):
  return
 Input.action_press("interact")
 await physics_frame
 await process_frame
 Input.action_release("interact")
 await physics_frame
 if not check(scene.run_state.credits==500 and Effects.count(scene.run_state,"mirror")==1,"Lock rejects real E"):
  return
 scene.cleanse_index=0
 for i in range(4):
  Input.action_press("interact")
  await physics_frame
  await process_frame
  Input.action_release("interact")
  await physics_frame
 if not check(scene.run_state.curses.is_empty() and scene.run_state.credits==240 and scene.stats.luck==0 and is_equal_approx(scene.stats.damage,1.0),"E cleanses all copies with correct price and stat update"):
  return
 # Physical free card selection through E; group closes atomically.
 scene.build_world(true,42)
 await go(scene,8,Vector3(-4.5,0.1,5.5))
 scene.player.pitch=-0.16
 scene.player.camera.rotation.x=-0.16
 await physics_frame
 await physics_frame
 await capture("21-card-choice")
 var choice_hit: Dictionary=scene.ray(2.5)
 if not check(not choice_hit.is_empty() and choice_hit.collider.get_meta("stage",0)==-20,"Free card pedestal ray"):
  return
 Input.action_press("interact")
 await physics_frame
 await process_frame
 Input.action_release("interact")
 await physics_frame
 if not check(scene.card_choice.resolved and scene.card_choice.selected==0 and not scene.claim_choice(1),"E chooses exactly one card"):
  return
 scene.run_state.cards={"fire_rounds":5,"cryo_rounds":5,"thermal_shock":1,"reserve":1,"regeneration":1,"second_wind":1}
 scene.apply_effects()
 if not check(scene.ability.grenade_capacity==3 and scene.ability.grenades==3,"Reserve integration"):
  return
 scene.hp=40
 scene.regen_delay=0
 scene.update_regeneration(1.0)
 if not check(scene.hp>40,"Safe room regeneration"):
  return
 scene.toggle_build()
 await process_frame
 if not check(scene.paused and is_instance_valid(scene.build_overlay),"Build dossier opens"):
  return
 await capture("22-build-dossier")
 var tab:=InputEventKey.new()
 tab.physical_keycode=KEY_TAB
 tab.keycode=KEY_TAB
 tab.pressed=true
 Input.parse_input_event(tab)
 await process_frame
 if not check(not scene.paused and scene.build_overlay==null,"Tab closes dossier"):
  return
 scene.toggle_build()
 var escape:=InputEventKey.new()
 escape.keycode=KEY_ESCAPE
 escape.pressed=true
 Input.parse_input_event(escape)
 await process_frame
 if not check(not scene.paused and scene.build_overlay==null,"Escape closes dossier"):
  return
 # Guaranteed elemental effects on a controlled live target and delayed projectile.
 scene.build_world(true,42)
 scene.run_state.cards={"fire_rounds":5,"cryo_rounds":5,"thermal_shock":1}
 scene.apply_effects()
 scene.player.position=Vector3(0,0.1,4)
 scene.player.pitch=-0.08
 scene.player.camera.rotation.x=-0.08
 var elemental:=Enemy.new()
 elemental.hp=400
 elemental.target=scene.player
 scene.world.add_child(elemental)
 elemental.position=Vector3(0,0.1,-3)
 elemental.set_physics_process(false)
 await physics_frame
 await physics_frame
 scene.card_events.begin_shot()
 if not check(scene.hit_with_cards(elemental,20) and elemental.burn_left>0 and elemental.slow_left>0 and elemental.hp==380,"Live hit applies fire and cryo"):
  return
 scene.card_events.begin_shot()
 if not check(scene.hit_with_cards(elemental,20) and elemental.hp==355,"Thermal shock bonus"):
  return
 scene.weapon.equip("pulse")
 scene.weapon.tick(1.0)
 scene.weapon_view.equip("pulse")
 elemental.burn_left=0
 elemental.slow_left=0
 Input.action_press("fire")
 await physics_frame
 await process_frame
 Input.action_release("fire")
 for i in range(40):
  await physics_frame
  if scene.shots_hit>0:
   break
 if not check(scene.shots_hit==1 and elemental.burn_left>0 and elemental.slow_left>0,"Pulse carries elemental effects"):
  return
 scene.run_state.cards["second_wind"]=1
 scene.hp=1
 scene.armor=0
 scene.shield=0
 scene.on_damage(100)
 if not check(not scene.ended and scene.run_state.second_wind_used and scene.hp>0,"Second wind first lethal hit"):
  return
 scene.on_damage(10000)
 await process_frame
 if not check(scene.ended and scene.results_shown,"Second wind only once"):
  return
 # Physical card workshop and saved pool; actual E and animated gate.
 scene.profile.checkpoint={}
 scene.build_world(false)
 scene.profile.xp=1000
 scene.profile.card_level=0
 scene.player.position=Vector3(-9,0.1,7.5)
 scene.player.rotation.y=PI
 scene.player.pitch=-0.25
 scene.player.camera.rotation.x=-0.25
 await physics_frame
 await physics_frame
 await capture("23-card-workshops")
 var research_hit: Dictionary=scene.ray(2.5)
 if not check(not research_hit.is_empty() and research_hit.collider.get_meta("stage",0)==100,"Workshop ray"):
  return
 if not check(scene.card_gates[1].position.y<2 and not scene.research_card(1),"Locked gate and purchase"):
  return
 for i in range(4):
  Input.action_press("interact")
  await physics_frame
  await process_frame
  Input.action_release("interact")
  await physics_frame
 if not check(scene.profile.card_level==4 and scene.profile.xp==900,"E research / debit"):
  return
 for i in range(60):
  await physics_frame
 if not check(scene.card_gates[1].position.y>4.4,"Next card garage opens"):
  return
 scene.player.position=Vector3(-4.5,0.1,3.8)
 scene.player.rotation.y=PI
 scene.player.pitch=0
 scene.player.camera.rotation.x=0
 await physics_frame
 await physics_frame
 await capture("24-card-workshop-open")
 var research_loaded=load("res://src/progression.gd").new()
 if not check(scene.store.load_profile(research_loaded) and research_loaded.card_level==4,"Card research saved"):
  return
 var old_path: String=scene.store.path
 scene.store.path="user://missing-directory/profile.cfg"
 if not check(not scene.research_card(1) and scene.profile.card_level==4 and scene.profile.xp==900,"Failed card save rolls back"):
  return
 scene.store.path=old_path
 scene.build_world(true,42)
 await physics_frame
 if not check(scene.run_state.allowed_cards.size()==14 and "vampirism" in scene.run_state.allowed_cards and not "second_wind" in scene.run_state.allowed_cards and not scene.research_card(1),"Expedition pool snapshot"):
  return
 # Economy and location research, physical purchase, actual bonus cache and no double claims.
 scene.profile.checkpoint={}
 scene.build_world(false)
 scene.profile.xp=1000
 scene.profile.economy_level=0
 scene.profile.location_level=0
 scene.player.position=Vector3(-7,0.1,6.3)
 scene.player.rotation.y=0
 scene.player.pitch=-0.25
 scene.player.camera.rotation.x=-0.25
 await physics_frame
 await physics_frame
 var meta_hit: Dictionary=scene.ray(2.5)
 if not check(not meta_hit.is_empty() and meta_hit.collider.get_meta("stage",0)==105,"Economy terminal ray"):
  return
 Input.action_press("interact")
 await physics_frame
 await process_frame
 Input.action_release("interact")
 await physics_frame
 if not check(scene.profile.economy_level==1 and scene.profile.xp==950,"Economy E purchase"):
  return
 for i in range(3):
  if not check(scene.research_meta(true),"Location purchase"):
   return
 scene.build_world(true,42)
 await physics_frame
 if not check(scene.run_state.credits==110 and scene.run_state.location_level==3 and scene.pedestals.size()==8,"Meta snapshot and physical bundle"):
  return
 await go(scene,5,Vector3(0,0.1,5.8))
 scene.player.pitch=-0.16
 scene.player.camera.rotation.x=-0.16
 await physics_frame
 await physics_frame
 await capture("25-supply-bundle")
 var bundle_hit: Dictionary=scene.ray(2.5)
 if not check(not bundle_hit.is_empty() and bundle_hit.collider.get_meta("stage",0)==-14,"Supply bundle ray"):
  return
 scene.hp=40
 var old_ammo: int=scene.weapon.reserve
 Input.action_press("interact")
 await physics_frame
 await process_frame
 Input.action_release("interact")
 await physics_frame
 if not check(scene.hp>40 and scene.weapon.reserve==old_ammo+24 and scene.run_state.credits==65 and not scene.buy_offer(4),"Bundle grants supplies once"):
  return
 if not check(scene.shop.reroll() and scene.run_state.credits==45,"Researched reroll"):
  return
 scene.refresh_shop()
 await go(scene,1)
 for node in scene.world.get_children():
  if node is Enemy and node.room_center==scene.layout.center(1):
   node.hurt(1000)
 await process_frame
 await physics_frame
 if not check(scene.bonus_caches.has(1),"Location bonus cache"):
  return
 var bonus: Cache=scene.bonus_caches[1]
 var old_balance: int=scene.run_state.credits
 if not check(scene.claim_cache(bonus) and scene.run_state.credits==old_balance+40 and not scene.claim_cache(bonus),"Bonus cache once"):
  return
 # Remaining location research and physical starter/cache integration.
 scene.profile.checkpoint={}
 scene.build_world(false)
 scene.profile.xp=1000
 for i in range(3):
  if not check(scene.research_meta(true),"Later location research"):
   return
 scene.build_world(true,42)
 await go(scene,0,Vector3(3,0.1,-1.1))
 scene.player.pitch=-0.16
 scene.player.camera.rotation.x=-0.16
 await physics_frame
 await physics_frame
 if not check(scene.run_state.location_level==6 and not scene.starter_offer.is_empty(),"Starter available"):
  return
 await capture("26-starting-blueprint")
 var start_hit: Dictionary=scene.ray(2.5)
 if not check(not start_hit.is_empty() and start_hit.collider.get_meta("stage",0)==-25,"Starter ray"):
  return
 var initial_credits: int=scene.run_state.credits
 Input.action_press("interact")
 await physics_frame
 await process_frame
 Input.action_release("interact")
 await physics_frame
 if not check(scene.run_state.starter_claimed and scene.weapon.id==scene.starter_offer and scene.run_state.credits==initial_credits and not scene.claim_starter_blueprint(),"Free starter once"):
  return
 await go(scene,8,Vector3(0,0.1,-1.1))
 scene.player.pitch=-0.25
 scene.player.camera.rotation.x=-0.25
 await physics_frame
 await physics_frame
 var extra_hit: Dictionary=scene.ray(2.5)
 if not check(not extra_hit.is_empty() and extra_hit.collider==scene.extra_cache,"Extra cache ray"):
  return
 var reserve_before: int=scene.weapon.reserve
 Input.action_press("interact")
 await physics_frame
 await process_frame
 Input.action_release("interact")
 await physics_frame
 if not check(scene.extra_cache.claimed and scene.weapon.reserve==reserve_before+24 and not scene.claim_cache(scene.extra_cache),"Extra supplies once"):
  return
 await go(scene,5,Vector3(4,0.1,5.8))
 scene.player.pitch=-0.25
 scene.player.camera.rotation.x=-0.25
 await physics_frame
 await physics_frame
 Input.action_press("cycle")
 await physics_frame
 await process_frame
 Input.action_release("cycle")
 await physics_frame
 if not check(scene.shop.category==1,"Category via T"):
  return
 Input.action_press("cycle")
 await physics_frame
 await process_frame
 Input.action_release("cycle")
 await physics_frame
 if not check(scene.shop.category==2,"Card category via T"):
  return
 Input.action_press("interact")
 await physics_frame
 await process_frame
 Input.action_release("interact")
 await physics_frame
 if not check(scene.shop.revision==1,"Reroll via E"):
  return
 for i in range(4):
  if not check(scene.shop.offers[i].kind=="card","Actual card assortment"):
   return
 await capture("27-category-reroll")
 # Medical and analyzer real E interactions.
 scene.build_world(true,42)
 scene.run_state.credits=500
 await go(scene,7,Vector3(0,0.1,4.8))
 scene.player.pitch=-0.25
 scene.player.camera.rotation.x=-0.25
 await physics_frame
 await physics_frame
 await capture("28-service-lab")
 var service_hit: Dictionary=scene.ray(2.5)
 if not check(not service_hit.is_empty() and service_hit.collider.get_meta("stage",0)==-34,"Medical service ray"):
  return
 Input.action_press("interact")
 await physics_frame
 await process_frame
 Input.action_release("interact")
 await physics_frame
 if not check(scene.run_state.credits==500 and not scene.services.used.has("medical"),"Full HP rejects E"):
  return
 scene.hp=40
 Input.action_press("interact")
 await physics_frame
 await process_frame
 Input.action_release("interact")
 await physics_frame
 if not check(scene.hp==65 and scene.run_state.credits==470 and not scene.use_service("medical"),"Medical service E once"):
  return
 scene.run_state.cards={"damage":1}
 scene.apply_effects()
 if not check(scene.use_service("duplicate") and scene.run_state.cards.damage==2 and is_equal_approx(scene.stats.damage,1.3),"Duplicate applies stats"):
  return
 await go(scene,7,Vector3(-4,0.1,-1.2))
 scene.player.pitch=-0.25
 scene.player.camera.rotation.x=-0.25
 await physics_frame
 await physics_frame
 var recycle_hit: Dictionary=scene.ray(2.5)
 if not check(not recycle_hit.is_empty() and recycle_hit.collider.get_meta("stage",0)==-31,"Recycler ray"):
  return
 var before_recycle: int=scene.run_state.credits
 Input.action_press("interact")
 await physics_frame
 await process_frame
 Input.action_release("interact")
 await physics_frame
 if not check(scene.confirmation_left>0 and scene.run_state.cards.damage==2 and scene.run_state.credits==before_recycle,"First E only previews"):
  return
 scene.player.rotation.y=PI
 await physics_frame
 await physics_frame
 if not check(scene.confirmation_left==0 and scene.run_state.cards.damage==2,"Look away cancels confirmation"):
  return
 scene.player.rotation.y=0
 await physics_frame
 await physics_frame
 for i in range(2):
  Input.action_press("interact")
  await physics_frame
  await process_frame
  Input.action_release("interact")
  await physics_frame
 if not check(scene.services.used.has("recycle") and scene.run_state.cards.damage==1 and scene.run_state.credits==before_recycle+22 and is_equal_approx(scene.stats.damage,1.15),"Two E recycle removes stats once"):
  return
 await go(scene,8,Vector3(-4.5,0.1,0.1))
 scene.player.pitch=-0.25
 scene.player.camera.rotation.x=-0.25
 await physics_frame
 await physics_frame
 var analyzer_hit: Dictionary=scene.ray(2.5)
 if not check(not analyzer_hit.is_empty() and analyzer_hit.collider.get_meta("stage",0)==-30,"Analyzer ray"):
  return
 Input.action_press("interact")
 await physics_frame
 await process_frame
 Input.action_release("interact")
 await physics_frame
 if not check(not scene.card_choice.offers[2].hidden and scene.card_choice.describe(2).contains("Curse:"),"Analyzer E reveals curse"):
  return
 await capture("29-analyzer")
 await go(scene,8,Vector3(2,0.1,5.3))
 scene.player.pitch=-0.16
 scene.player.camera.rotation.x=-0.16
 await physics_frame
 await physics_frame
 var revealed_hit: Dictionary=scene.ray(2.5)
 if not check(not revealed_hit.is_empty() and revealed_hit.collider.get_meta("stage",0)==-22 and scene.prompt.text.contains("Curse:"),"Revealed risk visible at pedestal"):
  return
 await capture("30-revealed-risk")
 # New shop offers and portable deployment.
 scene.build_world(true,42)
 scene.run_state.credits=500
 await go(scene,5,Vector3(-4.5,0.1,-2.2))
 scene.player.pitch=-0.16
 scene.player.camera.rotation.x=-0.16
 await physics_frame
 await physics_frame
 var gun_hit: Dictionary=scene.ray(2.5)
 if not check(not gun_hit.is_empty() and gun_hit.collider.get_meta("stage",0)==-10,"Weapon comparison ray"):
  return
 var old_gun: String=scene.weapon.id
 Input.action_press("interact")
 await physics_frame
 await process_frame
 Input.action_release("interact")
 await physics_frame
 if not check(scene.weapon.id==old_gun and scene.run_state.credits==500 and scene.confirmation_left>0,"Weapon confirmation first E"):
  return
 await capture("31-weapon-comparison")
 Input.action_press("interact")
 await physics_frame
 await process_frame
 Input.action_release("interact")
 await physics_frame
 if not check(scene.weapon.id!=old_gun and scene.run_state.credits==420,"Weapon confirmation second E"):
  return
 await go(scene,5,Vector3(-2.2,0.1,3.9))
 scene.player.pitch=-0.16
 scene.player.camera.rotation.x=-0.16
 await physics_frame
 await physics_frame
 var mystery_index: int=5
 var mystery_hit: Dictionary=scene.ray(2.5)
 if not check(not mystery_hit.is_empty() and mystery_hit.collider.get_meta("stage",0)==-10-mystery_index,"Mystery pedestal ray"):
  return
 await capture("32-mystery-shop")
 for i in range(2):
  Input.action_press("interact")
  await physics_frame
  await process_frame
  Input.action_release("interact")
  await physics_frame
 if not check(scene.shop.offers[mystery_index].sold and scene.run_state.credits==370,"Mystery actual purchase"):
  return
 await go(scene,5,Vector3(2.2,0.1,3.9))
 scene.player.pitch=-0.16
 scene.player.camera.rotation.x=-0.16
 await physics_frame
 await physics_frame
 var device_hit: Dictionary=scene.ray(2.5)
 if not check(not device_hit.is_empty() and device_hit.collider.get_meta("stage",0)==-16,"Portable pedestal ray"):
  return
 await capture("34-portable-offer")
 Input.action_press("interact")
 await physics_frame
 await process_frame
 Input.action_release("interact")
 await physics_frame
 if not check(scene.run_state.portable_charges==1 and scene.shop.offers[6].sold and not scene.deploy_portable(),"Portable E purchase and safe room restriction"):
  return
 await go(scene,5,Vector3(2.2,0.1,-0.3))
 scene.player.pitch=-0.16
 scene.player.camera.rotation.x=-0.16
 await physics_frame
 await physics_frame
 var kit_hit: Dictionary=scene.ray(2.5)
 if not check(not kit_hit.is_empty() and kit_hit.collider.get_meta("stage",0)==-17,"Medical pedestal ray"):
  return
 await capture("35-medical-offer")
 var before_kit: int=scene.run_state.credits
 Input.action_press("interact")
 await physics_frame
 await process_frame
 Input.action_release("interact")
 await physics_frame
 if not check(not scene.shop.offers[7].sold and scene.run_state.credits==before_kit,"Medical full E rejects"):
  return
 scene.hp=40
 Input.action_press("interact")
 await physics_frame
 await process_frame
 Input.action_release("interact")
 await physics_frame
 if not check(scene.shop.offers[7].sold and scene.hp==65 and scene.run_state.credits==before_kit-30,"Medical shop E integration"):
  return
 await go(scene,1,Vector3(0,0.1,3))
 var turret_target: Enemy
 for node in scene.world.get_children():
  if node is Enemy and node.room_center==scene.layout.center(1):
   node.set_physics_process(false)
   if turret_target==null:
    turret_target=node
 if not check(is_instance_valid(turret_target),"Turret turret_target fixture"):
  return
 turret_target.global_position=scene.layout.center(1)+Vector3(2,0.1,4.2)
 var target_hp: int=turret_target.hp
 scene.player.rotation.y=PI
 await physics_frame
 await physics_frame
 Input.action_press("deploy")
 await physics_frame
 await process_frame
 Input.action_release("deploy")
 await physics_frame
 if not check(scene.run_state.portable_charges==0 and not scene.deploy_portable(),"Portable deployment via J once"):
  return
 var ticks:=0
 while turret_target.hp==target_hp and ticks<90:
  await physics_frame
  ticks+=1
 if not check(turret_target.hp<target_hp,"Purchased turret actual damage"):
  return
 scene.player.position=scene.layout.center(1)+Vector3(0,0.1,1.8)
 scene.player.pitch=-0.17
 scene.player.camera.rotation.x=-0.17
 await physics_frame
 await physics_frame
 await capture("33-portable-device")
 # Support devices: actual shop transaction, safe checkpoint, J and real effects.
 scene.profile.grenade_level=6
 scene.build_world(true,42)
 if not check(scene.run_state.portable_unlocked and scene.run_state.portable_tier==3,"Device tier derived from research"):
  return
 scene.run_state.credits=500
 scene.shop.revision=1
 scene.shop.generate()
 scene.refresh_shop()
 var support_index: int=scene.shop.offers.size()-2
 if not check(scene.shop.offers[support_index].id=="portable_scanner" and scene.buy_offer(support_index),"Scanner shop integration"):
  return
 await go(scene,5,Vector3(0,0.1,3))
 for frame in range(12): await physics_frame
 if not check(scene.save_safe_checkpoint() and scene.profile.checkpoint.portable_id=="portable_scanner","Scanner inventory checkpoint"):
  return
 var scanner_cp: Dictionary=scene.profile.checkpoint.duplicate(true)
 scene.show_menu()
 scene.build_world(true,-1,false,scanner_cp)
 if not check(scene.run_state.portable_id=="portable_scanner" and scene.run_state.portable_charges==1 and scene.shop.offers[support_index].sold,"Scanner and sold stock restored"):
  return
 await go(scene,1,Vector3(0,0.1,3))
 var scanned: Enemy
 for node in scene.world.get_children():
  if node is Enemy and node.room_center==scene.layout.center(1):
   node.set_physics_process(false)
   if scanned==null: scanned=node
 if not check(is_instance_valid(scanned),"Scanner target"):
  return
 scanned.global_position=scene.layout.center(1)+Vector3(3,0.1,-3)
 scene.player.rotation.y=PI
 await physics_frame
 Input.action_press("deploy")
 await physics_frame
 await process_frame
 Input.action_release("deploy")
 for frame in range(8): await physics_frame
 if not check(scanned.reveal_left>0 and scene.run_state.portable_charges==0 and not scene.deploy_portable(),"Scanner actually reveals enemy and consumes one charge"):
  return
 var scanner_device: Device
 for node in scene.world.get_children():
  if node is Device and node.kind=="portable_scanner": scanner_device=node
 if not check(is_instance_valid(scanner_device),"Physical scanner spawned"):
  return
 scanner_device.life=0.001
 await physics_frame
 await process_frame
 if not check(not is_instance_valid(scanner_device),"Scanner expires"):
  return
 scene.build_world(true,42)
 scene.run_state.credits=500
 scene.shop.revision=2
 scene.shop.generate()
 scene.refresh_shop()
 support_index=scene.shop.offers.size()-2
 if not check(scene.shop.offers[support_index].id=="portable_medic" and scene.buy_offer(support_index),"Medical beacon shop integration"):
  return
 await go(scene,1,Vector3(0,0.1,3))
 for node in scene.world.get_children():
  if node is Enemy: node.set_physics_process(false)
 scene.hp=40
 scene.player.rotation.y=PI
 await physics_frame
 if not check(scene.deploy_portable(),"Medical beacon deploy"):
  return
 var med_device: Device
 for node in scene.world.get_children():
  if node is Device and node.kind=="portable_medic": med_device=node
 for frame in range(8): await physics_frame
 if not check(is_instance_valid(med_device) and scene.hp>40 and scene.run_state.portable_charges==0,"Medical beacon heals actual player"):
  return
 await go(scene,0)
 var distant_hp: int=scene.hp
 med_device.interval=0
 for frame in range(8): await physics_frame
 if not check(scene.hp==distant_hp,"Medical beacon cannot heal through rooms"):
  return
 # Physical barrier: paid stock, safe-room refusal, doorway refusal, collision and cleanup.
 scene.profile.grenade_level=7
 scene.build_world(true,42)
 scene.run_state.credits=500
 scene.shop.revision=3
 scene.shop.generate()
 scene.refresh_shop()
 support_index=scene.shop.offers.size()-2
 if not check(scene.run_state.portable_tier==4 and scene.shop.offers[support_index].id=="portable_barrier" and scene.buy_offer(support_index) and not scene.deploy_portable(),"Barrier research and purchase"):
  return
 var barrier_center: Vector3=scene.layout.center(1)
 var arena_half: Vector2=scene.layout.module(1).half
 await go(scene,1,Vector3(0,0.1,arena_half.y-3.0))
 for node in scene.world.get_children():
  if node is Enemy:
   node.set_physics_process(false)
 scene.player.rotation.y=PI
 for frame in range(12): await physics_frame
 if not check(not scene.deploy_portable() and scene.run_state.portable_charges==1,"Barrier rejects doorway placement without consumption"):
  return
 await go(scene,1,Vector3(0,0.1,1.0))
 scene.player.rotation.y=PI
 for frame in range(12): await physics_frame
 Input.action_press("deploy")
 await physics_frame
 await process_frame
 Input.action_release("deploy")
 for frame in range(8): await physics_frame
 var placed_barrier: Device
 for node in scene.world.get_children():
  if node is Device and node.kind=="portable_barrier": placed_barrier=node
 if not check(is_instance_valid(placed_barrier) and scene.run_state.portable_charges==0 and not scene.deploy_portable(),"Barrier deploy J once: "+scene.status):
  return
 var barrier_id: int=placed_barrier.get_instance_id()
 var room_nav=scene.navigation_rooms[1]
 var wall_pos: Vector3=placed_barrier.global_position
 var wall_start: Vector3=wall_pos+Vector3(0,0.06,-1.1)
 var wall_motion:=Vector3(0,0,2.2)
 var barrier_ray:=PhysicsRayQueryParameters3D.create(wall_pos+Vector3(0,0.85,-1.1),wall_pos+Vector3(0,0.85,1.1))
 barrier_ray.exclude=[scene.player.get_rid()]
 var wall_hit: Dictionary=scene.player.get_world_3d().direct_space_state.intersect_ray(barrier_ray)
 if not check(not wall_hit.is_empty() and wall_hit.collider==placed_barrier.barrier_body and scene.player.test_move(Transform3D(Basis.IDENTITY,wall_start),wall_motion,null,0.001) and room_nav.temporary.has(barrier_id),"Barrier blocks real ray and player sweep, registers navigation"):
  return
 placed_barrier.life=0.001
 for frame in range(4): await physics_frame
 await process_frame
 if not check(not is_instance_valid(placed_barrier) and not room_nav.temporary.has(barrier_id) and not scene.player.test_move(Transform3D(Basis.IDENTITY,wall_start),wall_motion,null,0.001),"Barrier expiry restores collision and navigation"):
  return
 # Experimental relay: preserved purchased kind, actual LOS pulse, repeated ticks and cover.
 scene.profile.grenade_level=8
 scene.build_world(true,42)
 scene.run_state.credits=500
 scene.shop.revision=4
 scene.shop.generate()
 scene.refresh_shop()
 support_index=scene.shop.offers.size()-2
 if not check(scene.run_state.portable_tier==5 and scene.shop.offers[support_index].id=="portable_emp" and scene.buy_offer(support_index),"Experimental relay shop"):
  return
 await go(scene,5,Vector3(0,0.1,3))
 for frame in range(12): await physics_frame
 if not check(scene.save_safe_checkpoint() and scene.profile.checkpoint.portable_id=="portable_emp","Relay safe inventory checkpoint"):
  return
 var emp_cp: Dictionary=scene.profile.checkpoint.duplicate(true)
 scene.show_menu()
 scene.build_world(true,-1,false,emp_cp)
 if not check(scene.run_state.portable_id=="portable_emp" and scene.run_state.portable_charges==1 and scene.shop.offers[support_index].sold,"Relay inventory and stock restore"):
  return
 await go(scene,1,Vector3(0,0.1,3))
 var relay_targets: Array[Enemy]=[]
 for node in scene.world.get_children():
  if node is Enemy and node.room_center==scene.layout.center(1):
   node.set_physics_process(false)
   relay_targets.append(node)
 if not check(relay_targets.size()==2,"Relay visible and occluded target fixtures"):
  return
 var relay_center: Vector3=scene.layout.center(1)
 relay_targets[0].global_position=relay_center+Vector3(2,0.1,4.2)
 relay_targets[1].global_position=relay_center+Vector3(-2,0.1,4.2)
 scene.box_at(relay_center+Vector3(-1,0.9,4.2),Vector3(0.35,1.8,1.2),Color(0.3,0.4,0.4))
 var visible_hp: int=relay_targets[0].hp
 var occluded_hp: int=relay_targets[1].hp
 scene.player.rotation.y=PI
 for frame in range(4): await physics_frame
 if not check(scene.deploy_portable(),"Relay actual deployment: "+scene.status):
  return
 var active_relay: Device
 for node in scene.world.get_children():
  if node is Device and node.kind=="portable_emp": active_relay=node
 for frame in range(8): await physics_frame
 if not check(is_instance_valid(active_relay) and scene.run_state.portable_charges==0 and relay_targets[0].hp<visible_hp and relay_targets[0].stun_left>0 and relay_targets[1].hp==occluded_hp and relay_targets[1].stun_left==0,"EMP damages/stuns visible enemy only"):
  return
 var after_pulse: int=relay_targets[0].hp
 for frame in range(20): await physics_frame
 if not check(relay_targets[0].hp==after_pulse,"EMP cannot hit every frame"):
  return
 for frame in range(140):
  await physics_frame
  if relay_targets[0].hp<after_pulse: break
 if not check(relay_targets[0].hp<after_pulse and relay_targets[1].hp==occluded_hp,"EMP repeats at a bounded interval without penetrating cover"):
  return
 active_relay.life=0.001
 for frame in range(4): await physics_frame
 await process_frame
 if not check(not is_instance_valid(active_relay),"EMP expiry"):
  return
 var all_devices: Array=scene.archive_entries("devices")
 if not check(all_devices.size()==5 and all_devices[4].known,"All five device archive entries unlocked"):
  return
 scene.profile.grenade_level=6
 var partial_devices: Array=scene.archive_entries("devices")
 if not check(partial_devices[2].known and not partial_devices[3].known and not partial_devices[4].known,"Archive hides locked research"):
  return
 # Rule cards change only the next sector. Independent shops and wheels.
 scene.profile.card_level=34
 scene.build_world(true,42)
 scene.run_state.credits=10000
 if not check(scene.run_state.grant_card("gambler") and scene.run_state.grant_card("shopaholic") and scene.run_state.grant_card("hoarder") and not scene.rule_cache_enabled and scene.layout.rooms.size()==12,"No mid-sector geometry mutation"):
  return
 if not await kill_rooms(scene):
  return
 if not await use_exit(scene):
  return
 if not check(scene.layout.rooms.size()==14 and scene.bonus_shops.size()==1 and scene.bonus_fortunes.size()==1 and scene.rule_cache_enabled,"Next sector rule rooms"):
  return
 if not corridor_checks(scene,false):
  return
 var extra_shop_id: int=scene.bonus_shops.keys()[0]
 var extra_wheel_id: int=scene.bonus_fortunes.keys()[0]
 var extra_stock=scene.bonus_shops[extra_shop_id]
 var extra_fortune=scene.bonus_fortunes[extra_wheel_id]
 await go(scene,extra_shop_id,Vector3(1.5,0.1,-2.2))
 scene.player.pitch=-0.16
 scene.player.camera.rotation.x=-0.16
 await physics_frame
 await physics_frame
 var rule_hit: Dictionary=scene.ray(2.5)
 if not check(not rule_hit.is_empty() and rule_hit.collider.get_meta("shop_room",0)==extra_shop_id,"Extra shop ray"):
  return
 await capture("36-bonus-shop")
 Input.action_press("interact")
 await physics_frame
 await process_frame
 Input.action_release("interact")
 await physics_frame
 if not check(extra_stock.offers[2].sold and not scene.shop.offers[2].sold,"Independent E card purchase"):
  return
 await go(scene,extra_wheel_id,Vector3(3,0.1,-1.1))
 scene.player.pitch=0
 scene.player.camera.rotation.x=0
 await physics_frame
 await physics_frame
 var rule_wheel_hit: Dictionary=scene.ray(2.5)
 if not check(not rule_wheel_hit.is_empty() and rule_wheel_hit.collider.get_meta("wheel_room",0)==extra_wheel_id,"Extra wheel ray"):
  return
 Input.action_press("interact")
 await physics_frame
 await process_frame
 Input.action_release("interact")
 await physics_frame
 if not check(extra_fortune.pending>=0 and extra_fortune.spins==1 and scene.fortune.spins==0 and not scene.start_spin(),"Independent E wheel and global pending lock"):
  return
 await capture("37-bonus-wheel")
 var selected_angle: float=extra_fortune.center_angle(extra_fortune.pending)
 scene.advance_wheel(4)
 var bonus_visual=scene.bonus_wheels[extra_wheel_id]
 if not check(extra_fortune.pending==-1 and not scene.wheel_pending() and absf(wrapf(bonus_visual.rotor.rotation.z-selected_angle,-PI,PI))<0.001,"Extra wheel settles at selected sector"):
  return
 # A hidden wheel retains visible segment boundaries but never prints rewards.
 extra_fortune.hidden=true
 bonus_visual.rebuild(extra_fortune)
 bonus_visual.update(extra_fortune)
 if not check(bonus_visual.separators.mesh!=null and bonus_visual.sector_labels.get_child_count()>0,"Hidden sector separators"):
  return
 for sign in bonus_visual.sector_labels.get_children():
  if not check(sign.text=="?","Hidden sector identity leakage"):
   return
 await go(scene,extra_wheel_id,Vector3(3,0.1,0.8))
 scene.player.pitch=0.12
 scene.player.camera.rotation.x=0.12
 await physics_frame
 await physics_frame
 await capture("38-hidden-wheel")
 var saved_choice: String=scene.card_choice.offers[2].id
 var saved_curse: String=scene.card_choice.offers[2].curse
 if not check(scene.run_state.grant_card("magnifier"),"Magnifier acquisition"):
  return
 scene.apply_effects()
 if not check(not scene.card_choice.offers[2].hidden and scene.card_choice.offers[2].id==saved_choice and scene.card_choice.offers[2].curse==saved_curse and extra_stock.offers[5].revealed,"Magnifier applies across active rooms"):
  return
 await go(scene,extra_shop_id,Vector3(-2.2,0.1,3.9))
 scene.player.pitch=-0.16
 scene.player.camera.rotation.x=-0.16
 await physics_frame
 await physics_frame
 await capture("39-revealed-shop-card")
 if not await kill_rooms(scene):
  return
 await physics_frame
 if not check(scene.rule_caches.size()==2 and scene.rule_caches[1].cache_id.ends_with(":hoarder") and scene.claim_cache(scene.rule_caches[1]) and not scene.claim_cache(scene.rule_caches[1]),"Hoarder independent one-time cache"):
  return
 await go(scene,extra_wheel_id,Vector3(3,0.1,1.8))
 for frame in range(12):
  await physics_frame
 if not check(scene.start_spin(extra_fortune,scene.bonus_wheels[extra_wheel_id]),"Bonus wheel pending before checkpoint"):
  return
 scene.set_paused(true)
 if not check(scene.save_safe_checkpoint() and scene.profile.checkpoint.world.rule_caches[1].claimed,"Rule cache and bonus pending saved"):
  return
 var bonus_balance: int=scene.run_state.credits
 var bonus_pending: int=extra_fortune.pending
 scene.show_menu()
 var bonus_loaded=load("res://src/progression.gd").new()
 if not check(scene.store.decode(scene.store.path,bonus_loaded),"Bonus checkpoint decode"):
  return
 scene.profile=bonus_loaded
 scene.resume_checkpoint()
 extra_fortune=scene.bonus_fortunes[extra_wheel_id]
 if not check(scene.rule_cache_enabled and scene.rule_caches[1].claimed and not scene.claim_cache(scene.rule_caches[1]) and extra_fortune.pending==bonus_pending and scene.run_state.credits==bonus_balance and scene.bonus_shops[extra_shop_id].offers[2].sold,"Rule caches and bonus transactions restored once"):
  return
 if not check(not scene.request_exit(),"Pending extra wheel blocks exit"):
  return
 scene.advance_wheel(4)
 if not await use_exit(scene):
  return
 # Deterministic cache fixtures use real E input and exact object confirmation.
 # Previous class tests leave Bastion selected; isolate the base damage fixture.
 scene.profile.selected_class="operator"
 scene.build_world(true,42)
 if not check(scene.ability.class_id=="operator" and is_zero_approx(float(scene.stats.resistance)),"Trap fixture uses base resistance"):
  return
 scene.run_state.credits=500
 await go(scene,1)
 for node in scene.world.get_children():
  if node is Enemy and node.room_center==scene.layout.center(1):
   node.hurt(1000)
 await process_frame
 await physics_frame
 var loot_cache: Cache=scene.caches[1]
 loot_cache.reward="blueprint"
 loot_cache.blueprint_id="compact_smg"
 loot_cache.hidden=true
 loot_cache.refresh_visual()
 await go(scene,1,Vector3(3,0.1,4.9))
 scene.player.pitch=-0.32
 scene.player.camera.rotation.x=-0.32
 await physics_frame
 await physics_frame
 var loot_hit: Dictionary=scene.ray(2.5)
 if not check(not loot_hit.is_empty() and loot_hit.collider==loot_cache,"Cache interaction ray"):
  return
 await capture("40-sealed-cache")
 Input.action_press("interact")
 await physics_frame
 await process_frame
 Input.action_release("interact")
 await physics_frame
 if not check(not loot_cache.claimed and scene.confirmation_item==loot_cache and scene.weapon.id=="p9","First E confirms hidden risk"):
  return
 Input.action_press("interact")
 await physics_frame
 await process_frame
 Input.action_release("interact")
 await physics_frame
 if not check(loot_cache.claimed and scene.weapon.id=="compact_smg" and not scene.claim_cache(loot_cache),"Hidden blueprint replaces once"):
  return
 await capture("41-open-cache")
 await go(scene,2)
 for node in scene.world.get_children():
  if node is Enemy and node.room_center==scene.layout.center(2):
   node.hurt(1000)
 await process_frame
 await physics_frame
 var trap_cache: Cache=scene.caches[2]
 trap_cache.reward="trap"
 trap_cache.hidden=false
 trap_cache.refresh_visual()
 scene.hp=100
 scene.armor=0
 scene.shield=0
 await go(scene,2,Vector3(3,0.1,4.9))
 scene.player.pitch=-0.32
 scene.player.camera.rotation.x=-0.32
 await physics_frame
 await physics_frame
 for i in range(2):
  Input.action_press("interact")
  await physics_frame
  await process_frame
  Input.action_release("interact")
  await physics_frame
 if not check(trap_cache.claimed and scene.hp==88 and not scene.claim_cache(trap_cache),"Trap exact damage once: HP="+str(scene.hp)+" claimed="+str(trap_cache.claimed)):
  return
 await capture("42-cache-trap")
 await go(scene,3)
 for node in scene.world.get_children():
  if node is Enemy and node.boss:
   if not await defeat_guardian(scene,node):
    return
 await process_frame
 await physics_frame
 if not check(scene.caches.has(3) and scene.caches[3].boss and scene.caches[3].reward!="trap","Guardian reward"):
  return
 # Source provenance from actual damage, then saved challenge claim.
 scene.build_world(true,42)
 await go(scene,1)
 var event_foe: Enemy
 for node in scene.world.get_children():
  if node is Enemy and node.room_center==scene.layout.center(1):
   node.set_physics_process(false)
   if event_foe==null:
    event_foe=node
 if not check(is_instance_valid(event_foe),"Event fixture"):
  return
 var event_chain: int=scene.run_state.events.publish("shot",{"weapon":"basic_shotgun"})
 event_foe.hurt(10000,{"source":"weapon","weapon":"basic_shotgun","airborne":true,"critical":true,"chain":event_chain})
 if not check(scene.run_state.challenges.progress.shotgun==1 and scene.run_state.challenges.progress.airborne==1 and scene.run_state.challenges.progress.damage<10000,"Actual damage and kill provenance"):
  return
 scene.run_state.events.publish("run_finished",{"won":true,"class":"medic"})
 scene.finish_run(false)
 await process_frame
 scene.show_menu()
 var before_claim: int=scene.profile.xp
 if not check(scene.claim_challenge("medic_win") and scene.profile.xp==before_claim+100 and not scene.claim_challenge("medic_win"),"Persistent XP claim once"):
  return
 scene.show_challenges()
 await process_frame
 await capture("43-challenges")
 # Checkpoint from real transition, discard post-checkpoint actions, resume from persisted profile.
 scene.profile.selected_class="operator"
 scene.build_world(true,42)
 scene.run_state.credits=500
 scene.run_state.grant_card("damage")
 scene.apply_effects()
 if not await kill_rooms(scene):
  return
 if not await use_exit(scene):
  return
 var cp: Dictionary=scene.profile.checkpoint.duplicate(true)
 if not check(cp.get("sector",0)==2 and cp.completed==1 and cp.cards.damage>=1,"Sector checkpoint written"):
  return
 var cp_stock: Array=scene.shop.offers.duplicate(true)
 var cp_layout: Array=scene.layout.rooms.duplicate(true)
 scene.run_state.credits+=999
 scene.hp=1
 scene.show_menu()
 await process_frame
 await capture("44-continue")
 var cp_loaded=load("res://src/progression.gd").new()
 if not check(scene.store.decode(scene.store.path,cp_loaded),"Read primary checkpoint from disk"):
  return
 for field in cp:
  var expected_value: Variant=cp[field]
  var actual_value: Variant=cp_loaded.checkpoint.get(field)
  var matches: bool=is_equal_approx(float(expected_value),float(actual_value)) if typeof(expected_value)==TYPE_FLOAT and typeof(actual_value) in [TYPE_FLOAT,TYPE_INT] else expected_value==actual_value
  if not check(matches,"Checkpoint field "+str(field)+": expected "+str(expected_value)+" got "+str(actual_value)):
   return
 scene.profile=cp_loaded
 scene.resume_checkpoint()
 await physics_frame
 await process_frame
 if not check(scene.sector==2 and scene.run_state.credits==cp.credits and scene.hp==cp.hp and scene.weapon.id==cp.weapon and scene.shop.offers==cp_stock and scene.layout.rooms==cp_layout and scene.run_state.challenges.progress==cp.challenges,"Deterministic sector restore"):
  return
 await capture("45-resumed-sector")
 scene.finish_run(false)
 await process_frame
 var settled_xp: int=scene.profile.xp
 if not check(scene.profile.checkpoint.is_empty(),"Result removes checkpoint"):
  return
 scene.finish_run(false)
 scene.show_menu()
 scene.resume_checkpoint()
 if not check(not scene.in_run and scene.profile.xp==settled_xp,"Cannot continue settled run or duplicate XP"):
  return
 # Safe-room save retains all spent transactions and a paid pending wheel.
 scene.profile.selected_class="operator"
 scene.build_world(true,42)
 scene.run_state.credits=5000
 var event_room_id: int=scene.world_events.keys()[0]
 await go(scene,event_room_id,Vector3(3,0.1,-1.2))
 scene.player.pitch=-0.25
 scene.player.camera.rotation.x=-0.25
 await physics_frame
 await physics_frame
 var event_hit: Dictionary=scene.ray(2.5)
 if not check(not event_hit.is_empty() and event_hit.collider.get_meta("event_room",-1)==event_room_id,"Event terminal ray"):
  return
 var event_model=scene.world_events[event_room_id]
 event_model.selection=event_model.choices(scene.run_state).size()-1
 Input.action_press("interact")
 await physics_frame
 await process_frame
 Input.action_release("interact")
 await physics_frame
 if not check(event_model.state=="declined","Optional event declined via E"):
  return
 await go(scene,1)
 if not check(not scene.save_safe_checkpoint(),"Active combat cannot save"):
  return
 for node in scene.world.get_children():
  if node is Enemy and node.room_center==scene.layout.center(1):
   node.hurt(10000)
 await process_frame
 await physics_frame
 var saved_cache: Cache=scene.caches[1]
 saved_cache.reward="credits"
 saved_cache.hidden=false
 saved_cache.refresh_visual()
 if not check(scene.claim_cache(saved_cache),"Claim cache before safe save"):
  return
 if not check(scene.shop.reroll() and scene.buy_offer(2),"Save sold stock and revision"):
  return
 if not check(scene.use_service("ammo") and scene.claim_choice(-1),"Save used service and declined choice"):
  return
 await go(scene,6,Vector3(3,0.1,1.8))
 for frame in range(12):
  await physics_frame
 if not check(scene.start_spin(),"Paid wheel before save"):
  return
 scene.set_paused(true)
 if not check(scene.save_safe_checkpoint(),"Save safe room with pending wheel"):
  return
 var safe_cp: Dictionary=scene.profile.checkpoint.duplicate(true)
 for field in ["shops","wheels","caches","choice","services","position","visited","cleared"]:
  var invalid_cp:=safe_cp.duplicate(true)
  invalid_cp.world.erase(field)
  if not check(not CP.valid(invalid_cp),"Reject malformed safe checkpoint: "+field):
   return
 var invalid_pending:=safe_cp.duplicate(true)
 invalid_pending.world.wheels[6].remaining=9.0
 if not check(not CP.valid(invalid_pending),"Reject invalid wheel timer"):
  return
 var invalid_cache:=safe_cp.duplicate(true)
 invalid_cache.world.caches[1].declined=true
 if not check(not CP.valid(invalid_cache),"Reject conflicting cache state"):
  return
 var invalid_offer:=safe_cp.duplicate(true)
 invalid_offer.world.shops[5].offers[2].price=-1
 if not check(not CP.valid(invalid_offer),"Reject invalid price"):
  return
 var safe_balance: int=scene.run_state.credits
 var safe_pending: int=scene.fortune.pending
 var safe_rng: int=scene.shop.rng.state
 await capture("46-safe-save")
 scene.show_menu()
 var safe_loaded=load("res://src/progression.gd").new()
 if not check(scene.store.decode(scene.store.path,safe_loaded) and safe_loaded.checkpoint.version==2,"Read safe-room checkpoint"):
  return
 scene.profile=safe_loaded
 scene.resume_checkpoint()
 if not check(scene.world_events[event_room_id].state=="declined" and scene.world_events[event_room_id].interact(scene.run_state).is_empty(),"Event state restored once"):
  return
 if not check(scene.floor_map.events.size()==2 and scene.floor_map.visible_rooms().has(6) and scene.floor_map.objective()=="Clear combat rooms","Restored map and fog"):
  return
 if not check(scene.current_room==6 and scene.cleared.has(1) and scene.remaining==4 and scene.run_state.credits==safe_balance and scene.fortune.pending==safe_pending and scene.shop.rng.state==safe_rng,"Restore safe room, paid wheel and RNG"):
  return
 if not check(scene.shop.revision==safe_cp.world.shops[5].revision and scene.shop.offers[2].sold and not scene.buy_offer(2) and scene.services.used.has("ammo") and not scene.use_service("ammo") and scene.card_choice.resolved and not scene.claim_choice(-1) and scene.caches[1].claimed and not scene.claim_cache(scene.caches[1]),"No repeat transactions after restore"):
  return
 await physics_frame
 await process_frame
 await capture("47-restored-pending-wheel")
 if not check(scene.run_state.metrics.snapshot()==safe_cp.metrics,"Restore cumulative metrics"):
  return
 scene.advance_wheel(4)
 if not check(scene.fortune.pending==-1 and scene.fortune.spins==1,"Pending wheel settles once"):
  return
 var after_spin: int=scene.run_state.credits
 scene.advance_wheel(4)
 if not check(scene.run_state.credits==after_spin,"No double wheel settlement"):
  return
 await go(scene,1)
 var duplicate_enemies:=0
 for node in scene.world.get_children():
  if node is Enemy and node.room_center==scene.layout.center(1):
   duplicate_enemies+=1
 if not check(duplicate_enemies==0 and scene.caches[1].claimed,"Cleared room does not respawn"):
  return
 var history_before: int=scene.profile.history.size()
 scene.finish_run(false,"abandoned")
 await process_frame
 if not check(scene.profile.history.size()==history_before+1 and scene.profile.history[0].reason=="abandoned" and scene.profile.history[0].metrics.totals.visited>=3 and scene.profile.checkpoint.is_empty(),"Atomic history and checkpoint settlement"):
  return
 scene.finish_run(false,"abandoned")
 if not check(scene.profile.history.size()==history_before+1,"No duplicate history"):
  return
 await capture("48-expedition-result")
 var history_loaded=load("res://src/progression.gd").new()
 if not check(scene.store.decode(scene.store.path,history_loaded) and history_loaded.history.size()==scene.profile.history.size() and history_loaded.history[0].seed==42,"History on disk"):
  return
 scene.show_history()
 await process_frame
 await capture("49-expedition-records")
 if not await visit_record_from_journal(scene):
  return
 if not check(scene.profile.discoveries.get("enemies",{}).size()>0 and scene.profile.discoveries.get("defeated",{}).size()>0,"Archive actual enemies"):
  return
 scene.open_menu_archive()
 await process_frame
 scene.show_archive("enemies")
 await process_frame
 if not check(scene.archive_entries("enemies").size()==10 and scene.archive_entries("events").size()==11 and scene.archive_entries("documents").size()==4 and scene.archive_entries("challenges").size()==12,"Bestiary and archive collections"):
  return
 # New optional combat event: input activation and real enemies, no mandatory counters.
 scene.build_world(true,6)
 var defense_id: int=scene.world_events.keys()[0]
 var hunt_id: int=scene.world_events.keys()[1]
 var defense_model=scene.world_events[defense_id]
 if not check(defense_model.kind=="defense" and scene.world_events[hunt_id].kind=="hunt","Combat event generation"):
  return
 await go(scene,defense_id,Vector3(3,0.1,-1.2))
 scene.player.pitch=-0.25
 scene.player.camera.rotation.x=-0.25
 await physics_frame
 await physics_frame
 Input.action_press("interact")
 await physics_frame
 await process_frame
 Input.action_release("interact")
 await physics_frame
 if not check(defense_model.state=="active" and scene.event_enemies[defense_id].size()==2 and scene.remaining==6 and not scene.save_safe_checkpoint(),"Defense spawns two actual opponents and blocks save"):
  return
 var event_balance: int=scene.run_state.credits
 for foe in scene.event_enemies[defense_id]:
  foe.hurt(10000)
 await physics_frame
 await physics_frame
 if not check(defense_model.state=="success" and scene.run_state.credits==event_balance+100 and scene.remaining==6 and not scene.event_enemies.has(defense_id),"Defense clears without mandatory counter mutation"):
  return
 await go(scene,hunt_id,Vector3(3,0.1,-1.2))
 scene.player.pitch=-0.25
 scene.player.camera.rotation.x=-0.25
 await physics_frame
 Input.action_press("interact")
 await physics_frame
 await process_frame
 Input.action_release("interact")
 await physics_frame
 if not check(scene.world_events[hunt_id].state=="active" and scene.event_enemies[hunt_id].size()==1,"Hunt actual elite"):
  return
 await go(scene,0)
 if not check(scene.world_events[hunt_id].state=="failed" and not scene.event_enemies.has(hunt_id) and scene.remaining==6,"Hunt abandonment cleans enemies without blocking route"):
  return
 scene.build_world(true,8)
 var path_id: int=scene.world_events.keys()[0]
 await go(scene,path_id,Vector3(3,0.1,-1.2))
 scene.player.pitch=-0.25
 scene.player.camera.rotation.x=-0.25
 await physics_frame
 Input.action_press("interact")
 await physics_frame
 await process_frame
 Input.action_release("interact")
 await physics_frame
 var path_model=scene.world_events[path_id]
 if not check(path_model.state=="active" and scene.event_markers[path_id].size()==3,"Anomaly route spawned"):
  return
 var expected_pad_progress:=0
 for marker_id in path_model.route():
  var marker_pos: Vector3=scene.event_markers[path_id][marker_id].position-scene.layout.center(path_id)+Vector3.UP*0.10
  await go(scene,path_id,marker_pos)
  expected_pad_progress+=1
  # The event consumes a grounded physics contact, not a render frame.
  for frame in range(30):
   if path_model.progress>=expected_pad_progress or path_model.state!="active": break
   await physics_frame
  if not check(path_model.progress>=expected_pad_progress,"Ordered pad %d/%d: state=%s progress=%d marker=%d position=%s grounded=%s"%[expected_pad_progress,3,path_model.state,path_model.progress,marker_id,str(scene.player.position-scene.layout.center(path_id)),str(scene.player.is_on_floor())]):
   return
 if not check(path_model.state=="success" and scene.remaining==6,"Ordered pads actual collision-space positions"):
  return
 # Real arena pattern test in each distinct sector, independent of the full-run fixtures.
 scene.build_world(true,42)
 for sector_index in range(1,4):
  if sector_index>1:
   scene.completed_sectors=sector_index-1
   scene.ended=true
   scene.build_world(true,-1,true)
  await physics_frame
  await physics_frame
  var arena_kit_counts: Dictionary={}
  var vertical_steps: Dictionary={}
  var vertical_landings: Dictionary={}
  for node in scene.world.get_children():
   if node is StaticBody3D and node.has_meta("arena_vertical"):
    var vertical_room_id: int=node.get_meta("arena_vertical")
    vertical_steps[vertical_room_id]=int(vertical_steps.get(vertical_room_id,0))+1
    if node.get_meta("arena_landing",false):
     vertical_landings[vertical_room_id]=int(vertical_landings.get(vertical_room_id,0))+1
   if node is StaticBody3D and node.get_meta("module_structure",-1) in [1,2,3]:
    var arena_room_id: int=node.get_meta("module_structure")
    arena_kit_counts[arena_room_id]=int(arena_kit_counts.get(arena_room_id,0))+1
    # Gantry beams can overlap the top of a support: a first-hit ray
    # cannot identify the intended body in that case. Probe its interior
    # against the actual physics space and require its specific collider.
    var arena_collision: CollisionShape3D=node.get_child(1)
    var arena_probe_shape:=SphereShape3D.new()
    arena_probe_shape.radius=0.045
    var arena_overlap:=PhysicsShapeQueryParameters3D.new()
    arena_overlap.shape=arena_probe_shape
    arena_overlap.transform=Transform3D(Basis.IDENTITY,arena_collision.global_position)
    var arena_found:=false
    for hit in scene.player.get_world_3d().direct_space_state.intersect_shape(arena_overlap,16):
     if hit.collider==node: arena_found=true
    if not check(arena_found and not arena_collision.disabled,"Real arena structure collider sector %d room %d at %s"%[sector_index,arena_room_id,str(node.position)]):
     return
  for arena_room_id in [1,2,3]:
   if not check(int(arena_kit_counts.get(arena_room_id,0))>=3 and scene.navigation_rooms.has(arena_room_id),"Arena module instantiated and navigable"):
    return
   if not check(int(vertical_steps.get(arena_room_id,0))==7 and int(vertical_landings.get(arena_room_id,0))==1,"Six physical stair treads and one landing in arena %d (pieces=%d landings=%d)"%[arena_room_id,int(vertical_steps.get(arena_room_id,0)),int(vertical_landings.get(arena_room_id,0))]):
    return
  if not corridor_checks(scene,false):
   return
  await go(scene,3)
  var arena=scene.boss_encounter
  var guardian: Enemy=arena.boss
  guardian.set_physics_process(false)
  guardian.hurt(100000)
  for helper in arena.minions:
   helper.set_physics_process(false)
   helper.hurt(100000)
  guardian.hurt(100000)
  if sector_index>1:
   scene.hp=scene.max_hp
   scene.armor=0
   scene.shield=0
   scene.player.position=scene.layout.center(3)+Vector3(0,0.1,3)
   await physics_frame
   arena.start_pattern()
   if not check(arena.warning>0 and arena.zones.size()>0 and arena.in_zone(scene.player.position),"Boss warning before damage"):
    return
   var before: int=scene.hp
   scene.player.position=scene.layout.center(3)+Vector3(-4,0.1,-3)
   var prior_guardian_pos:=guardian.position
   var destination: Vector3=arena.teleport_to
   var should_move: bool=arena.has_destination and arena.valid_spawn(destination)
   arena.resolve_pattern()
   if sector_index==3 and not check(should_move and guardian.position.distance_to(destination)<0.02 and guardian.position.distance_to(prior_guardian_pos)>1,"Telegraphed relocation to validated destination"):
    return
   if not check(scene.hp==before,"Dodge marked boss zone"):
    return
   arena.clear_pattern()
   arena.start_pattern()
   before=scene.hp
   arena.resolve_pattern()
   if not check(scene.hp<before,"Marked zone applies real damage"):
    return
   arena.clear_pattern()
  guardian.hurt(100000)
  if not check(arena.stopped and arena.zones.is_empty() and arena.pending_objectives.is_empty(),"Death cancels hazards"):
   return
  # Prove the new arena stairs can be climbed and descended without jumping.
  # Exercise both a combat room and the boss room in each biome.
  for stair_room_id in [1,3]:
   var stair_origin: Vector3=scene.layout.center(stair_room_id)
   var route: Dictionary=Modules.vertical_route(scene.layout.rooms[stair_room_id].variant,sector_index)
   var route_x: float=route.x
   var route_start_z: float=route.start_z
   var route_direction: float=route.direction
   var route_tread:=0.58
   var route_rise:=0.18
   var route_landing_z: float=route_start_z+route_direction*(6.0*route_tread+0.9-0.03)
   var landing_target_z: float=route_landing_z-route_direction*0.2
   var approach_z: float=route_start_z-route_direction*0.55
   var climb_action: String="back" if route_direction>0.0 else "forward"
   var descent_action: String="forward" if route_direction>0.0 else "back"
   await go(scene,stair_room_id,Vector3(route_x,0.1,approach_z))
   scene.player.pitch=0.0
   scene.player.camera.rotation.x=0.0
   Input.action_press(climb_action)
   for frame in range(100):
    await physics_frame
    var climb_local: Vector3=scene.player.global_position-stair_origin
    if climb_local.y>0.95 and absf(climb_local.z-landing_target_z)<0.25:
     break
   Input.action_release(climb_action)
   for frame in range(3): await physics_frame
   var climbed: Vector3=scene.player.global_position-stair_origin
   if not check(scene.player.is_on_floor() and climbed.y>0.95 and absf(climbed.z-landing_target_z)<0.25,"Arena stair climb without jumping, sector %d room %d route=%s: %s"%[sector_index,stair_room_id,str(route.id),str(climbed)]):
    return
   # Check contact on each successive tread; a fall from the balcony must not pass.
   for stair_index in range(5,-1,-1):
    var target_z: float=route_start_z+route_direction*(float(stair_index)+0.5)*route_tread-route_direction*0.12
    Input.action_press(descent_action)
    for frame in range(24):
     await physics_frame
     var descent_local: Vector3=scene.player.global_position-stair_origin
     if (descent_local.z-target_z)*route_direction<=0.0:
      break
    Input.action_release(descent_action)
    for settle_frame in range(12):
     await physics_frame
     if scene.player.is_on_floor():
      break
    var tread_local: Vector3=scene.player.global_position-stair_origin
    var expected_tread_y: float=0.015+float(stair_index+1)*route_rise
    if not check(scene.player.is_on_floor() and absf(tread_local.y-expected_tread_y)<0.09,"Arena stair descent contact at tread %d, sector %d room %d route=%s: %s expected y=%.3f"%[stair_index,sector_index,stair_room_id,str(route.id),str(tread_local),expected_tread_y]):
     return
   Input.action_press(descent_action)
   for frame in range(30):
    await physics_frame
    var ground_local: Vector3=scene.player.global_position-stair_origin
    if ground_local.y<0.15 and (ground_local.z-route_start_z)*route_direction<-0.35:
     break
   Input.action_release(descent_action)
   for frame in range(12): await physics_frame
   var descended: Vector3=scene.player.global_position-stair_origin
   if not check(scene.player.is_on_floor() and descended.y<0.15 and (descended.z-route_start_z)*route_direction<-0.35,"Arena stair descent returns to ground, sector %d room %d route=%s: %s"%[sector_index,stair_room_id,str(route.id),str(descended)]):
    return
  await process_frame
  await physics_frame
 # Representative physical seed sweep: instantiate every combat/boss arena role
 # across multiple deterministic layouts and verify real colliders + ground AI routes.
 var swept_rooms:=0
 var swept_all_rooms:=0
 var swept_kinds: Dictionary={}
 for seed_index in range(16):
  var sweep_seed:=7000+seed_index
  scene.build_world(true,sweep_seed)
  await physics_frame
  await physics_frame
  if not check(scene.run_seed==sweep_seed and scene.geometry_version==10 and scene.layout.valid(),"Physical seed sweep layout %d"%sweep_seed):
   return
  # Probe the actual static floor and roof away from the central stations.
  # Use a ray starting below the floor to avoid furniture and stair treads.
  var sweep_space: PhysicsDirectSpaceState3D=scene.player.get_world_3d().direct_space_state
  for sweep_room_id in range(scene.layout.rooms.size()):
   var sweep_center: Vector3=scene.layout.center(sweep_room_id)
   var sweep_module: Dictionary=scene.layout.module(sweep_room_id)
   var sweep_kind: String=scene.layout.rooms[sweep_room_id].kind
   swept_kinds[sweep_kind]=true
   for sweep_offset in [Vector3.ZERO,Vector3(3,0,3),Vector3(-3,0,3),Vector3(3,0,-3),Vector3(-3,0,-3)]:
    var sweep_p: Vector3=sweep_center+sweep_offset
    var sweep_floor_ray:=PhysicsRayQueryParameters3D.create(sweep_p-Vector3.UP*0.8,sweep_p-Vector3.UP*0.02)
    sweep_floor_ray.exclude=[scene.player.get_rid()]
    var sweep_floor_hit:=sweep_space.intersect_ray(sweep_floor_ray)
    if not check(not sweep_floor_hit.is_empty() and sweep_floor_hit.collider is StaticBody3D and absf(sweep_floor_hit.position.y+0.5)<0.025,"Physical floor underside seed=%d room=%d point=%s"%[sweep_seed,sweep_room_id,str(sweep_offset)]):
     return
   var sweep_height: float=sweep_module.height
   var sweep_roof_ray:=PhysicsRayQueryParameters3D.create(sweep_center+Vector3.UP*(sweep_height-0.05),sweep_center+Vector3.UP*(sweep_height+0.4))
   sweep_roof_ray.exclude=[scene.player.get_rid()]
   var sweep_roof_hit:=sweep_space.intersect_ray(sweep_roof_ray)
   var sweep_outdoors: bool=scene.sector==3 and sweep_kind in ["combat","boss","explore","event"]
   if not check(sweep_roof_hit.is_empty() if sweep_outdoors else (not sweep_roof_hit.is_empty() and sweep_roof_hit.collider is StaticBody3D and absf(sweep_roof_hit.position.y-sweep_height)<0.025),"Physical roof contract seed=%d room=%d kind=%s"%[sweep_seed,sweep_room_id,sweep_kind]):
    return
   swept_all_rooms+=1
  for room_id in [1,2,3]:
   var pieces:=0
   var landings:=0
   var stair_probe: StaticBody3D
   for node in scene.world.get_children():
    if node is StaticBody3D and node.get_meta("arena_vertical",-1)==room_id:
     pieces+=1
     if node.get_meta("arena_landing",false):
      landings+=1
     if node.get_meta("arena_landing",false):
      stair_probe=node
     var collision: CollisionShape3D=node.get_child(1)
     if not check(collision.shape is BoxShape3D and not collision.disabled,"Seed %d room %d physical stair collider"%[sweep_seed,room_id]):
      return
   if not check(pieces==7 and landings==1 and scene.navigation_rooms.has(room_id),"Seed %d room %d stair assembly pieces=%d landings=%d"%[sweep_seed,room_id,pieces,landings]):
    return
   var room_center: Vector3=scene.layout.center(room_id)
   var nav=scene.navigation_rooms[room_id]
   for spawn in [Vector3(-3,0,-2),Vector3(3,0,-2),Vector3(0,0,3)]:
    if not check(not nav.route(room_center+spawn,room_center).is_empty(),"Seed %d room %d AI route from %s"%[sweep_seed,room_id,str(spawn)]):
     return
   if not check(is_instance_valid(stair_probe),"Seed %d room %d landing body"%[sweep_seed,room_id]):
    return
   var probe_shape:=SphereShape3D.new()
   probe_shape.radius=0.045
   var probe:=PhysicsShapeQueryParameters3D.new()
   probe.shape=probe_shape
   probe.transform=Transform3D(Basis.IDENTITY,stair_probe.get_child(1).global_position)
   var found_landing:=false
   for hit in scene.player.get_world_3d().direct_space_state.intersect_shape(probe,16):
    if hit.collider==stair_probe:
     found_landing=true
   if not check(found_landing,"Seed %d room %d landing exists in physics space"%[sweep_seed,room_id]):
    return
   swept_rooms+=1
  if not check(scene.layout.connected(0,1) and scene.layout.connected(1,2) and scene.layout.connected(2,3) and scene.layout.connected(3,4),"Seed %d main objective chain remains connected"%[sweep_seed]):
   return
  if not check(scene.layout.room_at(scene.key_terminal.position)==scene.exploration.room and scene.layout.room_at(scene.vault_terminal.position)==scene.exploration.room and is_instance_valid(scene.boss_gate) and is_instance_valid(scene.exit_gate),"Seed %d key, vault and boss/exit objectives are inside reachable rooms"%[sweep_seed]):
   return
  if not check(not scene.exploration.key_taken and not scene.exploration.claimed and not scene.exploration.claim() and is_equal_approx(scene.vault_gate.position.y,1.45),"Seed %d vault remains physically locked before access key"%[sweep_seed]):
   return
  if not corridor_checks(scene,false):
   return
  if not check(scene.safe_save_reason().is_empty(),"Seed %d start-room checkpoint is safe: %s"%[sweep_seed,scene.safe_save_reason()]):
   return
  if not check(scene.save_safe_checkpoint(),"Seed %d geometry-v10 checkpoint saves"%[sweep_seed]):
   return
  var sweep_checkpoint: Dictionary=scene.profile.checkpoint.duplicate(true)
  scene.show_menu()
  scene.build_world(true,-1,false,sweep_checkpoint)
  await physics_frame
  await physics_frame
  if not check(scene.run_seed==sweep_seed and scene.geometry_version==10 and scene.layout.valid(),"Seed %d checkpoint restores the same geometry and objective graph"%[sweep_seed]):
   return
 print("Physical arena seed sweep passed: 16 seeds, ",swept_rooms," arena instances, ",swept_all_rooms," floor/roof room instances; kinds=",swept_kinds.keys(),"; corridors, objectives and safe saves")
 # New expedition preparation, manual seed and difficulty persistence.
 scene.finish_run(false,"abandoned")
 await process_frame
 scene.show_menu()
 scene.show_briefing(false)
 await process_frame
 var seed_control: LineEdit=scene.ui.find_child("SeedInput",true,false)
 var risk_control: OptionButton=scene.ui.find_child("DifficultyChoice",true,false)
 var start_control: Button=scene.ui.find_child("StartExpedition",true,false)
 if not check(is_instance_valid(seed_control) and is_instance_valid(risk_control) and is_instance_valid(start_control),"Briefing controls"):
  return
 seed_control.text="bad"
 start_control.pressed.emit()
 if not check(not scene.in_run,"Invalid seed rejected via briefing"):
  return
 seed_control.text="12345"
 risk_control.select(2)
 start_control.pressed.emit()
 if not check(scene.ui.find_child("LoadingScreen",true,false)!=null and not scene.in_run,"Launch shows a loading screen before generation"):
  return
 for frame in range(4): await process_frame
 await physics_frame
 if not check(scene.in_run and scene.run_seed==12345 and scene.difficulty=="anomaly" and scene.run_state.curses.has("burden") and scene.profile.checkpoint.difficulty=="anomaly","Manual seeded anomalous start"):
  return
 var config_loaded=load("res://src/progression.gd").new()
 if not check(scene.store.decode(scene.store.path,config_loaded),"Difficulty checkpoint disk decode"):
  return
 scene.show_menu()
 scene.profile=config_loaded
 scene.show_menu()
 var resume_control: Button=scene.ui.find_child("ContinueExpedition",true,false)
 var replace: Button=scene.ui.find_child("ReplaceExpedition",true,false)
 if not check(is_instance_valid(resume_control) and is_instance_valid(replace),"Valid checkpoint exposes continue and replacement"):
  return
 replace.pressed.emit()
 var confirm_replace: CheckButton=scene.ui.find_child("ConfirmReplacement",true,false)
 start_control=scene.ui.find_child("StartExpedition",true,false)
 if not check(start_control.disabled and is_instance_valid(confirm_replace),"Replacement requires explicit authorization"):
  return
 confirm_replace.button_pressed=true
 if not check(not start_control.disabled and scene.profile.checkpoint.seed==12345,"Confirmation enables launch without changing the saved checkpoint"):
  return
 scene.show_menu()
 resume_control=scene.ui.find_child("ContinueExpedition",true,false)
 resume_control.pressed.emit()
 if not check(scene.ui.find_child("LoadingScreen",true,false)!=null,"Continue loads from the main menu"):
  return
 for frame in range(4): await process_frame
 if not check(scene.difficulty=="anomaly" and scene.run_seed==12345 and scene.run_state.curses.burden==1,"Difficulty and curse preserved"):
  return
 await go(scene,1)
 var elite_count:=0
 for node in scene.world.get_children():
  if node is Enemy and node.room_center==scene.layout.center(1) and not node.elite.is_empty(): elite_count+=1
 if not check(elite_count>0,"Difficulty changes actual enemy composition"):
  return
 scene.finish_run(false,"abandoned")
 await process_frame
 if not check(scene.profile.history[0].difficulty=="anomaly" and scene.profile.history[0].seed==12345,"Difficulty recorded in run history"):
  return
 # Real shortcut: select the first deterministic seed with an extra side-room edge.
 var shortcut_seed:=0
 var layout_script=load("res://src/floor_layout.gd")
 while shortcut_seed<100:
  var candidate=layout_script.new(shortcut_seed,0,0,2,6,1)
  if candidate.shortcut().x>=0: break
  shortcut_seed+=1
 if not check(shortcut_seed<100,"Find side route seed"):
  return
 scene.build_world(true,shortcut_seed)
 await physics_frame
 await physics_frame
 var shortcut_edge: Vector2i=scene.layout.shortcut()
 if not check(shortcut_edge.x>=5 and shortcut_edge.y>=5 and not scene.cleared.has(3),"Only pre-boss side-room shortcut"):
  return
 if not corridor_checks(scene,false):
  return
 var shortcut_direction: Vector3=(scene.layout.center(shortcut_edge.y)-scene.layout.center(shortcut_edge.x)).normalized()
 await go(scene,shortcut_edge.x,shortcut_direction*5.0+Vector3.UP*0.1)
 scene.player.rotation.y=atan2(-shortcut_direction.x,-shortcut_direction.z)
 Input.action_press("forward")
 for frame in range(220):
  await physics_frame
  if scene.current_room==shortcut_edge.y: break
 Input.action_release("forward")
 if not check(scene.current_room==shortcut_edge.y and scene.visited.has(shortcut_edge.y) and not scene.cleared.has(3),"Input-driven alternative corridor"):
  return
 # New module and actual walkable key-vault route.
 scene.build_world(true,42)
 var explore_id: int=scene.exploration.room
 var origin: Vector3=scene.layout.center(explore_id)
 if not check(scene.layout.rooms.size()==12 and scene.geometry_version==10 and scene.layout.module(explore_id).height>4.0 and scene.exploration_steps.size()==7,"Versioned staircase exploration geometry"):
  return
 await physics_frame
 await physics_frame
 var structures: Array[StaticBody3D]=[]
 for node in scene.world.get_children():
  if node is StaticBody3D and node.get_meta("module_structure",-1)==0: structures.append(node)
 if not check(structures.size()>=2,"Authored transit structures instantiated"):
  return
 var structure: StaticBody3D=structures[0]
 var structural_ray:=PhysicsRayQueryParameters3D.create(structure.position+Vector3.UP*5.0,structure.position)
 structural_ray.exclude=[scene.player.get_rid()]
 var structural_hit: Dictionary=scene.player.get_world_3d().direct_space_state.intersect_ray(structural_ray)
 # The start has a ceiling; inspect from within the envelope instead.
 structural_ray.from=structure.position+Vector3.UP*(float(structure.get_child(1).shape.size.y)*0.5+0.12)
 structural_hit=scene.player.get_world_3d().direct_space_state.intersect_ray(structural_ray)
 if not check(not structural_hit.is_empty() and structural_hit.collider==structure,"Module structure is physical collision geometry"):
  return
 await go(scene,explore_id,Vector3(-4.5,0.1,-1.1))
 scene.player.pitch=0
 scene.player.camera.rotation.x=0
 Input.action_press("forward")
 for frame in range(65):
  await physics_frame
 Input.action_release("forward")
 await physics_frame
 await process_frame
 if not check(scene.player.position.y>1.1 and scene.player.position.z<origin.z-4.6,"Walk up physical stair flight without jumping: "+str(scene.player.position-origin)):
  return
 Input.action_press("back")
 for frame in range(80):
  await physics_frame
  if scene.player.position.y<0.15 and scene.player.position.z>origin.z-1.6: break
 Input.action_release("back")
 for frame in range(12): await physics_frame
 if not check(scene.player.is_on_floor() and scene.player.position.y<0.15 and scene.player.position.z>origin.z-1.6,"Stair descent returns to ground: "+str(scene.player.position-origin)):
  return
 if not check(scene.player.test_move(Transform3D(Basis.IDENTITY,origin+Vector3(4.5,0.06,-1.3)),Vector3(0,0,-3.3)),"Locked vault physically blocks access"):
  return
 await go(scene,explore_id,Vector3(-4.5,1.45,-5.15))
 scene.player.pitch=-0.3
 scene.player.camera.rotation.x=-0.3
 await physics_frame
 var key_hit: Dictionary=scene.ray(2.5)
 if not check(not key_hit.is_empty() and key_hit.collider==scene.key_terminal,"Elevated key reachable"):
  return
 Input.action_press("interact")
 await physics_frame
 await process_frame
 Input.action_release("interact")
 await physics_frame
 if not check(scene.exploration.key_taken and scene.vault_gate.position.y>4.0,"Key opens vault"):
  return
 await go(scene,explore_id,Vector3(4.5,0.1,-3.8))
 scene.player.pitch=-0.3
 scene.player.camera.rotation.x=-0.3
 await physics_frame
 var vault_hit: Dictionary=scene.ray(2.5)
 if not check(not vault_hit.is_empty() and vault_hit.collider==scene.vault_terminal,"Vault interaction"):
  return
 var vault_balance: int=scene.run_state.credits
 Input.action_press("interact")
 await physics_frame
 await process_frame
 Input.action_release("interact")
 await physics_frame
 if not check(scene.exploration.claimed and scene.run_state.credits==vault_balance+70 and not scene.exploration.claim(),"Vault reward once"):
  return
 await go(scene,explore_id,Vector3(0,0.1,3))
 for frame in range(12): await physics_frame
 if not check(scene.save_safe_checkpoint(),"Save explored vault"):
  return
 var vault_profile=load("res://src/progression.gd").new()
 if not check(scene.store.decode(scene.store.path,vault_profile),"Vault checkpoint decode"):
  return
 scene.show_menu()
 scene.profile=vault_profile
 scene.resume_checkpoint()
 if not check(scene.exploration.key_taken and scene.exploration.claimed and scene.vault_gate.position.y>4.0 and not scene.exploration.claim() and scene.run_state.credits==vault_balance+70,"Vault reload without duplicate loot"):
  return
 # Hidden alcove is physically sealed and independent of the key vault.
 # Rebuilt collision bodies need a physics synchronization before sweeping.
 await physics_frame
 await physics_frame
 await process_frame
 origin=scene.layout.center(explore_id)
 var secret_before: int=scene.run_state.credits
 var secret_ammo_before: int=scene.weapon.reserve
 if not check(is_instance_valid(scene.secret_panel) and scene.exploration.has_secret and not scene.exploration.secret_open and not scene.exploration.claim_secret(),"Secret starts closed and cannot be claimed"):
  return
 if not check(scene.player.test_move(Transform3D(Basis.IDENTITY,origin+Vector3(-4.5,0.06,1.3)),Vector3(0,0,3.3)),"Closed panel blocks sweep: "+str(scene.secret_panel.position-origin)):
  return
 await go(scene,explore_id,Vector3(-4.5,0.1,1.25))
 scene.player.rotation.y=PI
 scene.player.pitch=0
 scene.player.camera.rotation.x=0
 await physics_frame
 var panel_hit: Dictionary=scene.ray(2.5)
 if not check(not panel_hit.is_empty() and panel_hit.collider==scene.secret_panel,"Discover concealed panel using ray"):
  return
 Input.action_press("interact")
 await physics_frame
 await process_frame
 Input.action_release("interact")
 await physics_frame
 if not check(scene.exploration.secret_open and not scene.exploration.secret_claimed and scene.secret_panel.position.y>4.0,"Secret panel opens physically"):
  return
 await physics_frame
 if not check(not scene.player.test_move(Transform3D(Basis.IDENTITY,origin+Vector3(-4.5,0.06,1.3)),Vector3(0,0,3.0)),"Opened alcove permits passage"):
  return
 await go(scene,explore_id,Vector3(-4.5,0.1,4.2))
 scene.player.rotation.y=PI
 scene.player.pitch=-0.3
 scene.player.camera.rotation.x=-0.3
 await physics_frame
 var secret_hit: Dictionary=scene.ray(2.5)
 if not check(not secret_hit.is_empty() and secret_hit.collider==scene.secret_terminal,"Secret reward reachable"):
  return
 Input.action_press("interact")
 await physics_frame
 await process_frame
 Input.action_release("interact")
 await physics_frame
 if not check(scene.exploration.secret_claimed and scene.run_state.credits==secret_before+45 and scene.weapon.reserve==secret_ammo_before+18 and not scene.exploration.claim_secret(),"Secret reward granted once"):
  return
 await go(scene,explore_id,Vector3(0,0.1,3))
 for frame in range(12): await physics_frame
 if not check(scene.save_safe_checkpoint(),"Save hidden reserve"):
  return
 var secret_cp: Dictionary=scene.profile.checkpoint.duplicate(true)
 scene.show_menu()
 scene.build_world(true,-1,false,secret_cp)
 if not check(scene.exploration.secret_open and scene.exploration.secret_claimed and scene.secret_panel.position.y>4.0 and scene.run_state.credits==secret_before+45 and not scene.exploration.claim_secret(),"Secret save restores open panel and consumed reward"):
  return
 # V9 retains the 45 structural kits but excludes geometry-v10 vertical routes.
 var v9_checkpoint: Dictionary=secret_cp.duplicate(true)
 v9_checkpoint.geometry_version=9
 scene.show_menu()
 scene.build_world(true,-1,false,v9_checkpoint)
 if not check(scene.geometry_version==9 and scene.exploration_vent.size()==6 and scene.exploration.secret_claimed,"V9 legacy geometry restored"):
  return
 var v9_arena_structures:=0
 var v9_vertical_pieces:=0
 for node in scene.world.get_children():
  if node is StaticBody3D and node.get_meta("module_structure",-1) in [1,2,3]:
   v9_arena_structures+=1
  if node.has_meta("arena_vertical"):
   v9_vertical_pieces+=1
 if not check(v9_arena_structures>=9 and v9_vertical_pieces==0,"V9 arena structures retained without V10 stairs"):
  return
 # V8 service duct: standing player cannot enter, crouched player crosses.
 if not check(scene.exploration_vent.size()==6,"Physical exploration service duct"):
  return
 origin=scene.layout.center(explore_id)
 await go(scene,explore_id,Vector3(4.5,0.1,5.75))
 for frame in range(12): await physics_frame
 Input.action_press("forward")
 for frame in range(35): await physics_frame
 Input.action_release("forward")
 if not check(scene.player.position.z>origin.z+4.9,"Standing capsule blocked by duct roof"):
  return
 Input.action_press("crouch")
 Input.action_press("forward")
 for frame in range(35): await physics_frame
 Input.action_release("forward")
 Input.action_release("crouch")
 for frame in range(8): await physics_frame
 if not check(scene.player.crouched and not scene.player.can_stand(),"Cannot stand inside service duct"):
  return
 Input.action_press("crouch")
 Input.action_press("forward")
 for frame in range(90):
  await physics_frame
  if scene.player.position.z<origin.z+1.9: break
 Input.action_release("forward")
 Input.action_release("crouch")
 for frame in range(10): await physics_frame
 if not check(scene.player.position.z<origin.z+1.9 and not scene.player.crouched and scene.player.is_on_floor(),"Crouch shortcut traversed and standing restored: "+str(scene.player.position-origin)):
  return
 var side_kit_rooms: Dictionary={}
 for node in scene.world.get_children():
  if node is StaticBody3D and node.has_meta("module_structure"):
   var kit_room: int=node.get_meta("module_structure")
   side_kit_rooms[kit_room]=true
   if scene.layout.rooms[kit_room].kind in ["shop","event"]:
    var collider: CollisionShape3D=node.get_child(1)
    var top: float=collider.shape.size.y*0.5
    var kit_ray:=PhysicsRayQueryParameters3D.create(node.position+Vector3.UP*(top+0.08),node.position)
    var side_structure_hit: Dictionary=scene.player.get_world_3d().direct_space_state.intersect_ray(kit_ray)
    if not check(not side_structure_hit.is_empty() and side_structure_hit.collider==node,"Side kit collider exists"):
     return
 for room_id in range(scene.layout.rooms.size()):
  var room_kind: String=scene.layout.rooms[room_id].kind
  if room_kind in ["shop","wheel","cleanser","supply","event"]:
   if not check(side_kit_rooms.has(room_id),"Every side room has authored structures"):
    return
  if room_kind=="event":
   if not check(scene.navigation_rooms.has(room_id),"Event enemy navigation initialized"):
    return
 # V8 retains the duct and side kits, but omits the new arena structures.
 var v8_checkpoint: Dictionary=secret_cp.duplicate(true)
 v8_checkpoint.geometry_version=8
 scene.show_menu()
 scene.build_world(true,-1,false,v8_checkpoint)
 if not check(scene.geometry_version==8 and scene.exploration_vent.size()==6 and scene.exploration.secret_claimed,"V8 legacy service duct restored"):
  return
 for node in scene.world.get_children():
  if not check(not (node.has_meta("module_structure") and node.get_meta("module_structure") in [1,2,3]),"V8 excludes v9 arena structures"):
   return
 # V7 retains transit structures and stairs, but omits v8 additions.
 var v7_checkpoint: Dictionary=secret_cp.duplicate(true)
 v7_checkpoint.geometry_version=7
 scene.show_menu()
 scene.build_world(true,-1,false,v7_checkpoint)
 if not check(scene.geometry_version==7 and scene.exploration_vent.is_empty() and scene.exploration_steps.size()==7 and scene.exploration.secret_claimed,"V7 legacy geometry restored"):
  return
 for node in scene.world.get_children():
  if node.has_meta("module_structure"):
   var previous_room: int=node.get_meta("module_structure")
   if not check(previous_room in [0,4],"V7 only transit kit geometry"):
    return
 # V6 restores the identical room graph and secret state but no v7 stairs or kits.
 var v6_checkpoint: Dictionary=secret_cp.duplicate(true)
 v6_checkpoint.geometry_version=6
 scene.show_menu()
 scene.build_world(true,-1,false,v6_checkpoint)
 if not check(scene.geometry_version==6 and scene.exploration_steps.is_empty() and scene.exploration.secret_claimed,"V6 ramp and secret state preserved"):
  return
 for node in scene.world.get_children():
  if not check(not node.has_meta("module_structure"),"V6 does not instantiate v7 transit structures"):
   return
 # Verify v2 checkpoints reconstruct the old physical platform and avoid new hazards.
 scene.build_world(true,42)
 var legacy_module_cp: Dictionary=scene.profile.checkpoint.duplicate(true)
 legacy_module_cp.geometry_version=3
 scene.show_menu()
 scene.build_world(true,-1,false,legacy_module_cp)
 if not check(scene.geometry_version==3 and not is_instance_valid(scene.exploration_ladder) and is_equal_approx(scene.key_terminal.position.z-scene.layout.center(scene.exploration.room).z,-6.5),"V3 ramp geometry preserved"):
  return
 legacy_module_cp.geometry_version=2
 scene.show_menu()
 scene.build_world(true,-1,false,legacy_module_cp)
 if not check(scene.geometry_version==2 and is_equal_approx(scene.key_terminal.position.z-scene.layout.center(scene.exploration.room).z,-4.8),"V2 key geometry preserved"):
  return
 # Biome mechanics: live electrical warning/damage and forest enemy sight distance.
 scene.build_world(true,42)
 scene.completed_sectors=1
 scene.ended=true
 scene.build_world(true,-1,true)
 if not check(scene.electrical_zones.size()==2,"Two electrical zones in tunnel biome"):
  return
 # New maintenance vault has a ladder rather than the legacy ramp.
 var maintenance_room: int=scene.exploration.room
 var maintenance_center: Vector3=scene.layout.center(maintenance_room)
 if not check(is_instance_valid(scene.exploration_ladder) and scene.geometry_version==10 and not scene.exploration.key_taken,"Maintenance vault uses versioned ladder"):
  return
 await go(scene,maintenance_room,Vector3(-4.5,0.10,-3.15))
 scene.player.pitch=0
 scene.player.camera.rotation.x=0
 for frame in range(10): await physics_frame
 Input.action_press("interact")
 await physics_frame
 await process_frame
 Input.action_release("interact")
 await physics_frame
 if not check(scene.player.ladder==scene.exploration_ladder and not scene.safe_save_reason().is_empty(),"Mount maintenance ladder and prohibit climbing save"):
  return
 Input.action_press("forward")
 for frame in range(65):
  await physics_frame
  if not is_instance_valid(scene.player.ladder): break
 Input.action_release("forward")
 for frame in range(12): await physics_frame
 if not check(not is_instance_valid(scene.player.ladder) and absf(scene.player.position.y-1.8)<0.15,"Maintenance upper landing: "+str(scene.player.position-maintenance_center)):
  return
 # Walk beyond the mount area, then interact with the elevated terminal.
 Input.action_press("forward")
 for frame in range(6): await physics_frame
 Input.action_release("forward")
 scene.player.pitch=-0.3
 scene.player.camera.rotation.x=-0.3
 await physics_frame
 var maintenance_key_hit: Dictionary=scene.ray(2.5)
 if not check(not maintenance_key_hit.is_empty() and maintenance_key_hit.collider==scene.key_terminal and scene.player.nearby_ladder()==null,"Maintenance key reachable beyond ladder interaction"):
  return
 Input.action_press("interact")
 await physics_frame
 await process_frame
 Input.action_release("interact")
 await physics_frame
 if not check(scene.exploration.key_taken and scene.vault_gate.position.y>4.0,"Maintenance key opens physical vault"):
  return
 await go(scene,maintenance_room,Vector3(0,0.1,3))
 for frame in range(12): await physics_frame
 if not check(scene.save_safe_checkpoint(),"Maintenance vault state checkpoint"):
  return
 var maintenance_cp: Dictionary=scene.profile.checkpoint.duplicate(true)
 scene.show_menu()
 scene.build_world(true,-1,false,maintenance_cp)
 if not check(scene.geometry_version==10 and is_instance_valid(scene.exploration_ladder) and scene.exploration.key_taken and scene.vault_gate.position.y>4.0,"Maintenance vault restoration"):
  return
 var circuit=scene.electrical_zones[0]
 var circuit_hp: int=scene.hp
 scene.armor=0
 scene.shield=0
 circuit.tick(0.9,true)
 if not check(scene.hp==circuit_hp and not circuit.active,"Electrical warning before damage"):
  return
 circuit.tick(0.3,false)
 circuit.tick(0.9,true)
 if not check(scene.hp==circuit_hp,"Leaving circuit resets warning"):
  return
 circuit.tick(0.3,true)
 if not check(scene.hp<circuit_hp and circuit.active,"Electrical circuit real damage"):
  return
 scene.completed_sectors=2
 scene.ended=true
 scene.build_world(true,-1,true)
 await go(scene,1)
 var forest_enemy_count:=0
 for node in scene.world.get_children():
  if node is Enemy and node.room_center==scene.layout.center(1):
   if is_equal_approx(node.vision_range,9.5): forest_enemy_count+=1
 if not check(forest_enemy_count==2 and scene.electrical_zones.is_empty(),"Forest enemy perception and biome hazards"):
  return
 # Upward ray in open forest combat center must not hit a ceiling.
 var sky_query:=PhysicsRayQueryParameters3D.create(scene.layout.center(1)+Vector3.UP*3.0,scene.layout.center(1)+Vector3.UP*12.0)
 sky_query.exclude=[scene.player.get_rid()]
 if not check(scene.player.get_world_3d().direct_space_state.intersect_ray(sky_query).is_empty(),"Forest combat room open sky"):
  return
 # Training uses the real 3D weapon controller but never writes expedition progress.
 var practice_xp: int=scene.profile.xp
 var practice_cp: Dictionary=scene.profile.checkpoint.duplicate(true)
 var practice_history: Array=scene.profile.history.duplicate(true)
 var practice_challenges: Dictionary=scene.profile.challenge_progress.duplicate(true)
 scene.ui_language="ru"
 scene.show_menu()
 var guided: Button=scene.ui.find_child("GuidedTraining",true,false)
 guided.pressed.emit()
 await physics_frame
 await physics_frame
 if not check(scene.practice_mode and not scene.in_run and scene.run_state==null and scene.practice_targets.size()==3 and scene.tutorial_active and scene.tutorial_step==0,"Isolated training scene"):
  return
 if not check(scene.heading.text.contains("ОБУЧЕНИЕ 0/10") and scene.tutorial_hint().contains("пройдите два метра"),"Russian training HUD and first lesson render"):
  return
 if not check(not scene.tutorial_purchase(0) and not scene.tutorial_purchase(1) and not scene.tutorial_research() and not scene.open_tutorial_airlock(),"Tutorial prevents skipping lessons"):
  return
 Input.action_press("forward")
 for frame in range(45):
  await physics_frame
  if scene.tutorial_step==1: break
 Input.action_release("forward")
 if not check(scene.tutorial_step==1,"Tutorial movement lesson through input"):
  return
 # Reset position only for the existing deterministic shooting fixture.
 scene.player.position=Vector3(0,0.1,3)
 scene.player.velocity=Vector3.ZERO
 scene.player.pitch=-0.08
 scene.player.camera.rotation.x=-0.08
 await physics_frame
 var training_ammo: int=scene.weapon.magazine
 Input.action_press("fire")
 await physics_frame
 await process_frame
 Input.action_release("fire")
 await physics_frame
 if not check(scene.shots_fired==1 and scene.shots_hit==1 and scene.practice_damage==24 and scene.weapon.magazine==training_ammo-1,"Input-driven training shot and damage"):
  return
 if not check(scene.tutorial_step==2,"Tutorial target-hit lesson"):
  return
 Input.action_press("reload")
 await physics_frame
 await process_frame
 Input.action_release("reload")
 await physics_frame
 if not check(scene.weapon.reload_left>0 and not scene.weapon.reload() and scene.tutorial_reloads==1,"Training reload state"):
  return
 for frame in range(100):
  await physics_frame
  if scene.tutorial_step==3: break
 if not check(scene.tutorial_step==3,"Tutorial waits for completed reload"):
  return
 var flashlight_key:=InputEventKey.new()
 flashlight_key.physical_keycode=KEY_F
 flashlight_key.pressed=true
 Input.parse_input_event(flashlight_key)
 Input.flush_buffered_events()
 await physics_frame
 await process_frame
 var flashlight_release: InputEventKey=flashlight_key.duplicate()
 flashlight_release.pressed=false
 Input.parse_input_event(flashlight_release)
 Input.flush_buffered_events()
 await physics_frame
 if not check(scene.tutorial_step==4 and scene.player.flashlight_enabled and scene.player.flashlight.visible,"Tutorial flashlight through input"):
  return
 Input.parse_input_event(flashlight_key)
 Input.flush_buffered_events()
 await physics_frame
 await process_frame
 Input.parse_input_event(flashlight_release)
 Input.flush_buffered_events()
 await physics_frame
 if not check(not scene.player.flashlight_enabled,"Flashlight toggles off"):
  return
 if not check(scene.weapon.magazine==training_ammo and scene.practice_reset("p9") and scene.shots_fired==0 and scene.practice_damage==0 and not scene.practice_reset("invalid_weapon"),"Training reset and invalid blueprint"):
  return
 if not check(("pulse" in scene.practice_ids)==("pulse" in scene.profile.unlocked),"Training respects researched blueprint pool"):
  return
 # Inject only into the isolated test list; no research or profile change.
 if "pulse" not in scene.practice_ids: scene.practice_ids.append("pulse")
 if not check(scene.practice_reset("pulse"),"Practice pulse equip"):
  return
 scene.weapon.tick(1.0)
 scene.player.pitch=-0.08
 scene.player.recoil_offset=0.0
 scene.player.camera.rotation.x=-0.08
 await physics_frame
 if not check(scene.practice_fire() and scene.practice_damage==0 and not scene.practice_reset("p9"),"Training projectile flight and reset lock"):
  return
 for frame in range(45): await physics_frame
 if not check(scene.shots_fired==1 and scene.shots_hit==1 and scene.practice_damage==85 and scene.practice_reset("p9"),"Training pulse impact and reset after impact"):
  return
 # Input-driven traversal of the practice lane. Teleport only to its start line.
 scene.player.position=Vector3(scene.COURSE_X,0.10,3.0)
 scene.player.velocity=Vector3.ZERO
 scene.player.rotation.y=0.0
 scene.player.pitch=0.0
 scene.player.recoil_offset=0.0
 scene.player.camera.rotation.x=0.0
 for frame in range(12): await physics_frame
 if not check(scene.course_step==1,"Movement course starts on grounded start line"):
  return
 Input.action_press("forward")
 for frame in range(25): await physics_frame
 Input.action_press("jump")
 await physics_frame
 await process_frame
 Input.action_release("jump")
 for frame in range(41): await physics_frame
 Input.action_release("forward")
 await physics_frame
 if not check(scene.course_step==2,"Physical jump hurdle: "+str(scene.player.position)):
  return
 Input.action_press("crouch")
 Input.action_press("forward")
 for frame in range(65): await physics_frame
 if not check(scene.course_step==3 and scene.player.crouched and not scene.player.can_stand(),"Physical crouch gate and stand clearance: "+str(scene.player.position)):
  Input.action_release("forward")
  Input.action_release("crouch")
  return
 for frame in range(45): await physics_frame
 Input.action_release("crouch")
 for frame in range(165):
  await physics_frame
  if scene.course_step==5: break
 Input.action_release("forward")
 await physics_frame
 if not check(scene.course_step==5 and scene.course_best>0.0 and is_equal_approx(scene.course_best,scene.course_time),"Physical ramp and finish: step=%d position=%s"%[scene.course_step,str(scene.player.position)]):
  return
 if not check(scene.tutorial_step==5,"Tutorial movement course lesson"):
  return
 var refill_station: Node3D
 var research_station: Node3D
 for body in scene.stations:
  if body.get_meta("stage")==111: refill_station=body
  if body.get_meta("stage")==112: research_station=body
 if not check(is_instance_valid(refill_station) and is_instance_valid(research_station),"Tutorial stations"):
  return
 await training_interact(scene,refill_station,0.8)
 if not check(scene.tutorial_step==6,"Tutorial refill through E"):
  return
 await training_interact(scene,scene.tutorial_pedestals[0],0.8)
 if not check(scene.tutorial_step==7 and scene.tutorial_run.credits==105 and scene.tutorial_run.cards.get("damage",0)==1 and not scene.tutorial_purchase(0),"Tutorial real card transaction and duplicate rejection"):
  return
 var garage_gate: StaticBody3D=scene.tutorial_garage_gate
 var blueprint: Node3D=scene.tutorial_pedestals[1]
 scene.player.position=Vector3(blueprint.position.x,0.10,blueprint.position.z+1.8)
 scene.player.velocity=Vector3.ZERO
 scene.player.rotation.y=0.0
 scene.player.pitch=0.0
 scene.player.camera.rotation.x=0.0
 for frame in range(12): await physics_frame
 if not check(scene.ray(2.5).get("collider")==garage_gate and not scene.tutorial_purchase(1),"Closed garage physically occludes the blueprint"):
  return
 await training_interact(scene,research_station,0.8)
 if not check(scene.tutorial_step==8 and scene.tutorial_research_done and garage_gate.position.y>4.0 and not scene.tutorial_research(),"Tutorial research lifts the garage gate through E"):
  return
 await training_interact(scene,scene.tutorial_pedestals[1],0.8)
 if not check(scene.tutorial_step==9 and scene.weapon.id=="compact_smg" and scene.tutorial_run.credits==25 and not scene.tutorial_purchase(1),"Tutorial blueprint replaces active weapon and exposes the airlock lesson"):
  return
 # Controlled approach to the outside of the airlock, then real walk and E.
 var airlock: StaticBody3D=scene.tutorial_airlock
 var doorway: Vector3=airlock.position
 scene.player.position=Vector3(doorway.x,0.1,doorway.z-1.6)
 scene.player.velocity=Vector3.ZERO
 scene.player.rotation.y=PI
 scene.player.pitch=0
 scene.player.camera.rotation.x=0
 for frame in range(10): await physics_frame
 Input.action_press("forward")
 for frame in range(25): await physics_frame
 Input.action_release("forward")
 var door_hit: Dictionary=scene.ray(2.5)
 if not check(scene.player.position.z<doorway.z and door_hit.get("collider")==airlock and not scene.tutorial_airlock_open and scene.tutorial_step==9,"Closed training airlock physically blocks progress"):
  return
 Input.action_press("interact")
 await physics_frame
 await process_frame
 Input.action_release("interact")
 await physics_frame
 if not check(scene.tutorial_airlock_open and airlock.position.y>3.0 and scene.tutorial_step==9 and not scene.open_tutorial_airlock(),"Interact opens the gate once; crossing is still required"):
  return
 Input.action_press("forward")
 for frame in range(45):
  await physics_frame
  if scene.tutorial_step==scene.TUTORIAL_TOTAL: break
 Input.action_release("forward")
 if not check(scene.tutorial_step==scene.TUTORIAL_TOTAL and scene.player.position.z>doorway.z+1.0,"Walking through the airlock completes guided training"):
  return
 await capture("55-training-airlock")
 if not check(scene.tutorial_hint().contains("Обучение завершено"),"Russian training completion"):
  return
 print("Guided tutorial: 10 lessons, localized HUD, physical garage and airlock, isolated economy")
 # A new attempt that leaves the lane is abandoned; it cannot overwrite best time.
 var best_time: float=scene.course_best
 scene.player.position=Vector3(scene.COURSE_X,0.1,3)
 scene.player.velocity=Vector3.ZERO
 for frame in range(12): await physics_frame
 if not check(scene.course_step==1 and scene.course_best==best_time,"Course restart retains session best"):
  return
 scene.player.position=Vector3(0,0.1,3)
 await physics_frame
 await physics_frame
 if not check(scene.course_step==0 and scene.course_best==best_time,"Course abort outside lane"):
  return
 # Standalone training staircase: actual walking, bounded headroom and descent.
 if not check(scene.practice_steps.size()==5,"Practice stair geometry"):
  return
 scene.player.position=Vector3(-6.8,0.10,9.3)
 scene.player.velocity=Vector3.ZERO
 scene.player.rotation.y=0.0
 for frame in range(12): await physics_frame
 Input.action_press("forward")
 for frame in range(100):
  await physics_frame
  if scene.player.position.y>0.95 and scene.player.position.z<5.4: break
 Input.action_release("forward")
 for frame in range(8): await physics_frame
 if not check(scene.player.is_on_floor() and absf(scene.player.position.y-1.0)<0.12,"Walk up training stairs without jump: "+str(scene.player.position)):
  return
 Input.action_press("back")
 for frame in range(100):
  await physics_frame
  if scene.player.position.y<0.12 and scene.player.position.z>8.6: break
 Input.action_release("back")
 for frame in range(12): await physics_frame
 if not check(scene.player.is_on_floor() and scene.player.position.y<0.12,"Walk down training stairs: "+str(scene.player.position)):
  return
 scene.player.position=Vector3(-6.8,0.10,9.3)
 scene.player.velocity=Vector3.ZERO
 var low_stair_ceiling: StaticBody3D=scene.box_at(Vector3(-6.8,1.94,8.05),Vector3(2.8,0.12,2.2),Color.GRAY)
 for frame in range(12): await physics_frame
 Input.action_press("forward")
 for frame in range(32): await physics_frame
 Input.action_release("forward")
 if not check(scene.player.position.y<0.14 and scene.player.position.z>8.3,"Stair step refused under low ceiling: "+str(scene.player.position)):
  return
 low_stair_ceiling.queue_free()
 await physics_frame
 await process_frame
 # Vertical training: mount with E, climb with W, dismount onto deck, descend with S.
 if not check(not scene.player.attach_ladder(scene.practice_ladder),"Cannot mount ladder from a remote location"):
  return
 scene.player.position=scene.practice_ladder.to_global(Vector3(0,0.10,0.9))
 scene.player.velocity=Vector3.ZERO
 for frame in range(10): await physics_frame
 Input.action_press("interact")
 await physics_frame
 await process_frame
 Input.action_release("interact")
 await physics_frame
 if not check(scene.player.ladder==scene.practice_ladder,"Ladder mounts through E"):
  return
 Input.action_press("forward")
 for frame in range(85):
  await physics_frame
  if not is_instance_valid(scene.player.ladder): break
 Input.action_release("forward")
 for frame in range(12): await physics_frame
 if not check(not is_instance_valid(scene.player.ladder) and scene.player.is_on_floor() and absf(scene.player.position.y-scene.practice_ladder.height)<0.15 and scene.practice_ladder.to_local(scene.player.position).z<0,"Climb exits on elevated deck: "+str(scene.player.position)):
  return
 Input.action_press("interact")
 await physics_frame
 await process_frame
 Input.action_release("interact")
 await physics_frame
 if not check(scene.player.ladder==scene.practice_ladder,"Top ladder mounting"):
  return
 Input.action_press("back")
 for frame in range(85):
  await physics_frame
  if not is_instance_valid(scene.player.ladder): break
 Input.action_release("back")
 for frame in range(12): await physics_frame
 if not check(not is_instance_valid(scene.player.ladder) and scene.player.position.y<0.15 and scene.player.is_on_floor(),"Ladder descent returns to ground"):
  return
 # Shuttle: position above the deck once, then let the actual physics body carry the player.
 var shuttle=scene.practice_platform
 scene.player.position=shuttle.position+Vector3.UP*0.42
 scene.player.velocity=Vector3.ZERO
 for frame in range(15): await physics_frame
 var riding_from: Vector3=scene.player.position
 var shuttle_from: Vector3=shuttle.position
 var relative_from: Vector3=riding_from-shuttle_from
 if not check(scene.player.is_on_floor() and relative_from.y>0.1 and relative_from.y<0.3,"Player stands on physical shuttle: "+str(relative_from)):
  return
 for frame in range(65): await physics_frame
 var relative_after: Vector3=scene.player.position-shuttle.position
 if not check(scene.player.is_on_floor() and riding_from.distance_to(scene.player.position)>0.4 and relative_from.distance_to(relative_after)<0.55,"Moving platform carries player: "+str(relative_after)):
  return
 scene.set_paused(true)
 var paused_platform: Vector3=shuttle.position
 for frame in range(15): await physics_frame
 if not check(shuttle.position.is_equal_approx(paused_platform),"Platform motion stops on pause"):
  return
 scene.set_paused(false)
 scene.player.position=Vector3(0,-13,0)
 scene.player.velocity=Vector3(0,-20,0)
 if not check(scene.handle_out_of_bounds() and scene.player.position.y>0 and scene.player.velocity==Vector3.ZERO and scene.course_best==best_time,"Practice fall recovers without losing best time"):
  return
 scene.player.position=Vector3(doorway.x,0.1,doorway.z+1.3)
 scene.player.velocity=Vector3.ZERO
 scene.player.rotation.y=PI
 scene.player.pitch=-0.42
 scene.player.camera.rotation.x=-0.42
 for frame in range(12): await physics_frame
 Input.action_press("interact")
 await physics_frame
 await process_frame
 Input.action_release("interact")
 await physics_frame
 await process_frame
 if not check(not scene.practice_mode and scene.profile.xp==practice_xp and scene.profile.checkpoint==practice_cp and scene.profile.history==practice_history and scene.profile.challenge_progress==practice_challenges,"Training leaves profile and checkpoint untouched"):
  return
 # A failed expedition cannot remain stuck under the map or grant duplicate XP.
 scene.build_world(true,42)
 var before_fall_xp: int=scene.profile.xp
 scene.player.position=Vector3(0,-13,0)
 if not check(scene.handle_out_of_bounds() and scene.ended and scene.hp==0 and not scene.handle_out_of_bounds(),"Expedition fall terminates once"):
  return
 await process_frame
 await process_frame
 if not check(scene.results_shown and scene.profile.history[0].reason=="fall" and scene.profile.checkpoint.is_empty() and scene.profile.xp==before_fall_xp,"Fall result recorded without extra XP"):
  return
 scene.show_menu()
 # A second complete expedition validates progression and rewards on a distinct seed.
 scene.profile.class_unlocks.clear()
 scene.profile.selected_class="operator"
 scene.profile.xp=0
 scene.profile.card_level=0
 scene.profile.economy_level=0
 scene.profile.location_level=0
 scene.profile.unlocked.assign(["p9","compact_smg"])
 scene.profile.history.clear()
 scene.profile.checkpoint={}
 scene.can_save=true
 scene.build_world(true,314159)
 for _sector_sweep in range(3):
  if not await kill_rooms(scene):
   return
  if not await use_exit(scene):
   return
 if not check(scene.results_shown and scene.completed_sectors==3 and scene.run_seed==314159 and scene.geometry_version==10 and scene.profile.xp==225 and scene.kills==21 and scene.profile.history.size()==1 and scene.profile.history[0].seed==314159 and scene.profile.history[0].geometry_version==10 and scene.profile.checkpoint.is_empty(),"Second full v10 walkthrough and persisted rewards: seed=%d xp=%d kills=%d history=%s"%[scene.run_seed,scene.profile.xp,scene.kills,str(scene.profile.history)]):
  return
 if not await endless_smoke(scene):
  return
 if not await scenario_modes_smoke(scene):
  return
 scene.show_menu()
 for suffix in ["",".bak",".tmp"]:
  var path: String=ProjectSettings.globalize_path(scene.store.path+suffix)
  if FileAccess.file_exists(path):
   DirAccess.remove_absolute(path)
 await process_frame
 print("Scene smoke passed: expedition, multi-seed full run, classes, controls, navigation, grenades, pulse, card choice and elemental builds")
 quit()

func go_hub_terminal(scene: Node) -> void:
 scene.player.position=Vector3(7,0.1,3)
 scene.player.rotation.y=0
 scene.player.pitch=-0.25
 scene.player.camera.rotation.x=-0.25
 await physics_frame
 await physics_frame
 await process_frame
