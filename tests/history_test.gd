extends SceneTree
const History=preload("res://src/run_history.gd")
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
 r.events.publish("sector_generated")
 r.events.publish("room_entered")
 r.events.publish("shot",{"weapon":"p9"})
 r.events.publish("hit",{"amount":24})
 r.events.publish("damage_received",{"amount":7})
 r.events.publish("room_cleared",{"room":1})
 var record: Dictionary={"seed":42,"generator":1,"sector":1,"sectors":0,"won":false,"reason":"combat","time":31.5,"class":"operator","weapon":"p9","kills":1,"shots":1,"hits":1,"xp":0,"cards":{"damage":1},"curses":{},"metrics":r.metrics.snapshot()}
 check(History.valid_record(record) and record.metrics.totals.dealt==24 and record.metrics.totals.received==7 and record.metrics.totals.visited==2,"Real event metrics")
 var p:=P.new()
 for i in range(60):
  History.append(p.history,record)
 check(p.history.size()==50 and History.valid(p.history),"Bounded archive")
 var totals:=History.totals(p.history)
 check(totals.dealt==1200 and totals.shots==50 and totals.kills==50 and History.favorite(totals.weapons)=="p9" and History.accuracy(0,0)=="—","Statistics")
 var bad:=record.duplicate(true)
 bad.metrics.totals.dealt=-1
 check(not History.valid_record(bad),"Invalid metric")
 bad=record.duplicate(true)
 bad.xp=225
 check(not History.valid_record(bad),"Invalid XP")
 var store:=Store.new()
 store.path="user://history_test.cfg"
 for suffix in ["",".bak",".tmp"]:
  var path:=ProjectSettings.globalize_path(store.path+suffix)
  if FileAccess.file_exists(path):
   DirAccess.remove_absolute(path)
 check(store.save_profile(p),"History save")
 var loaded:=P.new()
 check(store.load_profile(loaded) and loaded.history==p.history,"History reload")
 check(store.save_profile(p),"Backup generation")
 for suffix in ["",".bak"]:
  var file:=FileAccess.open(store.path+suffix,FileAccess.WRITE)
  file.store_string("invalid profile")
  file.close()
 check(not store.load_profile(loaded) and not store.save_profile(p),"Cannot overwrite corrupt profile and backup")
 for suffix in ["",".bak",".tmp"]:
  var path:=ProjectSettings.globalize_path(store.path+suffix)
  if FileAccess.file_exists(path):
   DirAccess.remove_absolute(path)
 print("History failures: ",failures)
 quit(1 if failures else 0)
