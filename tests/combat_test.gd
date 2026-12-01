extends SceneTree
const Weapon = preload("res://src/weapon.gd")
const Store = preload("res://src/profile_store.gd")
const Progression = preload("res://src/progression.gd")
var failures := 0
func check(ok: bool, message: String) -> void:
 if not ok:
  failures += 1
  push_error(message)
func _initialize() -> void:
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
