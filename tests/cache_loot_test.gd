extends SceneTree
const Loot=preload("res://src/cache_loot.gd")
const Cache=preload("res://src/reward_cache.gd")
const Run=preload("res://src/run_state.gd")
const Catalog=preload("res://src/card_catalog.gd")
const Stats=preload("res://src/combat_stats.gd")
var failures:=0
func check(ok: bool,msg: String) -> void:
 if not ok:
  failures+=1
  push_error(msg)
func _initialize() -> void:
 var r:=Run.new()
 r.allowed.append("compact_smg")
 var good:=Loot.weights(100)
 var bad:=Loot.weights(-75)
 check(good[2]>bad[2] and good[4]<bad[4],"Luck changes loot and traps")
 var seen: Dictionary={}
 for i in range(5000):
  var a:=Loot.generate(r,i)
  check(a==Loot.generate(r,i),"Fixed draw")
  check(a.card_id in r.allowed_cards and a.blueprint_id=="compact_smg","Eligible reward")
  seen[a.reward]=true
  check(Loot.generate(r,i,true).reward!="trap","Boss no traps")
 check(seen.size()==5,"All loot types generated")
 var cache:=Cache.new()
 cache.configure({"reward":"blueprint","card_id":"damage","blueprint_id":"compact_smg","hidden":true,"boss":false},"1:1:main")
 check(not cache.describe().contains("compact_smg") and cache.requires_confirmation(),"Hidden details")
 check(cache.claim(r).weapon and r.weapon=="compact_smg" and cache.claim(r).is_empty(),"Replacement once")
 cache.free()
 var trap:=Cache.new()
 trap.reward="trap"
 check(trap.claim(r).damage==12 and trap.claim(r).is_empty(),"Trap once")
 trap.free()
 check(Stats.absorb(12,0,0,float(Stats.snapshot("operator",r).resistance)).hp_loss==12,"Operator receives base trap damage")
 check(Stats.absorb(12,0,0,float(Stats.snapshot("bastion",r).resistance)).hp_loss==11,"Bastion resistance applies to trap")
 var refused:=Cache.new()
 check(refused.decline() and refused.claim(r).is_empty() and not refused.decline(),"Permanent decline")
 refused.free()
 print("Cache loot failures: ",failures)
 quit(1 if failures else 0)
