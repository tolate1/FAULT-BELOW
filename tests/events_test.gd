extends SceneTree
const Events=preload("res://src/run_events.gd")
const Run=preload("res://src/run_state.gd")
const Progression=preload("res://src/progression.gd")
const Store=preload("res://src/profile_store.gd")
var failures:int=0
func check(ok: bool,msg: String) -> void:
 if not ok:
  failures+=1
  push_error(msg)
func _initialize() -> void:
 var bus:=Events.new()
 var listener:=func(_event: Dictionary): bus.publish("hit",{"amount":1})
 bus.delivered.connect(listener)
 var root_id:=bus.publish("shot")
 check(bus.history.size()==Events.MAX_DEPTH+1 and bus.dropped==1,"Recursive event depth bounded")
 for event in bus.history:
  check(event.chain==root_id,"Chain ID stable")
 bus.delivered.disconnect(listener)
 var r:=Run.new()
 r.events.publish("hit",{"source":"weapon","amount":100})
 r.events.publish("hit",{"source":"unattributed","amount":9999})
 r.events.publish("kill",{"source":"weapon","airborne":true,"weapon":"basic_shotgun"})
 r.events.publish("kill",{"source":"chain"})
 r.events.publish("spin",{"hidden":true})
 r.events.publish("run_finished",{"won":true,"class":"medic"})
 check(r.challenges.progress.damage==100 and r.challenges.progress.airborne==1 and r.challenges.progress.shotgun==1 and r.challenges.progress.lightning==1 and r.challenges.progress.blind_spin==1 and r.challenges.progress.medic_win==1,"Source-specific challenges")
 var p:=Progression.new()
 p.merge_challenges(r.challenges.progress)
 check(not p.claim_challenge("shotgun") and p.claim_challenge("medic_win") and not p.claim_challenge("medic_win") and p.xp==100,"Claim once")
 var store:=Store.new()
 store.path="user://event_challenge_test.cfg"
 for suffix in ["",".bak",".tmp"]:
  var path:=ProjectSettings.globalize_path(store.path+suffix)
  if FileAccess.file_exists(path):
   DirAccess.remove_absolute(path)
 check(store.save_profile(p),"Challenge save")
 var loaded:=Progression.new()
 check(store.load_profile(loaded) and loaded.challenge_progress==p.challenge_progress and loaded.challenge_claims==p.challenge_claims and not loaded.claim_challenge("medic_win"),"Persistent claim")
 for suffix in ["",".bak",".tmp"]:
  var path:=ProjectSettings.globalize_path(store.path+suffix)
  if FileAccess.file_exists(path):
   DirAccess.remove_absolute(path)
 print("Event/challenge failures: ",failures)
 quit(1 if failures else 0)
