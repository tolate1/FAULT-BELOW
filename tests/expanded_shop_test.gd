extends SceneTree
const Shop=preload("res://src/shop.gd")
const Run=preload("res://src/run_state.gd")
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
 print("Expanded shop failures: ",failures)
 quit(1 if failures else 0)
