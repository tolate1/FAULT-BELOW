extends SceneTree
const C=preload("res://src/card_catalog.gd")
const E=preload("res://src/card_events.gd")
const R=preload("res://src/run_state.gd")
const Effects=preload("res://src/effects.gd")
const Stats=preload("res://src/combat_stats.gd")
var failures:=0
func check(ok: bool,msg: String) -> void:
 if not ok:
  failures+=1
  push_error(msg)
func _initialize() -> void:
 var r:=R.new()
 check(C.DATA.size()==32 and Effects.CURSE_IDS.size()==12,"Catalog size")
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
 print("Card engine failures: ",failures)
 quit(1 if failures else 0)
