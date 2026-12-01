extends SceneTree
const Profile=preload("res://src/progression.gd")
const Store=preload("res://src/profile_store.gd")
const Catalog=preload("res://src/grenade_catalog.gd")
func _initialize() -> void:
 var profile:=Profile.new()
 if profile.research_grenade():
  push_error("Research with no XP")
  quit(1)
  return
 profile.xp=10000
 for i in range(1,8):
  var before:=profile.xp
  if not profile.research_grenade() or profile.grenade_level!=i+1 or profile.xp!=before-int(Catalog.COSTS[i]):
   push_error("Research sequence")
   quit(1)
   return
 if profile.research_grenade():
  push_error("Research overflow")
  quit(1)
  return
 var store:=Store.new()
 store.path="user://grenade_test.cfg"
 var loaded:=Profile.new()
 if not store.save_profile(profile) or not store.load_profile(loaded) or loaded.grenade_level!=8:
  push_error("Grenade profile roundtrip")
  quit(1)
  return
 for suffix in ["",".bak",".tmp"]:
  var p:=ProjectSettings.globalize_path(store.path+suffix)
  if FileAccess.file_exists(p):
   DirAccess.remove_absolute(p)
 print("Grenade failures: 0")
 quit()
