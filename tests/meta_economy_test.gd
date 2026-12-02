extends SceneTree
const P=preload("res://src/progression.gd")
const R=preload("res://src/run_state.gd")
const S=preload("res://src/shop.gd")
const Store=preload("res://src/profile_store.gd")
var failures:=0
func check(ok: bool,msg: String) -> void:
 if not ok:
  failures+=1
  push_error(msg)
func _initialize() -> void:
 var p:=P.new()
 check(p.starting_credits()==100 and not p.research_economy() and not p.research_location(),"Default and affordability")
 p.xp=1000
 for i in range(3):
  check(p.research_economy() and p.research_location(),"Sequential upgrade")
 check(p.starting_credits()==130 and p.xp==475 and not p.research_economy(),"Caps and exact debit")
 var r:=R.new()
 r.credits=100
 var s:=S.new(r,42)
 check(s.offers.size()==7 and not s.reroll(s.revision,s.reroll_cost()) and r.credits==100,"Locked stock")
 r.location_level=1
 s.generate()
 check(s.offers.size()==8 and s.offers[4].kind=="bundle","Supply bundle")
 check(s.buy(4,0) and r.credits==55 and not s.buy(4,0),"Atomic bundle")
 check(not s.reroll(s.revision,s.reroll_cost()),"Level 1 cannot reroll")
 r.location_level=3
 check(s.reroll(s.revision,s.reroll_cost()) and r.credits==35 and not s.offers[4].sold and not s.buy(4,0),"Unlocked reroll and stale revision")
 check(not s.next_category(),"Category gated")
 p.xp=1000
 for i in range(3):
  check(p.research_location(),"Later locations")
 check(p.location_level==6 and p.xp==550 and not p.research_location(),"Location max")
 r.location_level=5
 r.credits=500
 check(s.next_category() and s.category==1 and s.reroll(s.revision,s.reroll_cost()),"Weapon assortment")
 for i in range(4):
  check(s.offers[i].kind in ["weapon","empty"],"Weapons only")
 check(s.next_category() and s.category==2 and s.reroll(s.revision,s.reroll_cost()),"Card assortment")
 for i in range(4):
  check(s.offers[i].kind=="card","Cards only")
 r.allowed.append("compact_smg")
 check(not r.claim_starter("compact_smg"),"Starter gated")
 r.location_level=6
 check(not r.claim_starter("pulse") and r.claim_starter("compact_smg") and not r.claim_starter("p9") and r.weapon=="compact_smg","Starter single claim, unlocked only")
 var store:=Store.new()
 store.path="user://meta_economy_test.cfg"
 for suffix in ["",".bak",".tmp"]:
  var path:=ProjectSettings.globalize_path(store.path+suffix)
  if FileAccess.file_exists(path):
   DirAccess.remove_absolute(path)
 check(store.save_profile(p),"Save")
 var loaded:=P.new()
 check(store.load_profile(loaded) and loaded.economy_level==3 and loaded.location_level==6 and loaded.xp==550,"Roundtrip")
 var config:=ConfigFile.new()
 config.set_value("profile","version",1)
 config.set_value("profile","xp",50)
 config.set_value("profile","unlocked",["p9"])
 config.save(store.path)
 check(store.load_profile(loaded) and loaded.economy_level==0 and loaded.location_level==0,"Legacy profile")
 config.set_value("profile","location_level",99)
 config.save(store.path)
 check(not store.decode(store.path,loaded),"Invalid level rejected")
 for suffix in ["",".bak",".tmp"]:
  var path:=ProjectSettings.globalize_path(store.path+suffix)
  if FileAccess.file_exists(path):
   DirAccess.remove_absolute(path)
 print("Meta economy failures: ",failures)
 quit(1 if failures else 0)
