extends SceneTree
const D=preload("res://src/discoveries.gd")
const E=preload("res://src/effects.gd")
const Run=preload("res://src/run_state.gd")
const P=preload("res://src/progression.gd")
const Store=preload("res://src/profile_store.gd")
var failures:=0
func check(ok: bool,msg: String) -> void:
 if not ok:
  failures+=1
  push_error(msg)
func _initialize() -> void:
 var r:=Run.new()
 r.allowed.append("compact_smg")
 check(r.buy_blueprint("a","compact_smg",0),"Blueprint equipped")
 r.grant_card("damage")
 E.add_curse(r,"mirror")
 r.events.publish("sector_generated",{"sector":1})
 r.events.publish("room_entered",{"event_id":"reactor"})
 r.events.publish("room_entered",{"event_id":"invalid"})
 check(r.discoveries.seen.get("events",{})=={"reactor":true},"Visited events are discovered through the common event bus")
 r.events.publish("enemy_seen",{"enemy":"runner"})
 for i in range(3):
  r.events.publish("kill",{"enemy":"infected","source":"weapon","airborne":true,"critical":true})
  r.events.publish("kill",{"enemy":"guard","source":"chain"})
 for i in range(5):
  r.events.publish("kill",{"enemy":"brute","source":"weapon","elite":"armored"})
 r.events.publish("kill",{"boss":true,"boss_id":"warden"})
 check(D.valid(r.discoveries.seen,E.CURSE_IDS),"Valid discovered set")
 var p:=P.new()
 check(D.merge(p.discoveries,r.discoveries.seen)>0 and D.merge(p.discoveries,r.discoveries.seen)==0,"Idempotent discoveries")
 check(not p.class_available("phantom"),"Secret class initially locked")
 p.merge_challenges(r.challenges.progress)
 for id in ["secret_phantom","secret_conductor","secret_bastion"]:
  check(p.claim_challenge(id) and not p.claim_challenge(id),"Unique secret reward "+id)
 check(p.class_available("phantom") and p.class_available("conductor") and p.class_available("bastion") and p.class_unlocks.is_empty() and p.xp==75,"Alternative unlock without blueprint grind")
 p.selected_class="phantom"
 var s:=Store.new()
 s.path="user://discoveries_test.cfg"
 for suffix in ["",".tmp",".bak"]:
  if FileAccess.file_exists(s.path+suffix):
   DirAccess.remove_absolute(ProjectSettings.globalize_path(s.path+suffix))
 check(s.save_profile(p),"Save discoveries and secret unlock")
 var loaded:=P.new()
 check(s.load_profile(loaded) and loaded.discoveries==p.discoveries and loaded.selected_class=="phantom" and loaded.class_available("bastion"),"Reload secret reward")
 var invalid:=p.discoveries.duplicate(true)
 invalid.enemies["invalid"]=true
 check(not D.valid(invalid,E.CURSE_IDS),"Reject unknown discovery")
 for suffix in ["",".tmp",".bak"]:
  if FileAccess.file_exists(s.path+suffix):
   DirAccess.remove_absolute(ProjectSettings.globalize_path(s.path+suffix))
 print("Discovery failures: ",failures)
 quit(1 if failures else 0)
