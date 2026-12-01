extends SceneTree
const Classes=preload("res://src/classes.gd")
const Stats=preload("res://src/combat_stats.gd")
const Run=preload("res://src/run_state.gd")
const Ability=preload("res://src/ability_state.gd")
const Profile=preload("res://src/progression.gd")
const Weapon=preload("res://src/weapon.gd")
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
 var profile:=Profile.new()
 profile.xp=1000
 check(not profile.unlock_class("phantom"),"Prerequisite")
 for i in range(3):
  profile.purchase(0)
 check(profile.unlock_class("phantom") and profile.class_available("phantom"),"Research")
 check(not profile.unlock_class("phantom"),"No duplicate class research")
 r.cards={"fortification":2,"composite":1,"precision":2,"tech":1,"reset":2,"extended_mag":1,"iron_will":1}
 var snapshot:=Stats.snapshot("bastion",r)
 check(snapshot.max_hp==190 and snapshot.max_armor==90,"Health/armor")
 check(is_equal_approx(snapshot.critical_chance,0.2) and is_equal_approx(snapshot.resistance,0.2),"Crit/resist")
 check(is_equal_approx(snapshot.cooldown,0.7) and is_equal_approx(snapshot.technology,1.25),"Cooldown/technology")
 var gun:=Weapon.new()
 gun.set_capacity_multiplier(1.25)
 check(gun.capacity()==15 and gun.magazine==12,"Capacity no free ammo")
 gun.magazine=15
 var before:=gun.magazine+gun.reserve
 gun.set_capacity_multiplier(1.0)
 check(gun.magazine==12 and gun.magazine+gun.reserve==before,"Capacity conservation")
 print("Classes failures: ",failures)
 quit(1 if failures else 0)
