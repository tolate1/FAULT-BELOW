extends SceneTree
const Weapon = preload("res://src/weapon.gd")
const Store = preload("res://src/profile_store.gd")
const Progression = preload("res://src/progression.gd")
const BuildTrace=preload("res://src/build_trace.gd")
const Run=preload("res://src/run_state.gd")
var failures := 0
func check(ok: bool, message: String) -> void:
 if not ok:
  failures += 1
  push_error(message)
func _initialize() -> void:
 var build:=Run.new()
 build.cards={"damage":2,"red_deck":1}
 build.curses={"weakness":1,"rust":1,"oblivion":1}
 var trace:=BuildTrace.inspect("operator",build,true)
 check(is_equal_approx(trace.damage.base,1.0) and is_equal_approx(trace.damage.current,1.46) and trace.damage.sources.size()==5,"Dossier traces nonlinear damage sources")
 var by_source: Dictionary={}
 for source in trace.damage.sources:
  by_source[source.label]=source.without
 check(is_equal_approx(by_source.get("Weakness ×1",0.0),1.54),"Removing weakness also removes its curse synergy")
 check(trace.map_hidden.current and trace.map_hidden.sources[0].without==false and BuildTrace.display_value("jam_chance",trace.jam_chance.current)=="8%","Dossier reports non-damage curse rules")
 check(is_equal_approx(trace.cadence.current,1.35) and trace.cadence.sources[0].label=="Active ability","Dossier identifies temporary ability")
 check(build.cards=={"damage":2,"red_deck":1} and build.curses=={"weakness":1,"rust":1,"oblivion":1},"Dossier never edits the live build")
 var w = Weapon.new()
 check(w.fire(),"first shot")
 check(not w.fire(),"cooldown blocks")
 w.tick(0.21)
 check(w.fire(),"second shot")
 check(w.magazine == 10,"consumption")
 check(w.reload(),"start reload")
 check(not w.fire() and not w.reload(),"reload lock")
 w.tick(2.0)
 check(w.magazine == 12 and w.reserve == 70,"ammo conservation")
 check(not w.reload(),"full magazine")
 var store = Store.new()
 store.path = "user://test_profile_0_1_1.cfg"
 for suffix in ["",".bak",".tmp"]:
  var full := ProjectSettings.globalize_path(store.path+suffix)
  if FileAccess.file_exists(full):
   DirAccess.remove_absolute(full)
 var p = Progression.new()
 p.xp = 100
 check(p.purchase(0),"research")
 check(store.save_profile(p),"save")
 var loaded = Progression.new()
 check(store.load_profile(loaded),"load")
 check(loaded.xp == 50 and loaded.unlocked == p.unlocked,"round trip")
 p.xp = 123
 check(store.save_profile(p),"replace")
 check(store.load_profile(loaded) and loaded.xp == 123,"replacement load")
 var f := FileAccess.open(store.path,FileAccess.WRITE)
 f.store_string("invalid profile")
 f.close()
 check(store.load_profile(loaded) and loaded.xp == 50,"backup recovery")
 for suffix in ["",".bak",".tmp"]:
  var full := ProjectSettings.globalize_path(store.path+suffix)
  if FileAccess.file_exists(full):
   DirAccess.remove_absolute(full)
 print("Combat/profile failures: ",failures)
 quit(1 if failures else 0)
