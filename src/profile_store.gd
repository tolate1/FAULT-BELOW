extends RefCounted
const Progression = preload("res://src/progression.gd")
const Classes=preload("res://src/classes.gd")
const Catalog=preload("res://src/card_catalog.gd")
const Challenges=preload("res://src/challenges.gd")
const Checkpoint=preload("res://src/checkpoint.gd")
const Devices=preload("res://src/device_catalog.gd")
const History=preload("res://src/run_history.gd")
const Discoveries=preload("res://src/discoveries.gd")
const Effects=preload("res://src/effects.gd")
const PATH := "user://profile.cfg"
var path: String = PATH
var error: String = ""
func decode(file: String, profile: Progression) -> bool:
 var cfg := ConfigFile.new()
 if cfg.load(file) != OK or cfg.get_value("profile","version",0) != 1:
  return false
 var points: Variant = cfg.get_value("profile","xp",-1)
 var ids: Variant = cfg.get_value("profile","unlocked",[])
 if typeof(points) != TYPE_INT or points < 0 or not ids is Array:
  return false
 var ordered: Array[String] = ["p9"]
 for stage in Progression.STAGES:
  for id in stage:
   ordered.append(id)
 if ids.is_empty() or ids.size() > ordered.size():
  return false
 for i in range(ids.size()):
  if ids[i] != ordered[i]:
   return false
 var class_ids: Variant=cfg.get_value("profile","class_unlocks",[])
 if not class_ids is Array:
  return false
 var checked_classes: Array[String]=[]
 for id in class_ids:
  if typeof(id)!=TYPE_STRING or not Classes.RESEARCH.has(id) or id in checked_classes:
   return false
  if ids.size()<int(Classes.RESEARCH[id][1]):
   return false
  checked_classes.append(id)
 var chosen: Variant=cfg.get_value("profile","selected_class","operator")
 if typeof(chosen)!=TYPE_STRING:
  return false
 var grenade_level: Variant=cfg.get_value("profile","grenade_level",1)
 if typeof(grenade_level)!=TYPE_INT or grenade_level<1 or grenade_level>8:
  return false
 var card_level: Variant=cfg.get_value("profile","card_level",0)
 if typeof(card_level)!=TYPE_INT or card_level<0 or card_level>Catalog.RESEARCH_TOTAL:
  return false
 var economy: Variant=cfg.get_value("profile","economy_level",0)
 var location: Variant=cfg.get_value("profile","location_level",0)
 if typeof(economy)!=TYPE_INT or economy<0 or economy>Progression.ECONOMY_COSTS.size() or typeof(location)!=TYPE_INT or location<0 or location>Progression.LOCATION_COSTS.size():
  return false
 var counts: Variant=cfg.get_value("profile","challenge_progress",{})
 var claims: Variant=cfg.get_value("profile","challenge_claims",[])
 if not Challenges.valid_progress(counts) or not Challenges.valid_claims(claims,counts):
  return false
 var effective_classes:=Challenges.effective_classes(checked_classes,claims)
 if not Classes.available(chosen,effective_classes):
  return false
 var discoveries: Variant=cfg.get_value("profile","discoveries",{})
 if not Discoveries.valid(discoveries,Effects.CURSE_IDS):
  return false
 var checkpoint: Variant=cfg.get_value("profile","checkpoint",{})
 if not Checkpoint.valid(checkpoint):
  return false
 if not checkpoint.is_empty():
  if not Classes.available(checkpoint["class"],effective_classes) or checkpoint.location_level>location or (checkpoint.portable_unlocked and grenade_level<3) or int(checkpoint.get("portable_tier",1))>Devices.tier_for(grenade_level):
   return false
  var pool:=Progression.new()
  pool.card_level=card_level
  var unlocked_cards:=pool.card_pool()
  for id in checkpoint.allowed_cards:
   if not id in unlocked_cards:
    return false
  for id in checkpoint.allowed:
   if not id in ids:
    return false
  for id in checkpoint.grenade_options:
   if Checkpoint.Grenades.IDS.find(id)>=grenade_level:
    return false
 var pending_xp: Variant=cfg.get_value("profile","pending_xp",0)
 if not pending_xp is int or pending_xp<0:
  return false
 var history: Variant=cfg.get_value("profile","history",[])
 if not History.valid(history):
  return false
 profile.history.assign(history.duplicate(true))
 profile.discoveries=discoveries.duplicate(true)
 profile.checkpoint=checkpoint.duplicate(true)
 profile.challenge_progress=counts.duplicate(true)
 profile.challenge_claims.assign(claims)
 profile.economy_level=economy
 profile.location_level=location
 profile.card_level=card_level
 profile.grenade_level=grenade_level
 profile.class_unlocks.assign(checked_classes)
 profile.selected_class=chosen
 profile.xp = points
 profile.pending_xp=pending_xp
 profile.unlocked.assign(ids)
 return true
func load_profile(profile: Progression) -> bool:
 error = ""
 if not FileAccess.file_exists(path) and not FileAccess.file_exists(path + ".bak"):
  return true
 if decode(path,profile) or decode(path + ".bak",profile):
  return true
 error = "Profile and backup unreadable; writes disabled."
 return false
func save_profile(profile: Progression) -> bool:
 if (FileAccess.file_exists(path) or FileAccess.file_exists(path+".bak")) and not decode(path,Progression.new()) and not decode(path+".bak",Progression.new()):
  error="Profile and backup unreadable; writes disabled."
  return false
 var cfg := ConfigFile.new()
 cfg.set_value("profile","version",1)
 cfg.set_value("profile","xp",profile.xp)
 cfg.set_value("profile","pending_xp",profile.pending_xp)
 cfg.set_value("profile","selected_class",profile.selected_class)
 cfg.set_value("profile","class_unlocks",profile.class_unlocks)
 cfg.set_value("profile","grenade_level",profile.grenade_level)
 cfg.set_value("profile","card_level",profile.card_level)
 cfg.set_value("profile","economy_level",profile.economy_level)
 cfg.set_value("profile","location_level",profile.location_level)
 cfg.set_value("profile","unlocked",profile.unlocked)
 cfg.set_value("profile","challenge_progress",profile.challenge_progress)
 cfg.set_value("profile","challenge_claims",profile.challenge_claims)
 cfg.set_value("profile","checkpoint",profile.checkpoint)
 cfg.set_value("profile","history",profile.history)
 cfg.set_value("profile","discoveries",profile.discoveries)
 var temp := path + ".tmp"
 if cfg.save(temp) != OK:
  return false
 var check := Progression.new()
 if not decode(temp,check):
  return false
 var dst := ProjectSettings.globalize_path(path)
 var backup := dst + ".bak"
 var source := ProjectSettings.globalize_path(temp)
 if FileAccess.file_exists(path):
  # Preserve only a validated previous generation, never overwrite a good backup with corrupt data.
  if decode(path,Progression.new()):
   if DirAccess.copy_absolute(dst,backup) != OK:
    return false
 if DirAccess.rename_absolute(source,dst) == OK:
  return true
 # Some platforms do not replace an existing destination on rename.
 # Do not delete the previous profile; keep it intact on failure.
 return false
