extends SceneTree
# Drive the actual form buttons with a guaranteed write failure.
func _initialize() -> void:
 call_deferred("run_test")
func check(ok: bool, detail: String) -> bool:
 if not ok:
  push_error(detail)
  quit(1)
 return ok
func run_test() -> void:
 var scene = preload("res://main.tscn").instantiate()
 scene.settings_path="user://fault_audit_missing_%d_%d/controls.cfg"%[OS.get_process_id(),Time.get_ticks_usec()]
 root.add_child(scene)
 await process_frame
 scene.show_av_settings()
 var volume: HSlider=scene.ui.find_child("MasterVolume",true,false)
 var vsync: CheckButton=scene.ui.find_child("DisplayVsync",true,false)
 var fps: OptionButton=scene.ui.find_child("DisplayFps",true,false)
 var apply: Button=scene.ui.find_child("ApplyDisplay",true,false)
 if not check(volume!=null and vsync!=null and fps!=null and apply!=null,"Display settings controls exist"): return
 volume.value=43
 vsync.button_pressed=false
 fps.select(2)
 apply.pressed.emit()
 if not check(volume.value==100 and vsync.button_pressed and fps.selected==0 and scene.master_volume==1.0 and scene.display_vsync and scene.display_fps==0,"Failed audio/display save rolls back both form and runtime"): return
 var resolution: OptionButton=scene.ui.find_child("DisplayResolution",true,false)
 var keep: Button=scene.ui.find_child("KeepDisplayMode",true,false)
 volume.value=54
 vsync.button_pressed=false
 fps.select(3)
 resolution.select(1)
 apply.pressed.emit()
 keep.pressed.emit()
 if not check(volume.value==100 and vsync.button_pressed and fps.selected==0 and resolution.selected==0 and scene.display_window_size==Vector2i.ZERO,"Failed window preview save rolls back the full form"): return
 scene.show_graphics_settings()
 var shadows: CheckButton=scene.ui.find_child("GraphicsShadows",true,false)
 var fog: CheckButton=scene.ui.find_child("GraphicsFog",true,false)
 var bright: HSlider=scene.ui.find_child("GraphicsBrightness",true,false)
 var motion: CheckButton=scene.ui.find_child("ReducedMotion",true,false)
 var preset: OptionButton=scene.ui.find_child("GraphicsPreset",true,false)
 apply=scene.ui.find_child("ApplyGraphics",true,false)
 shadows.button_pressed=false
 fog.button_pressed=false
 bright.value=135
 motion.button_pressed=true
 apply.pressed.emit()
 if not check(shadows.button_pressed and fog.button_pressed and bright.value==100 and not motion.button_pressed and preset.selected==1 and scene.graphics_shadows and scene.graphics_fog and scene.graphics_brightness==1.0 and not scene.reduced_motion,"Failed graphics save rolls back the full form and runtime"): return
 print("PASS audio/display, display-preview and graphics form rollback")
 quit()
