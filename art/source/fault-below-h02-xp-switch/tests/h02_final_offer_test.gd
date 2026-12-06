extends SceneTree
const Catalog=preload("res://src/card_catalog.gd")
const Showcase=preload("res://src/h02_xp_showcase.gd")
func _initialize() -> void: call_deferred("run_test")
func check(ok: bool, msg: String) -> bool:
 if not ok:
  push_error(msg)
  quit(1)
 return ok
func run_test() -> void:
 if not check(OS.get_environment("FAULT_BELOW_QA_ISOLATED")=="1","Use isolated Godot profile"): return
 var game:=preload("res://main.tscn").instantiate()
 root.add_child(game)
 await process_frame
 game.build_world(false)
 game.profile.xp=250
 game.profile.card_level=Catalog.RESEARCH[0].size()-1
 game.refresh_workshop_cabinets()
 var station: Node3D
 for node in game.stations:
  if int(node.get_meta("stage"))==100: station=node
 if not check(station!=null,"Missing first card case"): return
 var housing:=station.get_node("WorkshopV9")
 var strip:=housing.get_node("OfferLightStrip") as Node3D
 Showcase.payment_visual(station,1.0,0.0,25,true,1.0,225)
 game.h02_pending_visual=station
 if not check(game.profile.research_card(0),"Final card must succeed"): return
 game.workshop_xp.receipt=station
 game.workshop_xp.receipt_progress=game.H02_RECEIPT_LENGTH
 game.tick_h02_receipt(game.H02_RECEIPT_HOLD+game.H02_REEL_SECONDS*.50)
 if not check(not strip.visible and not station.has_meta("h02_cost"),"Sold-out cabinet has no ghost offer"): return
 game.tick_h02_receipt(game.H02_REEL_SECONDS)
 for row in range(4):
  if not check(float(housing.get_node("H02FixedRows/RowDoor%d"%row).get_meta("open_amount"))==0.0,"Sold-out cabinet leaves all four doors closed"): return
 if not check(game.workshop_xp.receipt==null,"Receipt must finish"): return
 print("PASS final offer closes its door without opening an empty next lot")
 quit(0)
