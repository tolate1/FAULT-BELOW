extends SceneTree
const Config=preload("res://src/run_config.gd")
const Encounters=preload("res://src/encounters.gd")
const Effects=preload("res://src/effects.gd")
const Discoveries=preload("res://src/discoveries.gd")
var failures:=0
func check(ok: bool,msg: String) -> void:
 if not ok:
  failures+=1
  push_error(msg)
func _initialize() -> void:
 check(Config.parse_seed("")==-1 and Config.parse_seed("42")==42 and Config.parse_seed("4294967295")==4294967295,"Valid seeds")
 for s in ["-1","+1","12.5","123a","4294967296","99999999999"]:
  check(Config.parse_seed(s)==-2,"Reject "+s)
 check(Config.xp(3,true,"standard")==225 and Config.xp(3,true,"high")==281 and Config.xp(3,true,"anomaly")==338,"Difficulty XP")
 for s in range(1,4):
  for room in [1,2]:
   for risk in Config.IDS:
    check(Encounters.roster(s,room,risk).size()==room+1,"Stable mandatory count")
   check(Encounters.roster(s,room,"standard")!=Encounters.roster(s,room,"anomaly"),"Different encounters")
 check(not Encounters.elite(1,1,0,42,"anomaly").is_empty() and Encounters.elite(1,1,0,42)=="","Difficulty elites")
 for seed in range(32):
  check(Config.starting_curse(seed) in Effects.CURSE_IDS,"Starting curse")
 var delta:=Discoveries.difference({"enemies":{"runner":true}},{"enemies":{"runner":true},"defeated":{"runner":true}})
 check(delta=={"defeated":{"runner":true}} and Discoveries.valid_delta(delta,Effects.CURSE_IDS),"New defeat without duplicate discovery")
 print("Run config failures: ",failures)
 quit(1 if failures else 0)
