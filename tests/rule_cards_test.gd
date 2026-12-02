extends SceneTree
const Layout=preload("res://src/floor_layout.gd")
const Catalog=preload("res://src/card_catalog.gd")
const Run=preload("res://src/run_state.gd")
const Shop=preload("res://src/shop.gd")
const Fortune=preload("res://src/fortune.gd")
const Choice=preload("res://src/card_choice.gd")
func _initialize() -> void:
 for seed_value in range(10000):
  var layout:=Layout.new(seed_value,2,2)
  if not layout.valid() or layout.rooms.size()!=13:
   push_error("Invalid rule layout "+str(seed_value))
   quit(1)
   return
  if seed_value%100==0:
   var duplicate:=Layout.new(seed_value,2,2)
   if layout.rooms!=duplicate.rooms or layout.links!=duplicate.links:
    push_error("Rule layout deterministic")
    quit(1)
    return
 var r:=Run.new()
 r.credits=500
 r.allowed.append("compact_smg")
 r.location_level=3
 r.allowed_cards=Catalog.DATA.keys()
 if not r.grant_card("gambler") or not r.grant_card("gambler") or r.grant_card("gambler"):
  push_error("Rule card cap")
  quit(1)
  return
 var a:=Shop.new(r,42,1)
 var b:=Shop.new(r,42,109)
 if not a.buy(0,0) or not b.buy(1,0) and b.offers[1].kind!="empty":
  push_error("Independent stock")
  quit(1)
  return
 # Second shop generated a weapon before the first purchase: rejects current weapon.
 if b.buy(0,0) or b.offers[0].sold:
  push_error("Stale same-weapon offer")
  quit(1)
  return
 r.cards["reroll_coupon"]=3
 if a.reroll_cost()!=8 or not a.reroll(a.revision,a.reroll_cost()) or a.revision!=1 or b.revision!=0:
  push_error("Independent discounted reroll")
  quit(1)
  return
 var f:=Fortune.new(r,1)
 var g:=Fortune.new(r,2)
 if not f.start() or f.spins!=1 or g.spins!=0 or g.pending!=-1:
  push_error("Wheel isolation")
  quit(1)
  return
 f.tick(4)
 if not f.tick(4).is_empty():
  push_error("Double wheel settlement")
  quit(1)
  return
 var hidden:=Choice.new(r,19)
 var stock:=Shop.new(r,33)
 var stored_id: String=hidden.offers[2].id
 var stored_curse: String=hidden.offers[2].curse
 var mystery_index:=5
 var mystery_id: String=stock.offers[mystery_index].id
 if not r.grant_card("magnifier") or r.grant_card("magnifier"):
  push_error("Magnifier unique")
  quit(1)
  return
 hidden.reveal_information()
 stock.reveal_information()
 if hidden.offers[2].hidden or hidden.offers[2].id!=stored_id or hidden.offers[2].curse!=stored_curse or not stock.offers[mystery_index].revealed or stock.offers[mystery_index].id!=mystery_id:
  push_error("Magnifier must reveal existing immutable reward")
  quit(1)
  return
 r.cards.erase("magnifier")
 hidden.reveal_information()
 stock.reveal_information()
 if hidden.offers[2].hidden or not stock.offers[mystery_index].revealed:
  push_error("Previously revealed information must persist")
  quit(1)
  return
 if not r.grant_card("hoarder") or r.grant_card("hoarder"):
  push_error("Hoarder unique")
  quit(1)
  return
 print("Rule card failures: 0; 10000 expanded layouts")
 quit()
