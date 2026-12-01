extends SceneTree
const C=preload("res://src/card_catalog.gd")
const E=preload("res://src/card_events.gd")
const R=preload("res://src/run_state.gd")
const Effects=preload("res://src/effects.gd")
const Stats=preload("res://src/combat_stats.gd")
const Choice=preload("res://src/card_choice.gd")
const Ability=preload("res://src/ability_state.gd")
var failures:=0
func check(ok: bool,msg: String) -> void:
 if not ok:
  failures+=1
  push_error(msg)
func _initialize() -> void:
 var r:=R.new()
 check(C.DATA.size()==39 and Effects.CURSE_IDS.size()==12,"Catalog size")
 check(C.add(r.cards,"last_round") and not C.add(r.cards,"last_round"),"Unique cap")
 check(not C.add(r.cards,"invalid"),"Unknown card rejected")
 var a:=RandomNumberGenerator.new()
 var b:=RandomNumberGenerator.new()
 a.seed=42
 b.seed=42
 for i in range(1000):
  var id:=C.pick(a,r.cards,50)
  check(id==C.pick(b,r.cards,50) and C.DATA.has(id) and id!="last_round","Deterministic eligible draw")
 check(C.weight(4,100,0)>C.weight(4,0,0) and C.weight(0,100,0)==50.0,"Luck weights")
 r.cards={"fire_rounds":5,"cryo_rounds":5,"conduction":5,"thermal_shock":1}
 var ev:=E.new(42)
 ev.begin_shot()
 var n:=0
 for i in range(100):
  var h:=ev.hit_effects(r.cards,true,100,1.0)
  n+=int(h.fire)+int(h.cold)+int(h.chain)
 check(n<=E.MAX_PROCS and ev.budget==0,"Bounded proc chain")
 r.cards={"contract":2,"fragility":1,"heavy_caliber":1}
 check(Effects.price(r,100)==80 and is_equal_approx(Effects.damage(r),1.85),"Price / damage")
 check(Stats.snapshot("operator",r).max_hp==70,"Risk tradeoff")
 Effects.add_curse(r,"faceless")
 check(Effects.cleanse(r,"faceless",true),"New curse cleanse")
 var choices:=Choice.new(r,19)
 var repeat:=Choice.new(r,19)
 check(choices.offers==repeat.offers and choices.offers.size()==3,"Deterministic physical choice")
 check(choices.offers[2].hidden and not choices.describe(2).contains(str(C.DATA[choices.offers[2].id][0])),"Hidden card not disclosed")
 var before_curses:=Effects.total_curses(r)
 check(not choices.claim(2).is_empty() and Effects.total_curses(r)==before_curses+1,"Risk grants card and curse")
 check(choices.claim(0).is_empty() and choices.decline().is_empty(),"Choice cannot double claim")
 r.cards["recycler"]=2
 var decline:=Choice.new(r,2)
 var balance:=r.credits
 check(not decline.decline().is_empty() and r.credits==balance+40 and decline.claim(0).is_empty(),"Decline reward")
 r.cards["purifier"]=1
 Effects.add_curse(r,"mirror")
 balance=r.credits
 check(Effects.cleanse(r,"mirror",true) and r.credits==balance+15,"Cleanse reward")
 var ability:=Ability.new()
 ability.spend_grenade()
 ability.set_grenade_capacity(3)
 check(ability.grenades==2 and ability.grenade_capacity==3,"Reserve capacity delta")
 ability.set_grenade_capacity(3)
 check(ability.grenades==2,"No repeated refill")
 ability.refill_grenades(9)
 check(ability.grenades==3,"Refill cap")
 print("Card engine failures: ",failures)
 quit(1 if failures else 0)
