extends SceneTree
const P=preload("res://src/progression.gd")
const C=preload("res://src/card_catalog.gd")
const R=preload("res://src/run_state.gd")
const S=preload("res://src/shop.gd")
const F=preload("res://src/fortune.gd")
const Choice=preload("res://src/card_choice.gd")
const Store=preload("res://src/profile_store.gd")
var failures:=0
func check(ok: bool,msg: String) -> void:
 if not ok:
  failures+=1
  push_error(msg)
func _initialize() -> void:
 var p:=P.new()
 check(p.card_pool().size()==10 and not p.research_card(0),"Starter / affordability")
 p.xp=10000
 check(not p.research_card(1),"No stage skip")
 var r:=R.new()
 r.allowed_cards=p.card_pool()
 check(not r.grant_card("second_wind"),"Locked card cannot be granted")
 for seed_value in range(100):
  var shop:=S.new(r,seed_value)
  for offer in shop.offers:
   if offer.kind=="card":
    check(offer.id in r.allowed_cards,"Shop gated")
  var choice:=Choice.new(r,seed_value)
  for offer in choice.offers:
   check(offer.id in r.allowed_cards,"Choice gated")
  r.credits=10000
  var fortune:=F.new(r,seed_value)
  check(fortune.start(),"Spin")
  if fortune.pending in [0,7]:
   check(fortune.pending_id in r.allowed_cards,"Wheel gated")
  fortune.tick(4.0)
  r.cards.clear()
 var seen: Dictionary={}
 for id in C.STARTER:
  seen[id]=true
 var start_xp:=p.xp
 var total_cost:=0
 for stage in range(C.RESEARCH.size()):
  for id in C.RESEARCH[stage]:
   check(not seen.has(id) and C.DATA.has(id),"Catalog partition")
   seen[id]=true
   check(p.research_card(stage),"Sequential research")
   total_cost+=int(C.RESEARCH_COSTS[stage])
   check(id in p.card_pool() and not id in r.allowed_cards,"New unlock only next run")
  check(not p.research_card(stage),"Completed stage")
 check(p.card_level==C.RESEARCH_TOTAL and p.card_pool().size()==C.DATA.size() and seen.size()==C.DATA.size() and p.xp==start_xp-total_cost,"Complete catalog and debit")
 var store:=Store.new()
 store.path="user://card_research_test.cfg"
 for suffix in ["",".bak",".tmp"]:
  var path:=ProjectSettings.globalize_path(store.path+suffix)
  if FileAccess.file_exists(path):
   DirAccess.remove_absolute(path)
 check(store.save_profile(p),"Save card levels")
 var loaded:=P.new()
 check(store.load_profile(loaded) and loaded.card_level==C.RESEARCH_TOTAL and loaded.card_pool()==p.card_pool(),"Roundtrip")
 var legacy:=ConfigFile.new()
 legacy.set_value("profile","version",1)
 legacy.set_value("profile","xp",100)
 legacy.set_value("profile","unlocked",["p9"])
 legacy.save(store.path)
 check(store.load_profile(loaded) and loaded.card_level==0 and loaded.card_pool().size()==10,"Legacy migration")
 legacy.set_value("profile","card_level",C.RESEARCH_TOTAL+1)
 legacy.save(store.path)
 check(not store.decode(store.path,loaded),"Reject corrupt level")
 for suffix in ["",".bak",".tmp"]:
  var path:=ProjectSettings.globalize_path(store.path+suffix)
  if FileAccess.file_exists(path):
   DirAccess.remove_absolute(path)
 print("Card research failures: ",failures)
 quit(1 if failures else 0)
