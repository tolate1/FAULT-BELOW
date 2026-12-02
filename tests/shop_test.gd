extends SceneTree
const Shop = preload("res://src/shop.gd")
const Run = preload("res://src/run_state.gd")
const Weapon = preload("res://src/weapon.gd")
const Progression = preload("res://src/progression.gd")
var failures := 0
func check(ok: bool, message: String) -> void:
 if not ok:
  failures += 1
  push_error(message)
func _initialize() -> void:
 var state := Run.new()
 state.credits = 300
 state.allowed.append("compact_smg")
 var shop := Shop.new(state,123)
 check(shop.offers[0].id=="compact_smg" and shop.offers[1].kind=="empty","unlocked pool")
 check(shop.buy(0,0),"weapon purchase")
 check(state.weapon=="compact_smg" and state.credits==220,"weapon and price")
 check(not shop.buy(0,0),"duplicate")
 var gun := Weapon.new()
 gun.cooldown=0.8
 check(gun.equip(state.weapon),"equip")
 check(gun.magazine==32 and gun.cooldown==0.8,"new ammo and retained cooldown")
 check(shop.buy(2,0),"card purchase")
 check(state.cards.size()==1,"card recorded")
 var credits := state.credits
 check(not shop.reroll(shop.revision,shop.reroll_cost()) and state.credits==credits,"Reroll locked")
 state.location_level=3
 check(shop.reroll(shop.revision,shop.reroll_cost()),"reroll")
 check(state.credits==credits-20 and shop.reroll_cost()==35,"reroll price")
 check(not shop.buy(2,0),"stale offer")
 var stock:=shop.offers.duplicate(true)
 var rng:=shop.rng.state
 check(not shop.reroll(0,20) and not shop.reroll(1,20),"Reject replay and stale price")
 check(shop.revision==1 and shop.offers==stock and shop.rng.state==rng and state.credits==credits-20,"Rejected quotes do not mutate transaction state")
 check(state.cards.size()==1,"reroll preserves cards")
 state.credits=0
 check(not shop.reroll(shop.revision,shop.reroll_cost()) and not shop.buy(2,1),"affordability")
 for stage in Progression.STAGES:
  for id in stage:
   check(Weapon.DATA.has(id),"catalog missing "+id)
 var shared := Run.new()
 shared.credits=500
 shared.allowed.append("compact_smg")
 var first := Shop.new(shared,42,1)
 check(first.buy(0,0),"first sector blueprint")
 var second := Shop.new(shared,42,2)
 check(second.buy(0,0) and shared.weapon=="p9","cross-sector purchase must not collide")
 print("Shop failures: ",failures)
 quit(1 if failures else 0)
