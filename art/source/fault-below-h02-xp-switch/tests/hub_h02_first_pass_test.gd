extends SceneTree

const Catalog=preload("res://src/card_catalog.gd")
const Plan=preload("res://src/hub_h02_plan.gd")
var game: Node
var shell: Node3D

func _initialize() -> void:
 call_deferred("run_test")

func check(ok: bool, note: String) -> bool:
 if not ok:
  push_error(note)
  quit(1)
 return ok

func settle() -> void:
 for i in range(5): await physics_frame

func walk_to(dst: Vector2) -> bool:
 var from: Vector3 = game.player.position
 var step:=Vector3(dst.x-from.x,0,dst.y-from.z)
 var delta:=step.length()
 if delta<.12: return true
 var norm:=step.normalized()
 game.player.rotation.y=atan2(-norm.x,-norm.z)
 game.player.camera.rotation.x=0.0
 game.player.pitch=0.0
 Input.action_press("forward")
 for i in range(210):
  await physics_frame
  var p: Vector3=game.player.position
  if (p-from).dot(norm) >= delta-.07:
   Input.action_release("forward")
   await physics_frame
   return true
 Input.action_release("forward")
 print("walk blocked from ",from," to ",dst," at ",game.player.position)
 return false

func aim_at(p: Vector3) -> void:
 var from: Vector3=game.player.camera.global_position
 var d:=p-from
 game.player.rotation.y=atan2(-d.x,-d.z)
 game.player.pitch=atan2(d.y,Vector2(d.x,d.z).length())
 game.player.camera.rotation.x=game.player.pitch

func press() -> void:
 Input.action_press("interact")
 await physics_frame
 await process_frame
 Input.action_release("interact")
 await process_frame
 await physics_frame

func frames(n: int) -> void:
 for i in range(n): await physics_frame

func aim_cross(id: int) -> void:
 for it in game.stations:
  if int(it.get_meta("stage"))==id:
   var pivot:=it.get_node("WorkshopV9/H02Cross") as Node3D
   aim_at(pivot.to_global(Vector3(0,0,.03584)))
   return

func workshop_item(id: int) -> Node3D:
 for it in game.stations:
  if int(it.get_meta("stage"))==id:
   return it
 return null

func glowing_cells(id: int) -> int:
 var it:=workshop_item(id)
 var total:=0
 for i in range(10):
  if it.get_node("WorkshopV9/H02XPColumn").find_child("Glow%d"%i,true,false).visible:
   total+=1
 return total

func xp_digits(id: int) -> String:
 var label:=workshop_item(id).get_node("WorkshopV9/H02Cross").find_child("RemainingXP",true,false) as Label3D
 return label.text

func inner_live(id: int) -> int:
 var cap:=workshop_item(id).get_node("WorkshopV9/H02Cross").find_child("PressCap",true,false) as Node3D
 var trace:=cap.get_node("ClockwiseTrace") as MeshInstance3D
 return int(trace.get_meta("arc_step",0))

func row_open(id: int,row: int) -> float:
 return float(workshop_item(id).get_node("WorkshopV9/H02FixedRows/RowDoor%d"%row).get_meta("open_amount",0.0))

func mouse_button(down: bool) -> void:
 var ev:=InputEventMouseButton.new()
 ev.button_index=MOUSE_BUTTON_LEFT
 ev.pressed=down
 Input.parse_input_event(ev)

func hit_stage() -> int:
 var t: Dictionary=game.ray(2.5)
 return int(t.collider.get_meta("stage",-1000)) if not t.is_empty() else -1000

func run_test() -> void:
 if not check(OS.get_environment("FAULT_BELOW_QA_ISOLATED")=="1","Set isolated Godot profile"):return
 game=preload("res://main.tscn").instantiate()
 game.settings_path="user://h02-test-settings.cfg"
 game.store.path="user://h02-test-profile.cfg"
 root.add_child(game)
 await process_frame
 var before: int=game.profile.card_level
 game.profile.xp=2000
 game.profile.checkpoint={}
 game.build_world(false)
 await settle()
 shell=game.world.get_node_or_null("HubH02")
 if not check(shell!=null and game.stations.size()==17,"H02 root / interaction count"):return
 var ids: Array[int]=[]
 for item in game.stations: ids.append(int(item.get_meta("stage")))
 ids.sort()
 if not check(ids==[-9,-8,-1,0,1,2,3,100,101,102,103,104,105,106,107,108,113],"Old station IDs must be preserved"):return
 for name in ["D14_Arrival","E08_Service","DrumCollision/GarageDrum","E27Collision/E27_Locker","Fixture_Expedition","Fixture_Service"]:
  if not check(shell.has_node(name),"Missing reusable asset: "+name):return
 if not check(not shell.has_node("Fixture_GarageCards") and not shell.has_node("Fixture_GaragePrints") and not shell.has_node("Key_GarageCards") and not shell.has_node("Key_GaragePrints"),"Garage ceiling pools must be removed"):return
 var garage_ready:=0
 for it in game.stations:
  if it.has_meta("h02_research"):
   if not check(it.get_meta("h02_model","")=="workshop_v9" and it.has_node("WorkshopV9/Shutter") and it.has_node("WorkshopV9/OfferWindow"),"Authored V9 asset on each research tier"):return
   var locked: bool=int(it.get_meta("h02_index"))>0
   var housing:=it.get_node("WorkshopV9") as Node3D
   var offer:=housing.get_node("OfferWindow/Preview")
   var variant: String="Card" if it.get_meta("h02_cards") else "Blueprint"
   if not check(offer.find_child(variant,true,false)!=null and offer.find_child("Physical"+variant,true,false)==null,"Must reuse the stock Workshop V9 paper"):return
   if not check(housing.get_node("OfferLightStrip").visible==(not locked),"Only an available stock item is lit"):return
   if not check(housing.get_node("OfferLightStrip/CabinetBounce") is SpotLight3D,"Garage lighting must originate inside the cabinet"):return
   if not check(housing.has_node("H02XPColumn/BatteryAssembly") and housing.get_node("H02XPColumn").get_meta("cells",[]).size()==10,"Installed battery assembly with ten separately controlled lenses"):return
   var cell:=housing.get_node("H02XPColumn").find_child("Glow0",true,false) as MeshInstance3D
   var green:=cell.get_active_material(0) as StandardMaterial3D
   if not check(green.emission.g>green.emission.r*1.25,"Battery segments must be green"):return
   var button:=housing.get_node("H02Cross") as Node3D
   var cap:=button.find_child("PressCap",true,false) as Node3D
   if not check(cap!=null and button.find_children("Medkit_*","",true,false).is_empty(),"Green switch exists, with no medical case attached"):return
   var cap_parts:=cap.find_children("*","MeshInstance3D",true,false)
   if not check(cap_parts.size()>10 and cap.has_node("FocusHairline") and cap.has_node("ClockwiseTrace") and cap.has_node("ReadoutLens") and cap.has_node("RemainingXP"),"Stepped moving cap with independent light and digits"):return
   if not check(housing.get_node("H02XPColumn").position.x>button.position.x,"Right XP meter stays to the right of the cross"):return
   if not check(xp_digits(int(it.get_meta("stage")))==("—" if locked else ("25" if it.get_meta("h02_cards") else "50")),"Digits show the current price only for available offers"):return
   for part in cap_parts:
    var physical_part:=part as MeshInstance3D
    if not check((physical_part.name=="ClockwiseTrace" and physical_part.mesh==null) or (physical_part.mesh!=null and physical_part.get_aabb().size.z<.027),"Moving assembly is shallow, with no medkit volume"):return
   var test_showcase=preload("res://src/h02_xp_showcase.gd")
   var off:=button.to_global(Vector3(.13,0,.03584))
   var direction: Vector3=-button.global_basis.z.normalized()
   if not check(not test_showcase.cross_aimed(it,off-direction,direction),"Clicking past the cap must not start a purchase"):return
   var meter:=housing.get_node("H02XPColumn/BatteryAssembly") as Node3D
   var bounds:=AABB()
   for mesh in meter.find_children("*","MeshInstance3D",true,false):
    var box: AABB=(meter.global_transform.affine_inverse()*(mesh as MeshInstance3D).global_transform)*(mesh as MeshInstance3D).get_aabb()
    bounds=box if bounds.size==Vector3.ZERO else bounds.merge(box)
   if not check(bounds.size.x>.125 and bounds.size.y>.455,"Large battery revision required"):return
   if not check(it.get_node("WorkshopV9/OfferLightStrip/ContinuousDiffuser") is MeshInstance3D,"Continuous visible diffuser required"):return
   if not check(it.get_node("WorkshopV9/Shutter").visible==locked,"Garage shutter must represent profile state"):return
   garage_ready+=1
 if not check(garage_ready==9,"Nine authored garage stations"):return
 for it in game.stations:
  var id: int=it.get_meta("stage")
  if id in [-9,-8,105,106,107,108,113]:
   if not check(it.has_meta("h02_model") and not it.get_child(0).visible,"Playable station must use an authored asset: "+str(id)):return
   if id in [-9,-8,105,106]:
    if not check(it.get_meta("h02_model")=="h02_control_console" and it.has_node("AuthoredTerminal"),"T-17 model missing: "+str(id)):return
   if id==-8:
    if not check(it.has_node("H02AgentReadout") and not it.get_node("H02AgentReadout").text.is_empty(),"Class display not attached"):return
 var count:=0
 for child in shell.get_children():
  if child.name.begins_with("Wall_"): count+=1
 if not check(count==Plan.WALLS.size(),"Full wall projection"):return
 if not check(await walk_to(Vector2(0,-4.75)),"Direct route from start to expedition"):return
 aim_at(Vector3(0,1.27,-6.10))
 if not check(hit_stage()==-1,"Original expedition trigger on visible door"):return
 print("PASS direct route and expedition body")
 if not check(await walk_to(Vector2(-.2,2.06)) and await walk_to(Vector2(-7.66,2.06)) and await walk_to(Vector2(-7.66,1.36)),"Garage entrance"):return
 aim_cross(100)
 if not check(hit_stage()==100,"First cards not visible from assigned interaction spot"):return
 var balance: int=game.profile.xp
 await frames(3)
 var line:=workshop_item(100).get_node("WorkshopV9/H02Cross").find_child("FocusHairline",true,false) as MeshInstance3D
 if not check(line.visible and inner_live(100)==0,"Hover shows only the hairline, not green progress"):return
 var name_plate:=workshop_item(100).get_node("WorkshopV9/OfferWindow/Preview/OfferName") as Label3D
 var old_name:=name_plate.text
 var face:=workshop_item(100).get_node("WorkshopV9/H02Cross") as Node3D
 var rest:=face.transform
 mouse_button(true)
 await frames(4)
 if not check(inner_live(100)>0 and glowing_cells(100)==0,"Chasing strip runs before payment meter fills"):return
 await frames(79)
 if not check(game.workshop_xp.station!=null and xp_digits(100)=="25" and glowing_cells(100)==0,"Run-up light precedes XP while the button is held"):return
 await frames(287)
 if not check(game.workshop_xp.ratio()>.10 and game.profile.xp==balance,"Late countdown accelerates without early debiting"):return
 if not check(xp_digits(100)==str(25-game.workshop_xp.credited()) and int(xp_digits(100))<25,"Digits reflect remaining XP without charging early"):return
 if not check(inner_live(100)==80,"Circuit stays fully lit through the actual transfer"):return
 var lit:=glowing_cells(100)
 if not check(lit>0 and lit<10,"Vertical meter lights partial cells before debit"):return
 if not check(workshop_item(100).get_node("WorkshopV9/H02XPColumn").find_child("Glow0",true,false).visible,"Vertical meter fills from the bottom"):return
 mouse_button(false)
 await frames(3)
 if not check(game.profile.xp==balance and game.profile.card_level==before and game.workshop_xp.station==null and glowing_cells(100)==0,"Partial payment cancelled and meter reset safely"):return
 if not check(xp_digits(100)=="25" and inner_live(100)==0,"Cancellation restores number and clears inner progress"):return
 mouse_button(true)
 await frames(31)
 aim_at(Vector3(-5,1.3,1.2))
 await frames(4)
 if not check(game.workshop_xp.station==null and game.profile.xp==balance and not line.visible,"Turning away cancels and clears focus"):return
 aim_cross(100)
 await frames(105)
 if not check(game.profile.xp==balance and game.workshop_xp.station==null,"Re-aim with same held click must not restart"):return
 mouse_button(false)
 await frames(3)
 mouse_button(true)
 await frames(420)
 if not check(game.profile.card_level==before+1 and game.profile.xp==balance-25,"Real cross click commits exactly one card and exact XP"):return
 if not check(glowing_cells(100)==10 and xp_digits(100)=="0" and name_plate.text==old_name,"Receipt holds old item, full meter and zero"):return
 var saw_dark_receipt:=false
 var saw_overlap:=false
 var saw_upper_close:=false
 for i in range(165):
  await physics_frame
  var upper:=row_open(100,0)
  var lower:=row_open(100,1)
  var old:=workshop_item(100).get_node_or_null("WorkshopV9/H02Outgoing") as Node3D
  if old==null and name_plate.text==old_name and inner_live(100)==80 and not face.find_child("ClockwiseTrace",true,false).visible:
   saw_dark_receipt=xp_digits(100)=="0" and glowing_cells(100)==10
  if old!=null and old.visible and face.visible and upper>0 and lower>0 and face.rotation.x<-.2:
   var outgoing_cross:=old.get_node("H02Cross") as Node3D
   var outgoing_digits:=outgoing_cross.find_child("RemainingXP",true,false) as Label3D
   if outgoing_cross.rotation.x<-.2:
    if not check(outgoing_cross.position.y>face.position.y+.38 and outgoing_digits.text=="0" and name_plate.text!=old_name,"Two separate tilted faces overlap without changing the paid upper receipt"):return
    saw_overlap=true
  if upper==0 and lower>.2: saw_upper_close=true
 if not check(saw_dark_receipt and saw_overlap and saw_upper_close and row_open(100,1)==1 and row_open(100,0)==0 and face.position.y<rest.origin.y-.56 and face.basis.is_equal_approx(rest.basis),"Dim, overlap, then settle in a different row"):return
 if not check(workshop_item(100).get_node("WorkshopV9/BadgeCharge0").visible,"Badge records the completed step"):return
 print("PASS run-up, late countdown, hold, and overlapping independent hinges")
 if not check(game.profile.card_level==before+1 and game.profile.xp==balance-25,"Held cross never buys the next item"):return
 mouse_button(false)
 await frames(3)
 aim_cross(100)
 var saved_balance: int=game.profile.xp
 game.profile.xp=0
 mouse_button(true)
 await frames(27)
 if not check(game.workshop_xp.station==null and game.profile.card_level==before+1 and game.profile.xp==0,"Unaffordable state cannot be charged"):return
 mouse_button(false)
 await frames(3)
 game.profile.xp=saved_balance
 print("PASS accelerated XP, cross click, cancellation, one item per hold, balance guard")
 if not check(await walk_to(Vector2(-7.66,-2.90)) and await walk_to(Vector2(-8.98,-2.96)),"Access to authored blueprint terminal"):return
 aim_at(Vector3(-9.12,1.18,-4.31))
 if not check(hit_stage()==0,"First blueprint not visible from terminal front"):return
 var old: int=game.profile.unlocked.size()
 var print_balance: int=game.profile.xp
 var normal_store: String=game.store.path
 game.store.path="user://absent-folder/h02-should-fail.cfg"
 Input.action_press("interact")
 await frames(420)
 if not check(game.profile.unlocked.size()==old and game.profile.xp==print_balance,"Failed save rolls back blueprint and XP"):return
 Input.action_release("interact")
 await frames(3)
 game.store.path=normal_store
 Input.action_press("interact")
 await frames(420)
 if not check(game.profile.unlocked.size()==old+1 and game.profile.xp==print_balance-50,"Keyboard hold buys blueprint and charges exact XP"):return
 Input.action_release("interact")
 await frames(3)
 if not check(await walk_to(Vector2(-7.6,-2.90)) and await walk_to(Vector2(-.25,-2.90)),"Garage-through-prep shortcut"):return
 print("PASS garage shortcut, paid card and blueprint, failed-save XP rollback")
 if not check(await walk_to(Vector2(.0,1.89)) and await walk_to(Vector2(6.36,1.89)) and await walk_to(Vector2(6.36,-.65)),"Archive access"):return
 aim_at(Vector3(5.47,1.18,-2.18))
 if not check(hit_stage()==107,"Archive station visibility"):return
 await press()
 if not check(is_instance_valid(game.hub_station_overlay),"Archive interaction"):return
 game.close_hub_station_panel()
 await settle()
 if not check(await walk_to(Vector2(6.36,1.74)) and await walk_to(Vector2(7.59,1.74)) and await walk_to(Vector2(7.59,3.38)),"Clear path into practice alcove"):return
 aim_at(Vector3(7.67,.91,4.62))
 if not check(hit_stage()==108,"SH04 range target"):return
 await press()
 if not check(game.practice_mode and not game.in_run and game.profile.checkpoint.is_empty(),"Training launched without campaign change"):return
 print("PASS archive, SH04 and isolated training")
 game.use_h02_hub=false
 game.build_world(false)
 await settle()
 if not check(game.world.has_node("BunkerPresentation") and not game.world.has_node("HubH02"),"Legacy switch / previous world preserved"):return
 print("PASS previous hub reachable and unchanged; total H02 wall bodies: ",count)
 quit(0)
