extends SceneTree
const Shop=preload("res://src/shop.gd")
const Run=preload("res://src/run_state.gd")
const Devices=preload("res://src/device_catalog.gd")
const Sector=preload("res://src/sector_snapshot.gd")
var failures:=0
func check(ok: bool,msg: String) -> void:
 if not ok:
  failures+=1
  push_error(msg)
func _initialize() -> void:
 var r:=Run.new()
 r.credits=500
 r.allowed.append("compact_smg")
 r.portable_unlocked=true
 var s:=Shop.new(r,42)
 check(s.offers.size()==7 and s.offers[4].kind=="mystery" and s.offers[5].kind=="device","Expanded stock")
 var mystery: String=s.offers[4].id
 check(mystery in r.allowed_cards and not s.describe(4).contains(mystery),"Hidden eligible card")
 check(s.buy(4,0) and r.cards.has(mystery) and r.credits==450 and not s.buy(4,0),"Mystery single transaction")
 check(s.buy(5,0) and r.portable_charges==1 and r.credits==380,"Portable device")
 check(not s.buy(6,0,{"hp":100,"max_hp":100}) and r.credits==380,"Full HP rejection")
 check(s.buy(6,0,{"hp":50,"max_hp":100}) and r.credits==350 and not s.buy(6,0,{"hp":50,"max_hp":100}),"Medical once")
 r.location_level=3
 check(s.reroll() and not s.buy(6,0,{"hp":50,"max_hp":100}),"Stale revision rejected")
 check(not s.buy(6,1) and r.portable_charges==1,"Full device inventory")
 check(s.describe(0).contains("replaces"),"Weapon comparison")
 var locked:=Run.new()
 var stock:=Shop.new(locked,42)
 check(stock.offers[5].kind=="empty" and not stock.buy(5,0),"Device locked")
 var support:=Run.new()
 support.credits=500
 support.portable_unlocked=true
 support.portable_tier=3
 var scanner:=Shop.new(support,42,2)
 check(scanner.offers[5].id=="portable_scanner" and scanner.offers[5].price==55 and scanner.describe(5).contains("Field scanner"),"Scanner offer")
 check(scanner.buy(5,0) and support.portable_id=="portable_scanner" and support.portable_charges==1 and support.credits==445,"Scanner purchase retains kind")
 var medic:=Shop.new(support,42,3)
 check(medic.offers[5].id=="portable_medic" and not medic.buy(5,0) and support.credits==445,"Shared slot blocks replacement")
 support.portable_charges=0
 support.portable_id="portable_turret"
 check(medic.buy(5,0) and support.portable_id=="portable_medic" and support.credits==380,"Medical beacon purchase")
 var stock_data:=Sector.stock(medic)
 check(Sector.valid_stock(stock_data,support,3),"Typed device stock valid")
 stock_data.offers[5].price=1
 check(not Sector.valid_stock(stock_data,support,3),"Reject forged device price")
 stock_data=Sector.stock(medic)
 stock_data.offers[5].id="portable_scanner"
 check(not Sector.valid_stock(stock_data,support,3),"Reject substituted device kind")
 check(Devices.tier_for(4)==1 and Devices.tier_for(5)==2 and Devices.tier_for(6)==3,"Research tier thresholds")
 print("Expanded shop failures: ",failures)
 quit(1 if failures else 0)
