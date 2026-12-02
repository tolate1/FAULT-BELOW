extends SceneTree
const P=preload("res://src/progression.gd")
const Store=preload("res://src/profile_store.gd")
const CP=preload("res://src/checkpoint.gd")
const C=preload("res://src/card_catalog.gd")
const Config=preload("res://src/run_config.gd")
const Metrics=preload("res://src/run_metrics.gd")
var failures:=0
func check(ok: bool,msg: String) -> void:
 if not ok:
  failures+=1
  push_error(msg)
func _initialize() -> void:
 var p:=P.new()
 p.unlocked.append("compact_smg")
 var d: Dictionary={"version":1,"seed":42,"sector":2,"completed":1,"credits":321,"weapon":"compact_smg","allowed":["p9","compact_smg"],"allowed_cards":C.STARTER.duplicate(),"sold":{"1:0:0":true},"cards":{"damage":2},"curses":{"burden":1},"second_wind_used":false,"location_level":0,"starter_claimed":false,"portable_unlocked":false,"portable_charges":0,"challenges":{"damage":300},"event_serial":45,"class":"operator","ability_cooldown":8.0,"grenades":1,"grenade":"frag","grenade_options":["frag"],"hp":81,"armor":13,"magazine":7,"reserve":91,"cooldown":0.2,"reload_left":0.0,"clear_left":0.0,"equip_left":0.0,"jammed":false,"elapsed":120.5,"kills":6,"shots":20,"hits":12}
 check(CP.valid(d),"Valid checkpoint")
 var endless:=d.duplicate(true)
 endless.version=CP.ENDLESS_VERSION
 endless.mode=Config.ENDLESS
 endless.depth=4
 endless.sector=1
 endless.completed=3
 endless.metrics=Metrics.new().snapshot()
 endless.metrics.totals={"dealt":2100,"received":75,"visited":51,"cleared":9,"bosses":3}
 check(CP.valid(endless),"Endless checkpoint carries telemetry over the legacy sector bounds")
 var invalid_endless:=endless.duplicate(true)
 invalid_endless.sector=3
 check(not CP.valid(invalid_endless),"Reject inconsistent biome on floor four")
 invalid_endless=endless.duplicate(true)
 invalid_endless.erase("depth")
 check(not CP.valid(invalid_endless),"Reject missing depth for noninitial endless")
 invalid_endless=endless.duplicate(true)
 invalid_endless.version=CP.VERSION
 check(not CP.valid(invalid_endless),"Reject endless encoded as a legacy checkpoint")
 invalid_endless=endless.duplicate(true)
 invalid_endless.depth=Config.MAX_ENDLESS_DEPTH+1
 check(not CP.valid(invalid_endless),"Reject unsupported depth")
 var trial:=d.duplicate(true)
 trial.version=CP.SCENARIO_VERSION
 trial.mode=Config.TRIAL
 trial.rules={"trial":"rapid_clear"}
 trial.sector=1
 trial.completed=0
 trial.metrics=Metrics.new().snapshot()
 check(CP.valid(trial),"Trial checkpoint preserves fixed contract")
 trial.elapsed=180.0
 check(not CP.valid(trial),"Expired trial cannot be resumed")
 trial.elapsed=30.0
 trial.seed=99
 check(not CP.valid(trial),"Trial checkpoint rejects a different seed")
 trial.mode=Config.CUSTOM
 trial.rules={"modifiers":["marked"]}
 check(CP.valid(trial),"Custom checkpoint validates rules")
 trial.rules.modifiers=["cheat"]
 check(not CP.valid(trial),"Custom checkpoint rejects unknown modifiers")
 var latest_geometry:=d.duplicate(true)
 latest_geometry.geometry_version=7
 check(CP.valid(latest_geometry),"V7 geometry checkpoint")
 latest_geometry.geometry_version=8
 check(CP.valid(latest_geometry),"V8 geometry checkpoint")
 latest_geometry.geometry_version=9
 check(CP.valid(latest_geometry),"V9 geometry checkpoint")
 latest_geometry.geometry_version=10
 check(CP.valid(latest_geometry),"V10 geometry checkpoint")
 var geometry_store:=Store.new()
 geometry_store.path="user://checkpoint_geometry_v10.cfg"
 for suffix in ["",".bak",".tmp"]:
  var path: String=ProjectSettings.globalize_path(geometry_store.path+suffix)
  if FileAccess.file_exists(path):
   DirAccess.remove_absolute(path)
 var geometry_profile:=P.new()
 geometry_profile.unlocked.append("compact_smg")
 geometry_profile.checkpoint=latest_geometry
 check(geometry_store.save_profile(geometry_profile),"V10 geometry checkpoint profile save")
 var geometry_loaded:=P.new()
 check(geometry_store.load_profile(geometry_loaded) and geometry_loaded.checkpoint==latest_geometry,"V10 geometry checkpoint disk roundtrip")
 for suffix in ["",".bak",".tmp"]:
  var path: String=ProjectSettings.globalize_path(geometry_store.path+suffix)
  if FileAccess.file_exists(path):
   DirAccess.remove_absolute(path)
 latest_geometry.geometry_version=11
 check(not CP.valid(latest_geometry),"Unknown future geometry rejected")
 for key in ["seed","sector","cards","weapon","hp","magazine","challenges","version"]:
  var bad:=d.duplicate(true)
  bad.erase(key)
  check(not CP.valid(bad),"Reject missing "+key)
 var invalid:=d.duplicate(true)
 invalid.cards.damage=100
 check(not CP.valid(invalid),"Reject invalid stacks")
 var legacy:=CP.decode_run(d)
 check(legacy.portable_id=="portable_turret" and legacy.portable_tier==1,"Legacy device defaults")
 var typed:=d.duplicate(true)
 typed.portable_unlocked=true
 typed.portable_tier=3
 typed.portable_charges=1
 typed.portable_id="portable_medic"
 check(CP.valid(typed) and CP.decode_run(typed).portable_id=="portable_medic","Typed device checkpoint")
 typed.portable_tier=1
 check(not CP.valid(typed),"Reject unresearched device")
 typed.portable_tier=3
 typed.portable_charges=0
 check(not CP.valid(typed),"Reject nonempty device ID without charge")
 typed.portable_charges=1
 typed.portable_tier=4
 typed.portable_id="portable_barrier"
 check(CP.valid(typed) and CP.decode_run(typed).portable_id=="portable_barrier","Barrier save kind")
 typed.portable_id="portable_emp"
 check(not CP.valid(typed),"EMP requires tier five")
 typed.portable_tier=5
 check(CP.valid(typed) and CP.decode_run(typed).portable_id=="portable_emp","EMP save kind")
 p.checkpoint=d
 var store:=Store.new()
 store.path="user://checkpoint_test.cfg"
 for suffix in ["",".bak",".tmp"]:
  var path:=ProjectSettings.globalize_path(store.path+suffix)
  if FileAccess.file_exists(path):
   DirAccess.remove_absolute(path)
 typed.portable_charges=1
 p.grenade_level=3
 p.checkpoint=typed
 check(not store.save_profile(p),"Reject device tier beyond persistent research")
 p.grenade_level=1
 p.checkpoint=d
 check(store.save_profile(p),"Atomic checkpoint save")
 var loaded:=P.new()
 check(store.load_profile(loaded) and loaded.checkpoint==d,"Checkpoint roundtrip")
 var r:=CP.decode_run(loaded.checkpoint)
 check(r.credits==321 and r.cards.damage==2 and r.events.serial==45 and r.challenges.progress.damage==300,"Restore run state")
 p.checkpoint={}
 p.xp=225
 check(store.save_profile(p) and store.load_profile(loaded) and loaded.checkpoint.is_empty() and loaded.xp==225,"Completion clears checkpoint with XP")
 var file:=FileAccess.open(store.path,FileAccess.WRITE)
 file.store_string("invalid profile")
 file.close()
 check(store.load_profile(loaded) and loaded.xp==0 and loaded.checkpoint==d,"Backup restores coherent generation")
 for suffix in ["",".bak",".tmp"]:
  var path:=ProjectSettings.globalize_path(store.path+suffix)
  if FileAccess.file_exists(path):
   DirAccess.remove_absolute(path)
 print("Checkpoint failures: ",failures)
 quit(1 if failures else 0)
