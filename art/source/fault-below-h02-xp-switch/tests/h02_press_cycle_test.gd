extends SceneTree
const Pay=preload("res://src/h02_xp_payment.gd")
const Show=preload("res://src/h02_xp_showcase.gd")
func _initialize() -> void: call_deferred("run_test")
func check(valid: bool,note: String) -> bool:
 if not valid:
  push_error(note)
  quit(1)
 return valid
func run_test() -> void:
 if not check(OS.get_environment("FAULT_BELOW_QA_ISOLATED")=="1","Use isolated Godot profile"): return
 var pay:=Pay.new()
 pay.begin(null,"cross",{"cost":25})
 if not check(is_equal_approx(pay.press_rate(),.64) and is_zero_approx(pay.pulse()),"Cap must start slowly at mechanical rest"): return
 pay.elapsed=.31
 if not check(pay.pulse()>.85 and pay.credited()==0,"First strike is physical before XP debit begins"): return
 pay.elapsed=Pay.LATCH*pay.duration-.00001
 var rate_before:=pay.press_rate()
 var phase_before:=pay.turns()
 pay.elapsed+=.00002
 if not check(absf(pay.turns()-phase_before)<.00025 and pay.press_rate()>rate_before+.4 and pay.lamp_fill()==1.0,"Faster rate starts only at the full contour, without rephasing the cap"): return
 pay.elapsed=pay.duration-.08
 if not check(pay.press_rate()>5.5 and pay.ratio()>.8,"Last strokes must be appreciably faster"): return
 var whole:=Show.trace_at(Show.TRACE_STEPS)
 var partial:=Show.trace_at(18)
 if not check(whole.get_surface_count()==3 and whole.surface_get_material(1).resource_name=="Cut diffuser ribs" and whole.surface_get_arrays(1)[Mesh.ARRAY_VERTEX].size()>partial.surface_get_arrays(1)[Mesh.ARRAY_VERTEX].size(),"Three-part profile with real segmented diffuser geometry"): return
 var game:=preload("res://main.tscn").instantiate()
 root.add_child(game)
 await process_frame
 game.build_world(false)
 game.profile.xp=250
 game.refresh_workshop_cabinets()
 var station:Node3D
 for node in game.stations:
  if int(node.get_meta("stage"))==100: station=node
 if not check(station!=null,"Missing garage cabinet"): return
 var cap:=station.get_node("WorkshopV9/H02Cross").find_child("PressCap",true,false) as Node3D
 var rest:=cap.position.z
 Show.payment_visual(station,.12,1.0,3,false,1.0,250)
 if not check(absf(rest-cap.position.z-Show.PRESS_TRAVEL)<.00001 and cap.get_node("ClockwiseTrace").visible and cap.get_node("RecessedLightGuide").visible,"Optics and digits move with the depressed cap"): return
 game.workshop_xp.station=station
 game.cancel_h02_xp()
 if not check(is_equal_approx(cap.position.z,rest) and not cap.get_node("ClockwiseTrace").visible and game.profile.xp==250,"Release restores travel and lights without deducting XP"): return
 print("PASS delayed acceleration, continuous phase, ribbed diffuser, physical travel and cancellation")
 quit(0)
