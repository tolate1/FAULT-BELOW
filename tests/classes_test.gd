extends SceneTree
const Classes=preload("res://src/classes.gd")
const Stats=preload("res://src/combat_stats.gd")
const Run=preload("res://src/run_state.gd")
const Ability=preload("res://src/ability_state.gd")
var failures:=0
func check(ok: bool,msg: String) -> void:
 if not ok:
  failures+=1
  push_error(msg)
func _initialize() -> void:
 var r:=Run.new()
 check(Classes.available("medic") and not Classes.available("phantom"),"Availability")
 check(Stats.snapshot("medic",r).max_hp==110,"Medic max HP")
 check(is_equal_approx(Stats.snapshot("engineer",r).technology,1.2),"Technology")
 r.cards["cadence"]=2
 check(is_equal_approx(Stats.snapshot("operator",r,true).cadence,1.3*1.35),"Stacking")
 var d:=Stats.absorb(20,5,7,0.0)
 check(d.shield==0 and d.armor==0 and d.hp_loss==8,"Damage order")
 var a:=Ability.new("operator")
 check(a.activate() and not a.activate(),"No ability spam")
 check(a.tick(6.0) and a.cooldown==19.0,"Duration vs cooldown")
 a.leave_sector()
 check(a.cooldown==19.0,"No reset exploit")
 check(a.spend_grenade() and a.spend_grenade() and not a.spend_grenade(),"Charges")
 print("Classes failures: ",failures)
 quit(1 if failures else 0)
