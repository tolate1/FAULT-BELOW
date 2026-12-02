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
 check(Config.valid_mode(Config.ENDLESS) and not Config.valid_mode("invalid") and Config.biome(4)==1 and Config.biome(7)==1,"Distinct loop mode and biome repeat")
 check(Config.floor_seed(42,1)==42 and Config.floor_seed(42,4)==300051 and Config.floor_seed(42,4)!=Config.floor_seed(42,1),"Depth changes the seed when a biome repeats")
 check(Config.threat_counts(Config.ENDLESS,1)=={1:2,2:3,3:1} and Config.threat_counts(Config.ENDLESS,4)=={1:3,2:3,3:1} and Config.threat_counts(Config.ENDLESS,7)=={1:3,2:4,3:1},"Growing encounter budget")
 check(Config.health_scale(Config.ENDLESS,7)>Config.health_scale(Config.ENDLESS,4) and Config.health_scale(Config.ENDLESS,21)==Config.health_scale(Config.ENDLESS,4096) and Config.strike_scale(Config.EXPEDITION,3)==1.0,"Combat scaling plateaus")
 check(Config.endless_xp(4,"extracted","standard")==80 and Config.endless_xp(4,"combat","standard")==40 and Config.endless_xp(4,"abandoned","standard")==0 and Config.endless_xp(4096,"extracted","anomaly")==450,"Bounded endless settlements")
 check(Config.valid_rules(Config.TRIAL,{"trial":"last_reserve"},314159,"high") and not Config.valid_rules(Config.TRIAL,{"trial":"last_reserve"},42,"high"),"Fixed trial contract validation")
 check(Config.deadline(Config.TRIAL,{"trial":"last_reserve"})==240.0 and Config.has_modifier(Config.TRIAL,{"trial":"last_reserve"},"scarcity"),"Trial timer and conditions")
 check(Config.valid_rules(Config.CUSTOM,{"modifiers":["armored","marked","scarcity"]},42,"standard") and not Config.valid_rules(Config.CUSTOM,{"modifiers":["marked","marked"]},42,"standard") and not Config.valid_rules(Config.EXPEDITION,{"modifiers":[]},42,"standard"),"Custom rules are canonical and isolated")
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
