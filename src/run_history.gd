extends RefCounted
const Metrics=preload("res://src/run_metrics.gd")
const Weapon=preload("res://src/weapon.gd")
const Classes=preload("res://src/classes.gd")
const Catalog=preload("res://src/card_catalog.gd")
const Effects=preload("res://src/effects.gd")
const Config=preload("res://src/run_config.gd")
const Discoveries=preload("res://src/discoveries.gd")
const LIMIT=50
const REASONS=["evacuated","combat","curse","cache_trap","anomaly","electrical","fall","abandoned","failed","extracted","time_limit"]
static func integer(d: Dictionary,key: String,lo: int,hi: int) -> bool:
 var n: Variant=d.get(key)
 return typeof(n)==TYPE_INT and n>=lo and n<=hi
static func valid_record(d: Variant) -> bool:
 if not d is Dictionary or not integer(d,"seed",0,9223372036854475807) or not integer(d,"sector",1,3) or not integer(d,"kills",0,1000000) or not integer(d,"shots",0,100000000) or not integer(d,"hits",0,d.shots):
  return false
 var mode: Variant=d.get("mode",Config.EXPEDITION)
 if not Config.valid_mode(mode) or not Config.valid(d.get("difficulty","standard")) or typeof(d.get("won"))!=TYPE_BOOL:
  return false
 if not d.get("class") in Classes.IDS or not Weapon.DATA.has(d.get("weapon")) or not d.get("reason") in REASONS:
  return false
 var depth: Variant=d.get("depth",d.sector)
 if typeof(depth)!=TYPE_INT or depth<1 or depth>Config.max_depth(mode) or Config.biome(depth)!=d.sector or not integer(d,"sectors",0,depth):
  return false
 var difficulty: String=d.get("difficulty","standard")
 if not Config.valid_rules(mode,d.get("rules",{}),d.seed,difficulty):
  return false
 if mode==Config.ENDLESS:
  if not d.has("depth") or not integer(d,"seed",0,4294967295) or d.won or d.reason in ["evacuated","time_limit"] or d.sectors!=(depth if d.reason=="extracted" else depth-1):
   return false
  if not integer(d,"xp",0,Config.MAX_ENDLESS_XP) or d.xp!=Config.endless_xp(d.sectors,d.reason,difficulty):
   return false
 elif Config.isolated(mode):
  if not integer(d,"seed",0,4294967295) or d.reason=="extracted" or d.won!=(d.reason=="evacuated") or not integer(d,"xp",0,0):
   return false
  if d.won and d.sectors!=Config.max_depth(mode):
   return false
  if not d.won and d.sectors>=Config.max_depth(mode):
   return false
  if d.reason=="time_limit" and mode!=Config.TRIAL:
   return false
 elif d.reason in ["extracted","time_limit"] or d.won!=(d.reason=="evacuated") or d.won!=(d.sectors==3) or not integer(d,"xp",0,338) or d.xp!=Config.xp(d.sectors,d.won,difficulty):
  return false
 if typeof(d.get("time")) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(float(d.time)) or d.time<0 or d.time>10000000 or not d.get("generator") in [1,2,3]:
  return false
 if mode==Config.TRIAL:
  var limit:=Config.deadline(mode,d.rules)
  if float(d.time)>limit or (d.reason=="time_limit" and not is_equal_approx(float(d.time),limit)) or (d.won and float(d.time)>=limit):
   return false
 if not Discoveries.valid_delta(d.get("discoveries",{}),Effects.CURSE_IDS): return false
 if Config.isolated(mode) and not d.get("discoveries",{}).is_empty(): return false
 if d.has("geometry_version") and not integer(d,"geometry_version",1,10): return false
 if d.has("boss_version") and not integer(d,"boss_version",1,2): return false
 if not d.get("cards") is Dictionary or not d.get("curses") is Dictionary or not Metrics.valid(d.get("metrics"),mode):
  return false
 for id in d.cards:
  if not Catalog.DATA.has(id) or typeof(d.cards[id])!=TYPE_INT or d.cards[id]<1 or d.cards[id]>int(Catalog.DATA[id][4]):
   return false
 for id in d.curses:
  if not id in Effects.CURSE_IDS or typeof(d.curses[id])!=TYPE_INT or d.curses[id]<1 or d.curses[id]>20:
   return false
 return true
static func valid(records: Variant) -> bool:
 if not records is Array or records.size()>LIMIT:
  return false
 for record in records:
  if not valid_record(record):
   return false
 return true
static func capture(scene: Node,won: bool,reason: String,earned: int) -> Dictionary:
 var record: Dictionary={"seed":scene.run_seed,"generator":scene.event_catalog+1 if scene.layout.event_count>0 else 1,"boss_version":scene.boss_version,"geometry_version":scene.geometry_version,"difficulty":scene.difficulty,"sector":scene.sector,"sectors":scene.completed_sectors,"won":won,"reason":reason,"time":scene.elapsed,"class":scene.ability.class_id,"weapon":scene.weapon.id,"kills":scene.kills,"shots":scene.shots_fired,"hits":scene.shots_hit,"xp":earned,"cards":scene.run_state.cards.duplicate(true),"curses":scene.run_state.curses.duplicate(true),"metrics":scene.run_state.metrics.snapshot()}
 if scene.run_mode==Config.ENDLESS:
  record.mode=Config.ENDLESS
  record.depth=scene.endless_depth
 elif Config.isolated(scene.run_mode):
  record.mode=scene.run_mode
  record.rules=scene.run_rules.duplicate(true)
 return record
static func append(records: Array,record: Dictionary) -> void:
 records.push_front(record.duplicate(true))
 if records.size()>LIMIT:
  records.pop_back()
static func totals(records: Array) -> Dictionary:
 var result={"runs":records.size(),"wins":0,"kills":0,"shots":0,"hits":0,"dealt":0,"received":0,"time":0.0,"xp":0,"partial":0,"endless_best":0,"trial_best":{},"classes":{},"weapons":{}}
 for r in records:
  var mode: String=r.get("mode",Config.EXPEDITION)
  result.wins+=1 if mode==Config.EXPEDITION and r.won else 0
  if mode==Config.TRIAL and r.won:
   var id: String=r.rules.trial
   result.trial_best[id]=minf(float(result.trial_best.get(id,r.time)),float(r.time))
  if mode==Config.ENDLESS:
   result.endless_best=maxi(result.endless_best,r.sectors)
  for key in ["kills","shots","hits","time","xp"]:
   result[key]+=r[key]
  result.dealt+=r.metrics.totals.dealt
  result.received+=r.metrics.totals.received
  result.partial+=0 if r.metrics.complete else 1
  result.classes[r["class"]]=int(result.classes.get(r["class"],0))+1
  for id in r.metrics.weapon_shots:
   result.weapons[id]=int(result.weapons.get(id,0))+int(r.metrics.weapon_shots[id])
 return result
static func matching_indices(records: Array,seed_query: String,outcome: int,difficulty: String,mode: String="") -> Array[int]:
 var matching: Array[int]=[]
 var seed_text:=seed_query.strip_edges()
 for index in range(records.size()):
  var record: Dictionary=records[index]
  var success: bool=record.won or record.reason=="extracted"
  if outcome==1 and not success or outcome==2 and success:
   continue
  if not mode.is_empty() and record.get("mode",Config.EXPEDITION)!=mode:
   continue
  if not difficulty.is_empty() and record.get("difficulty","standard")!=difficulty:
   continue
  if not seed_text.is_empty() and not str(record.seed).contains(seed_text):
   continue
  matching.append(index)
 return matching
static func favorite(counts: Dictionary) -> String:
 var best: String=""
 var score:=0
 var ids:=counts.keys()
 ids.sort()
 for id in ids:
  if int(counts[id])>score:
   best=id
   score=int(counts[id])
 return best
static func accuracy(shots: int,hits: int) -> String:
 return "—" if shots==0 else "%.1f%%"%(100.0*hits/shots)
static func reason_name(reason: String) -> String:
 return {"evacuated":"Evacuated","combat":"Combat death","curse":"Curse backlash","cache_trap":"Cache trap","anomaly":"Hazardous salvage","electrical":"Electrical hazard","fall":"Fell outside the facility","abandoned":"Abandoned","failed":"Failed","extracted":"Extracted","time_limit":"Time expired"}[reason]
static func duration(seconds: float) -> String:
 return "%d:%02d"%[floori(seconds/60.0),int(seconds)%60]
static func build_text(d: Dictionary) -> String:
 var lines: PackedStringArray=[]
 for id in d.cards:
  lines.append("%s ×%d"%[Catalog.DATA[id][0],d.cards[id]])
 for id in d.curses:
  lines.append("%s ×%d [curse]"%[Effects.CURSES[id][0],d.curses[id]])
 return "No modifiers" if lines.is_empty() else ", ".join(lines)
