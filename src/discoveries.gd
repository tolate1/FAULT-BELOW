extends RefCounted
const Catalog=preload("res://src/card_catalog.gd")
const Weapon=preload("res://src/weapon.gd")
const Enemy=preload("res://src/enemy.gd")
const EventCatalog=preload("res://src/event_catalog.gd")
const BOSSES=["warden","overseer","null_guard"]
const BIOMES=["research","maintenance","dead_zone"]
const KINDS=["weapons","cards","curses","enemies","defeated","bosses","bosses_defeated","biomes","events"]
var seen: Dictionary={}
func add(kind: String,id: String) -> void:
 if not kind in KINDS or id.is_empty():
  return
 if not seen.has(kind):
  seen[kind]={}
 seen[kind][id]=true
func observe(event: Dictionary) -> void:
 var d: Dictionary=event.data
 match event.kind:
  "weapon_equipped","shot":
   if Weapon.DATA.has(d.get("weapon")): add("weapons",d.weapon)
  "card_added": add("cards",str(d.get("id","")))
  "curse_added": add("curses",str(d.get("id","")))
  "enemy_seen","hit","kill":
   if d.get("boss",false):
    var id: String=d.get("boss_id","")
    if id in BOSSES:
     add("bosses",id)
     if event.kind=="kill": add("bosses_defeated",id)
   else:
    var id: String=d.get("enemy","")
    if Enemy.TYPES.has(id):
     add("enemies",id)
     if event.kind=="kill": add("defeated",id)
  "room_entered":
   var id: String=d.get("event_id","")
   if id in EventCatalog.IDS: add("events",id)
  "sector_generated":
   var i:=int(d.get("sector",0))-1
   if i>=0 and i<BIOMES.size(): add("biomes",BIOMES[i])
static func pool(kind: String,curse_ids: Array) -> Array:
 match kind:
  "weapons": return Weapon.DATA.keys()
  "cards": return Catalog.DATA.keys()
  "curses": return curse_ids
  "enemies","defeated": return Enemy.TYPES.keys()
  "bosses","bosses_defeated": return BOSSES
  "biomes": return BIOMES
  "events": return EventCatalog.IDS
 return []
static func valid(value: Variant,curse_ids: Array) -> bool:
 if not value is Dictionary:
  return false
 for kind in value:
  if not kind in KINDS or not value[kind] is Dictionary:
   return false
  for id in value[kind]:
   if not id in pool(kind,curse_ids) or typeof(value[kind][id])!=TYPE_BOOL or not value[kind][id]:
    return false
 for id in value.get("defeated",{}):
  if not value.get("enemies",{}).has(id): return false
 for id in value.get("bosses_defeated",{}):
  if not value.get("bosses",{}).has(id): return false
 return true
static func merge(target: Dictionary,source: Dictionary) -> int:
 var added:=0
 for kind in source:
  if not target.has(kind): target[kind]={}
  for id in source[kind]:
   if not target[kind].has(id):
    target[kind][id]=true
    added+=1
 return added

static func difference(previous: Dictionary,current: Dictionary) -> Dictionary:
 var result: Dictionary={}
 for kind in current:
  for id in current[kind]:
   if not previous.get(kind,{}).has(id):
    if not result.has(kind): result[kind]={}
    result[kind][id]=true
 return result
static func valid_delta(value: Variant,curse_ids: Array) -> bool:
 if not value is Dictionary: return false
 for kind in value:
  if not kind in KINDS or not value[kind] is Dictionary: return false
  for id in value[kind]:
   if not id in pool(kind,curse_ids) or typeof(value[kind][id])!=TYPE_BOOL or not value[kind][id]: return false
 return true
