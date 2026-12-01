extends SceneTree
const R=preload("res://src/run_state.gd")
const C=preload("res://src/card_catalog.gd")
const Choice=preload("res://src/card_choice.gd")
const Services=preload("res://src/service_station.gd")
const Effects=preload("res://src/effects.gd")
var failures:=0
func check(ok: bool,msg: String) -> void:
 if not ok:
  failures+=1
  push_error(msg)
func _initialize() -> void:
 var r:=R.new()
 r.allowed_cards=C.DATA.keys()
 r.allowed.assign(["p9","compact_smg"])
 r.credits=500
 r.cards={"damage":1}
 var group:=Choice.new(r,42)
 var s:=Services.new(r,group,42)
 check(not s.transact("analyze",100,100,25,25,2,2).is_empty() and not group.offers[2].hidden and group.describe(2).contains("Curse:"),"Analyze reveals actual curse")
 check(s.transact("analyze",100,100,25,25,2,2).is_empty(),"No repeated analysis")
 check(not s.transact("duplicate",100,100,25,25,2,2).is_empty() and r.cards.damage==2,"Duplicate")
 check(not s.transact("recycle",100,100,25,25,2,2).is_empty() and r.cards.damage==1,"Recycle")
 var next:=s.replacement("damage")
 check(not next.is_empty() and not s.transact("transform",100,100,25,25,2,2).is_empty() and not r.cards.has("damage") and r.cards.has(next),"Transform deterministic")
 check(s.transact("medical",100,100,25,25,2,2).is_empty(),"Full HP")
 check(s.transact("medical",50,100,25,25,2,2).get("heal",0)==25,"Heal")
 check(s.transact("armor",100,100,25,25,2,2).is_empty(),"Full armor")
 check(s.transact("armor",100,100,0,25,2,2).get("armor",0)==25,"Armor")
 check(s.transact("grenades",100,100,25,25,2,2).is_empty(),"Full grenades")
 check(s.transact("grenades",100,100,25,25,1,2).get("grenades",0)==1,"Grenade")
 check(s.transact("ammo",100,100,25,25,2,2).get("ammo",0)==24,"Ammo")
 check(not s.transact("armory",100,100,25,25,2,2).is_empty() and r.weapon=="compact_smg","Weapon replacement")
 check(not s.transact("altar",100,100,25,25,2,2).is_empty() and r.cards.has(s.altar_card) and Effects.count(r,s.altar_curse)==1,"Altar")
 for id in Services.IDS:
  check(s.transact(id,50,100,0,25,0,2).is_empty(),"One use "+id)
 var empty:=R.new()
 var no_money:=Services.new(empty,Choice.new(empty,1),1)
 check(no_money.transact("medical",50,100,0,25,0,2).is_empty() and empty.credits==0 and no_money.used.is_empty(),"No charge on rejection")
 print("Service failures: ",failures)
 quit(1 if failures else 0)
