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
 check(s.reroll(s.revision,s.reroll_cost()) and not s.buy(6,0,{"hp":50,"max_hp":100}),"Stale revision rejected")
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
 check(Devices.tier_for(4)==1 and Devices.tier_for(5)==2 and Devices.tier_for(6)==3 and Devices.tier_for(7)==4 and Devices.tier_for(8)==5,"Research tier thresholds")
 var advanced:=Run.new()
 advanced.portable_unlocked=true
 advanced.portable_tier=5
 advanced.credits=500
 var wall_shop:=Shop.new(advanced,42,4)
 check(wall_shop.offers[5].id=="portable_barrier" and wall_shop.buy(5,0) and advanced.portable_id=="portable_barrier" and advanced.credits==420,"Barrier transaction")
 var relay_shop:=Shop.new(advanced,42,5)
 check(relay_shop.offers[5].id=="portable_emp" and not relay_shop.buy(5,0),"EMP shares one-slot capacity")
 advanced.portable_charges=0
 advanced.portable_id="portable_turret"
 check(relay_shop.buy(5,0) and advanced.portable_id=="portable_emp" and advanced.credits==330,"EMP transaction")
 check(Sector.valid_stock(Sector.stock(relay_shop),advanced,5),"EMP stock valid")
 var forged:=Sector.stock(relay_shop)
 forged.offers[5].id="portable_barrier"
 forged.offers[5].price=80
 check(not Sector.valid_stock(forged,advanced,5),"Reject wrong device rotation")
 check(not Devices.allowed("portable_emp",4) and not Devices.allowed("portable_barrier",3) and Devices.offer_id(3,3,0)=="portable_medic","Legacy tiers preserve their rotation")
 print("Expanded shop failures: ",failures)
 quit(1 if failures else 0)
