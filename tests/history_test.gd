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
 var won:=record.duplicate(true)
 won.seed=1242
 won.won=true
 won.difficulty="high"
 won.reason="evacuated"
 won.xp=281
 won.sector=3
 won.sectors=3
 check(History.matching_indices([record,won],"42",0,"")==[0,1] and History.matching_indices([record,won]," 42 ",2,"standard")==[0],"Journal matches seed, outcome and legacy standard difficulty")
 check(History.matching_indices([record,won],"42",1,"high")==[1] and History.matching_indices([record,won],"439",0,"").is_empty(),"Journal handles matching wins and empty filters")
 var extracted:=record.duplicate(true)
 extracted.mode="endless"
 extracted.depth=4
 extracted.sectors=4
 extracted.reason="extracted"
 extracted.xp=80
 check(History.valid_record(extracted) and History.totals([extracted]).endless_best==4 and History.totals([extracted]).wins==0,"Endless extraction separate from expedition victories")
 check(History.matching_indices([record,extracted],"42",0,"","endless")==[1] and History.matching_indices([record,extracted],"42",1,"")==[1],"Endless filter and successful extraction")
 extracted.won=true
 check(not History.valid_record(extracted),"Endless does not award expedition victories")
 var cleared:=record.duplicate(true)
 cleared.mode="trial"
 cleared.rules={"trial":"rapid_clear"}
 cleared.reason="evacuated"
 cleared.won=true
 cleared.sectors=1
 check(History.valid_record(cleared) and History.totals([cleared]).trial_best.rapid_clear==31.5 and History.totals([cleared]).wins==0,"Trial winner records time without campaign win")
 cleared.xp=25
 check(not History.valid_record(cleared),"Trial results cannot award XP")
 cleared.xp=0
 cleared.time=180.0
 check(not History.valid_record(cleared),"Trial winner must finish before the deadline")
 cleared.reason="time_limit"
 cleared.won=false
 cleared.sectors=0
 check(History.valid_record(cleared),"Trial timeout is recorded")
 cleared.mode="custom"
 cleared.rules={"modifiers":["marked"]}
 check(not History.valid_record(cleared),"Custom modes cannot record a trial timeout")
 cleared.reason="abandoned"
 check(History.valid_record(cleared),"Custom results retain optional modifiers")
 var latest_geometry_record:=record.duplicate(true)
 latest_geometry_record.geometry_version=10
 check(History.valid_record(latest_geometry_record),"V10 geometry history record")
 latest_geometry_record.geometry_version=11
 check(not History.valid_record(latest_geometry_record),"Unknown future geometry history rejected")
 latest_geometry_record.geometry_version=10
 var geometry_profile:=P.new()
 History.append(geometry_profile.history,latest_geometry_record)
 var geometry_store:=Store.new()
 geometry_store.path="user://history_geometry_v10.cfg"
 for suffix in ["",".bak",".tmp"]:
  var path: String=ProjectSettings.globalize_path(geometry_store.path+suffix)
  if FileAccess.file_exists(path):
   DirAccess.remove_absolute(path)
 check(geometry_store.save_profile(geometry_profile),"V10 geometry history profile save")
 var geometry_loaded:=P.new()
 check(geometry_store.load_profile(geometry_loaded) and geometry_loaded.history.size()==1 and geometry_loaded.history[0].geometry_version==10,"V10 geometry history disk roundtrip")
 for suffix in ["",".bak",".tmp"]:
  var path: String=ProjectSettings.globalize_path(geometry_store.path+suffix)
  if FileAccess.file_exists(path):
   DirAccess.remove_absolute(path)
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
