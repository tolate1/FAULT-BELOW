extends RefCounted
const Run=preload("res://src/run_state.gd")
const Catalog=preload("res://src/card_catalog.gd")
const Effects=preload("res://src/effects.gd")
const Weapon=preload("res://src/weapon.gd")
const Classes=preload("res://src/classes.gd")
const Grenades=preload("res://src/grenade_catalog.gd")
const Stats=preload("res://src/combat_stats.gd")
const Challenges=preload("res://src/challenges.gd")
const Sector=preload("res://src/sector_snapshot.gd")
const Metrics=preload("res://src/run_metrics.gd")
const Discoveries=preload("res://src/discoveries.gd")
const Config=preload("res://src/run_config.gd")
const Devices=preload("res://src/device_catalog.gd")
const VERSION=1
const SAFE_VERSION=2
const ENDLESS_VERSION=3
const ENDLESS_SAFE_VERSION=4
const SCENARIO_VERSION=5
const SCENARIO_SAFE_VERSION=6
static func safe_version(mode: String) -> int:
 if Config.isolated(mode): return SCENARIO_SAFE_VERSION
 return ENDLESS_SAFE_VERSION if mode==Config.ENDLESS else SAFE_VERSION
static func integer(d: Dictionary,key: String,lo: int,hi: int) -> bool:
 var v: Variant=d.get(key)
 return typeof(v)==TYPE_INT and v>=lo and v<=hi
static func number(d: Dictionary,key: String,lo: float,hi: float) -> bool:
 var v: Variant=d.get(key)
 return typeof(v) in [TYPE_INT,TYPE_FLOAT] and is_finite(float(v)) and v>=lo and v<=hi
static func ids_valid(value: Variant,pool: Array) -> bool:
 if not value is Array or value.is_empty() or value.size()>pool.size():
  return false
 var seen: Dictionary={}
 for id in value:
  if typeof(id)!=TYPE_STRING or not id in pool or seen.has(id):
   return false
  seen[id]=true
 return true
static func decode_run(d: Dictionary) -> Run:
 var r:=Run.new()
 r.credits=d.credits
 r.weapon=d.weapon
 r.allowed.assign(d.allowed)
 r.allowed_cards=d.allowed_cards.duplicate()
 r.sold=d.sold.duplicate(true)
 r.cards=d.cards.duplicate(true)
 r.curses=d.curses.duplicate(true)
 r.second_wind_used=d.second_wind_used
 r.location_level=d.location_level
 r.starter_claimed=d.starter_claimed
 r.portable_unlocked=d.portable_unlocked
 r.portable_charges=d.portable_charges
 r.portable_tier=int(d.get("portable_tier",1))
 r.portable_id=str(d.get("portable_id","portable_turret"))
 r.challenges.progress=d.challenges.duplicate(true)
 r.events.serial=d.event_serial
 r.discoveries.seen=d.get("discoveries",{}).duplicate(true)
 if d.has("metrics"):
  r.metrics.restore(d.metrics)
 else:
  r.metrics.complete=false
 return r
static func valid(d: Variant) -> bool:
 if not d is Dictionary:
  return false
 if d.is_empty():
  return true
 var mode: Variant=d.get("mode",Config.EXPEDITION)
 if not Config.valid_mode(mode) or not integer(d,"sector",1,3):
  return false
 var depth: Variant=d.get("depth",d.sector)
 if not integer(d,"version",VERSION,SCENARIO_SAFE_VERSION) or typeof(depth)!=TYPE_INT or depth<1 or depth>Config.max_depth(mode) or d.sector!=Config.biome(depth):
  return false
 if mode==Config.ENDLESS:
  if d.version not in [ENDLESS_VERSION,ENDLESS_SAFE_VERSION] or not d.has("depth") or not integer(d,"seed",0,4294967295) or not d.has("metrics"):
   return false
 elif Config.isolated(mode):
  if d.version not in [SCENARIO_VERSION,SCENARIO_SAFE_VERSION] or not integer(d,"seed",0,4294967295) or not d.has("metrics"):
   return false
 elif d.version not in [VERSION,SAFE_VERSION] or not integer(d,"seed",0,9223372036854475807):
  return false
 if typeof(d.get("rule_cache_enabled",false))!=TYPE_BOOL:
  return false
 var difficulty: Variant=d.get("difficulty","standard")
 if not Config.valid(difficulty) or not Config.valid_rules(mode,d.get("rules",{}),d.seed,difficulty):
  return false
 if mode==Config.TRIAL and (not number(d,"elapsed",0,Config.deadline(mode,d.rules)) or float(d.elapsed)>=Config.deadline(mode,d.rules)):
  return false
 if d.has("geometry_version") and not integer(d,"geometry_version",1,10):
  return false
 if d.has("boss_version") and not integer(d,"boss_version",1,2):
  return false
 if d.has("event_catalog") and not integer(d,"event_catalog",1,2):
  return false
 if d.has("event_count") and (not integer(d,"event_count",0,2) or not d.event_count in [0,2]):
  return false
 if not integer(d,"completed",0,Config.max_depth(mode)-1) or d.completed!=depth-1:
  return false
 if not ids_valid(d.get("allowed"),Weapon.DATA.keys()) or not "p9" in d.allowed or not ids_valid(d.get("allowed_cards"),Catalog.DATA.keys()) or not ids_valid(d.get("grenade_options"),Grenades.IDS):
  return false
 if not d.get("weapon","") in d.allowed or not d.get("class","") in Classes.IDS or not d.get("grenade","") in d.grenade_options:
  return false
 for field in ["sold","cards","curses","challenges"]:
  if not d.get(field) is Dictionary:
   return false
 for id in d.cards:
  if not id in d.allowed_cards or typeof(d.cards[id])!=TYPE_INT or d.cards[id]<1 or d.cards[id]>int(Catalog.DATA[id][4]):
   return false
 for id in d.curses:
  if not id in Effects.CURSE_IDS or typeof(d.curses[id])!=TYPE_INT or d.curses[id]<1 or d.curses[id]>20:
   return false
 if d.sold.size()>10000:
  return false
 for id in d.sold:
  if typeof(id)!=TYPE_STRING or id.is_empty() or d.sold[id]!=true:
   return false
 for field in ["second_wind_used","starter_claimed","portable_unlocked","jammed"]:
  if typeof(d.get(field))!=TYPE_BOOL:
   return false
 if not integer(d,"location_level",0,6) or not integer(d,"portable_charges",0,1) or (d.portable_charges>0 and not d.portable_unlocked):
  return false
 var tier: Variant=d.get("portable_tier",1)
 var device_id: Variant=d.get("portable_id","portable_turret")
 if typeof(tier)!=TYPE_INT or tier<1 or tier>Devices.IDS.size() or (tier>1 and not d.portable_unlocked) or typeof(device_id)!=TYPE_STRING or not Devices.allowed(device_id,tier) or (d.portable_charges==0 and device_id!="portable_turret"):
  return false
 if not integer(d,"credits",0,100000000) or not integer(d,"reserve",0,100000000) or not integer(d,"kills",0,1000000) or not integer(d,"shots",0,100000000) or not integer(d,"hits",0,d.shots) or not integer(d,"event_serial",0,1000000000):
  return false
 if not number(d,"elapsed",0,10000000) or not Challenges.valid_progress(d.challenges):
  return false
 for field in ["cooldown","reload_left","clear_left","equip_left","ability_cooldown"]:
  if not number(d,field,0,1000):
   return false
 if not Discoveries.valid(d.get("discoveries",{}),Effects.CURSE_IDS):
  return false
 if d.has("metrics") and not Metrics.valid(d.metrics,mode):
  return false
 var r:=decode_run(d)
 var stats:=Stats.snapshot(d["class"],r,false)
 var capacity:=maxi(1,roundi(float(Weapon.DATA[d.weapon][3])*float(stats.magazine)))
 if not (integer(d,"hp",1,int(stats.max_hp)) and integer(d,"armor",0,int(stats.max_armor)) and integer(d,"magazine",0,capacity) and integer(d,"grenades",0,2+Catalog.count(r.cards,"reserve"))):
  return false
 return Sector.valid(d.get("world"),d,r) if d.version==safe_version(mode) else not d.has("world")
static func capture(scene: Node) -> Dictionary:
 var r: Run=scene.run_state
 var w: Weapon=scene.weapon
 var snapshot: Dictionary={"version":VERSION,"seed":scene.run_seed,"sector":scene.sector,"completed":scene.completed_sectors,"event_count":scene.layout.event_count,"event_catalog":scene.event_catalog,"boss_version":scene.boss_version,"geometry_version":scene.geometry_version,"difficulty":scene.difficulty,"rule_cache_enabled":scene.rule_cache_enabled,
 "credits":r.credits,"weapon":r.weapon,"allowed":r.allowed.duplicate(),"allowed_cards":r.allowed_cards.duplicate(),
 "sold":r.sold.duplicate(true),"cards":r.cards.duplicate(true),"curses":r.curses.duplicate(true),
 "second_wind_used":r.second_wind_used,"location_level":r.location_level,"starter_claimed":r.starter_claimed,
 "portable_unlocked":r.portable_unlocked,"portable_charges":r.portable_charges,"portable_tier":r.portable_tier,"portable_id":r.portable_id,"challenges":r.challenges.progress.duplicate(true),"event_serial":r.events.serial,"metrics":r.metrics.snapshot(),"discoveries":r.discoveries.seen.duplicate(true),
 "class":scene.ability.class_id,"ability_cooldown":scene.ability.cooldown,"grenades":scene.ability.grenades,"grenade":scene.grenade_kind,"grenade_options":scene.grenade_options.duplicate(),
 "hp":scene.hp,"armor":scene.armor,"magazine":w.magazine,"reserve":w.reserve,"cooldown":w.cooldown,"reload_left":w.reload_left,"clear_left":w.clear_left,"equip_left":w.equip_left,"jammed":w.jammed,
 "elapsed":scene.elapsed,"kills":scene.kills,"shots":scene.shots_fired,"hits":scene.shots_hit}
 if scene.run_mode==Config.ENDLESS:
  snapshot.version=ENDLESS_VERSION
  snapshot.mode=Config.ENDLESS
  snapshot.depth=scene.endless_depth
 elif Config.isolated(scene.run_mode):
  snapshot.version=SCENARIO_VERSION
  snapshot.mode=scene.run_mode
  snapshot.rules=scene.run_rules.duplicate(true)
 return snapshot
