extends RefCounted
const Weapon=preload("res://src/weapon.gd")
const Config=preload("res://src/run_config.gd")
const FIELDS=["dealt","received","visited","cleared","bosses"]
var totals: Dictionary={"dealt":0,"received":0,"visited":0,"cleared":0,"bosses":0}
var weapon_shots: Dictionary={}
var complete: bool=true
func observe(event: Dictionary) -> void:
 var d: Dictionary=event.data
 match event.kind:
  "hit": totals.dealt+=maxi(0,int(d.get("amount",0)))
  "damage_received": totals.received+=maxi(0,int(d.get("amount",0)))
  "sector_generated","room_entered": totals.visited+=1
  "room_cleared":
   totals.cleared+=1
   if d.get("room",0)==3:
    totals.bosses+=1
  "shot":
   var id: String=d.get("weapon","")
   if Weapon.DATA.has(id):
    weapon_shots[id]=int(weapon_shots.get(id,0))+1
func snapshot() -> Dictionary:
 return {"totals":totals.duplicate(true),"weapon_shots":weapon_shots.duplicate(true),"complete":complete}
func restore(d: Dictionary) -> void:
 totals=d.totals.duplicate(true)
 weapon_shots=d.weapon_shots.duplicate(true)
 complete=d.complete
static func valid(d: Variant,mode: String=Config.EXPEDITION) -> bool:
 if not d is Dictionary or typeof(d.get("complete"))!=TYPE_BOOL or not d.get("totals") is Dictionary or not d.get("weapon_shots") is Dictionary:
  return false
 if d.totals.size()!=FIELDS.size():
  return false
 for field in FIELDS:
  var n: Variant=d.totals.get(field)
  if typeof(n)!=TYPE_INT or n<0 or n>1000000000:
   return false
 if d.totals.bosses>d.totals.cleared or d.totals.cleared>d.totals.visited or d.totals.bosses>Config.max_depth(mode) or d.totals.cleared>3*Config.max_depth(mode) or d.totals.visited>16*Config.max_depth(mode):
  return false
 for id in d.weapon_shots:
  if not Weapon.DATA.has(id) or typeof(d.weapon_shots[id])!=TYPE_INT or d.weapon_shots[id]<1 or d.weapon_shots[id]>100000000:
   return false
 return true
