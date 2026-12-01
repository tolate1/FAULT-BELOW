extends RefCounted
# id: display name, target, one-time XP reward
const DATA={
 "airborne":["Airborne eliminations",5,40],
 "shotgun":["Shotgun eliminations",10,50],
 "damage":["Damage dealt",1000,40],
 "survive":["Damage received after resistance",250,35],
 "blind_spin":["Hidden wheel results",3,40],
 "lightning":["Electric eliminations",5,50],
 "cursed":["Curses acquired",5,40],
 "victory":["Expeditions won",1,100],
 "medic_win":["Medic victory",1,100],
 "secret_phantom":["Ghost in motion: airborne critical eliminations",3,25],
 "secret_conductor":["Chain reaction: chained electrical eliminations",3,25],
 "secret_bastion":["Last line: elite eliminations",5,25]
}
const SECRET_REWARDS={"secret_phantom":"phantom","secret_conductor":"conductor","secret_bastion":"bastion"}
static func effective_classes(researched: Array[String],claims: Array) -> Array[String]:
 var result: Array[String]=researched.duplicate()
 for id in SECRET_REWARDS:
  if id in claims and not SECRET_REWARDS[id] in result:
   result.append(SECRET_REWARDS[id])
 return result
var progress: Dictionary={}
func add(id: String,amount: int=1) -> void:
 if not DATA.has(id) or amount<=0:
  return
 progress[id]=mini(int(DATA[id][1]),int(progress.get(id,0))+amount)
func observe(event: Dictionary) -> void:
 var d: Dictionary=event.data
 match event.kind:
  "hit":
   if d.get("source","unattributed")!="unattributed":
    add("damage",int(d.get("amount",0)))
  "kill":
   var source: String=d.get("source","unattributed")
   if source=="weapon":
    if bool(d.get("airborne",false)):
     add("airborne")
     if d.get("critical",false): add("secret_phantom")
    if d.get("weapon","") in ["basic_shotgun","pump_shotgun","auto_shotgun"]: add("shotgun")
   if source in ["chain","conductor"]: add("lightning")
   if source=="chain": add("secret_conductor")
   if source!="unattributed" and not str(d.get("elite","")).is_empty(): add("secret_bastion")
  "damage_received": add("survive",int(d.get("amount",0)))
  "spin":
   if d.get("hidden",false): add("blind_spin")
  "curse_added": add("cursed")
  "run_finished":
   if d.get("won",false):
    add("victory")
    if d.get("class","")=="medic": add("medic_win")
static func valid_progress(value: Variant) -> bool:
 if not value is Dictionary:
  return false
 for id in value:
  if not DATA.has(id) or typeof(value[id])!=TYPE_INT or value[id]<0 or value[id]>int(DATA[id][1]):
   return false
 return true
static func valid_claims(value: Variant,counts: Dictionary) -> bool:
 if not value is Array:
  return false
 var seen: Dictionary={}
 for id in value:
  if not DATA.has(id) or seen.has(id) or int(counts.get(id,0))<int(DATA[id][1]):
   return false
  seen[id]=true
 return true
