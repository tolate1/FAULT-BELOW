extends RefCounted
const Catalog=preload("res://src/card_catalog.gd")
const Effects=preload("res://src/effects.gd")
const Run=preload("res://src/run_state.gd")
const Economy=preload("res://src/economy_rules.gd")
const IDS=["reactor","power","treasure","anomaly","salvage","hazard","defense","hunt","anomaly_path","time_trial","unknown_cache"]
const NAMES=["Reactor stabilization","Power routing","Sealed treasury","Anomaly bargain","Salvage exchange","Hazardous salvage","Device defense","Elite hunt","Anomalous route","Timed route","Unknown cache"]
const CHANNELS=["A","B","C"]
var kind: String
var selection: int=0
var state: String="idle"
var remaining: float=0
var target: int=0
var card: String=""
var curse: String=""
var progress: int=0
var last_marker: int=-1
var integrity: float=100.0
var revealed: bool=false
func _init(id: String,r: Run,seed_value: int) -> void:
 kind=id
 var rng:=RandomNumberGenerator.new()
 rng.seed=seed_value
 target=rng.randi_range(0,2)
 card=Catalog.pick(rng,r.cards,Effects.luck(r),0,4,[],r.allowed_cards)
 curse=Effects.CURSE_IDS[rng.randi_range(0,Effects.CURSE_IDS.size()-1)]
static func kind_for(seed_value: int,sector: int,index: int,catalog_version: int=2) -> String:
 var count:=6 if catalog_version==1 else IDS.size()
 return IDS[posmod(posmod(seed_value,count)+(sector-1)*2+index,count)]
func route() -> Array[int]:
 return [target,(target+1)%3,(target+2)%3]
func unknown_text() -> String:
 return ["+%d CR"%Economy.EVENT_UNKNOWN_CACHE_CREDITS,"+%d ammo and +%d HP"%[Economy.EVENT_UNKNOWN_CACHE_AMMO,Economy.EVENT_UNKNOWN_CACHE_HEAL],"Electrical trap: %d incoming damage"%Economy.EVENT_UNKNOWN_CACHE_DAMAGE][target]
func reveal_information(r: Run) -> void:
 if kind=="unknown_cache" and Catalog.count(r.cards,"magnifier")>0:
  revealed=true
func choices(r: Run) -> Array[String]:
 match kind:
  "reactor": return ["Stabilize: remain within 2.5 m for 5 seconds / +%d CR"%Economy.EVENT_REACTOR_CREDITS,"Decline"]
  "power": return ["Route channel A","Route channel B","Route channel C","Decline"]
  "treasure": return ["Take %d CR"%Economy.EVENT_TREASURE_CREDITS,"Take %d reserve ammo + %d HP"%[Economy.EVENT_TREASURE_AMMO,Economy.EVENT_TREASURE_HEAL],"Decline"]
  "anomaly": return ["Accept "+(Catalog.describe(card) if Catalog.DATA.has(card) else "unavailable")+" / Curse: "+str(Effects.CURSES[curse][0]),"Decline"]
  "salvage": return ["Trade %d CR for %d reserve ammo + %d HP"%[Effects.price(r,Economy.EVENT_SALVAGE_COST),Economy.EVENT_SALVAGE_AMMO,Economy.EVENT_SALVAGE_HEAL],"Decline"]
  "hazard": return ["Accept %d CR and %d incoming damage"%[Economy.EVENT_HAZARD_CREDITS,Economy.EVENT_HAZARD_DAMAGE],"Decline"]
  "defense": return ["Defend device / eliminate 2 hostiles in 22s / +%d CR"%Economy.EVENT_DEFENSE_CREDITS,"Decline"]
  "hunt": return ["Eliminate elite within 20s / +%d CR"%Economy.EVENT_HUNT_CREDITS,"Decline"]
  "anomaly_path": return ["Traverse pads in indicated order within 16s / +%d CR"%Economy.EVENT_ANOMALY_PATH_CREDITS,"Decline"]
  "time_trial": return ["Reach TURN pad and return here in 12s / +%d CR"%Economy.EVENT_TIME_TRIAL_CREDITS,"Decline"]
  "unknown_cache": return ["Open cache: "+(unknown_text() if revealed else "UNKNOWN / may contain a trap"),"Decline"]
 return ["Decline"]
func describe(r: Run) -> String:
 reveal_information(r)
 if state=="active":
  match kind:
   "reactor": return "STABILIZING %.1f s / Stay near terminal"%remaining
   "defense": return "DEFEND / %.1f s / Integrity %d%% / %d left"%[remaining,ceili(integrity),progress]
   "hunt": return "HUNT / %.1f s / %d left"%[remaining,progress]
   "anomaly_path": return "ROUTE / %.1f s / Next %s (%d/3)"%[remaining,CHANNELS[route()[mini(progress,2)]],progress]
   "time_trial": return "%.1f s / %s"%[remaining,"RETURN TO TERMINAL" if progress>0 else "REACH TURN PAD"]
  return "ACTIVE"
 if state!="idle": return state.to_upper()
 var list:=choices(r)
 return (("Required channel: "+CHANNELS[target]+"\n") if kind=="power" else "")+"T: cycle | E: "+list[selection]
func cycle(r: Run) -> void:
 if state=="idle": selection=(selection+1)%choices(r).size()
func risky() -> bool:
 return state=="idle" and kind in ["anomaly","hazard","unknown_cache"] and selection==0
func result(credits: int=0,ammo: int=0,heal: int=0,damage: int=0) -> Dictionary:
 return {"credits":credits,"ammo":ammo,"heal":heal,"damage":damage,"state":state}
func resolve(r: Run,success: bool,credits: int=0,ammo: int=0,heal: int=0,damage: int=0) -> Dictionary:
 state="success" if success else "failed"
 remaining=0
 r.credits+=credits
 return result(credits,ammo,heal,damage)
func interact(r: Run) -> Dictionary:
 if state!="idle": return {}
 if selection==choices(r).size()-1:
  state="declined"
  return result()
 match kind:
  "reactor":
   state="active"
   remaining=5.0
   return result()
  "power":
   return resolve(r,selection==target,Economy.EVENT_POWER_CREDITS if selection==target else 0)
  "treasure":
   return resolve(r,true,Economy.EVENT_TREASURE_CREDITS if selection==0 else 0,Economy.EVENT_TREASURE_AMMO if selection==1 else 0,Economy.EVENT_TREASURE_HEAL if selection==1 else 0)
  "anomaly":
   if not card in r.allowed_cards or Catalog.count(r.cards,card)>=int(Catalog.DATA[card][4]) or Effects.count(r,curse)>=20:
    return {}
   if not r.grant_card(card): return {}
   Effects.add_curse(r,curse)
   return resolve(r,true)
  "salvage":
   var price:=Effects.price(r,Economy.EVENT_SALVAGE_COST)
   if r.credits<price: return {}
   return resolve(r,true,-price,Economy.EVENT_SALVAGE_AMMO,Economy.EVENT_SALVAGE_HEAL)
  "hazard": return resolve(r,true,Economy.EVENT_HAZARD_CREDITS,0,0,Economy.EVENT_HAZARD_DAMAGE)
  "defense","hunt","anomaly_path","time_trial":
   state="active"
   remaining=22.0 if kind=="defense" else (20.0 if kind=="hunt" else (16.0 if kind=="anomaly_path" else 12.0))
   progress=2 if kind=="defense" else (1 if kind=="hunt" else 0)
   integrity=100.0
   last_marker=-1
   return result()
  "unknown_cache":
   revealed=true
   return resolve(r,true,Economy.EVENT_UNKNOWN_CACHE_CREDITS if target==0 else 0,Economy.EVENT_UNKNOWN_CACHE_AMMO if target==1 else 0,Economy.EVENT_UNKNOWN_CACHE_HEAL if target==1 else 0,Economy.EVENT_UNKNOWN_CACHE_DAMAGE if target==2 else 0)
 return {}
func tick(r: Run,delta: float,near: bool,inside: bool=true,marker: int=-1,alive: int=0,pressure: int=0) -> Dictionary:
 if state!="active": return {}
 if not inside or (kind=="reactor" and not near): return resolve(r,false)
 var dt:=maxf(0,delta)
 remaining=maxf(0,remaining-dt)
 if kind=="reactor":
  return resolve(r,true,Economy.EVENT_REACTOR_CREDITS) if remaining<=0 else {}
 if kind in ["defense","hunt"]:
  progress=maxi(0,alive)
  if kind=="defense":
   integrity=maxf(0,integrity-dt*14.0*maxi(0,pressure))
   if integrity<=0: return resolve(r,false)
  if progress==0: return resolve(r,true,Economy.EVENT_DEFENSE_CREDITS if kind=="defense" else Economy.EVENT_HUNT_CREDITS)
 elif kind=="time_trial":
  if progress==0 and marker==0:
   progress=1
  elif progress==1 and near:
   return resolve(r,true,Economy.EVENT_TIME_TRIAL_CREDITS)
 elif kind=="anomaly_path":
  if marker>=0 and marker!=last_marker:
   if marker!=route()[progress]: return resolve(r,false)
   progress+=1
   if progress==3: return resolve(r,true,Economy.EVENT_ANOMALY_PATH_CREDITS)
  last_marker=marker
 return resolve(r,false) if remaining<=0 else {}
func snapshot() -> Dictionary:
 return {"kind":kind,"selection":selection,"state":state,"target":target,"card":card,"curse":curse,"revealed":revealed}
static func valid(d: Variant,r: Run,expected: String) -> bool:
 if not d is Dictionary or d.get("kind")!=expected or not d.get("state") in ["idle","success","failed","declined"]:
  return false
 if typeof(d.get("selection"))!=TYPE_INT or d.selection<0 or d.selection>=(4 if expected=="power" else (3 if expected=="treasure" else 2)):
  return false
 return typeof(d.get("revealed",false))==TYPE_BOOL and typeof(d.get("target"))==TYPE_INT and d.target>=0 and d.target<3 and d.get("card") in r.allowed_cards+[""] and d.get("curse") in Effects.CURSE_IDS
func restore(d: Dictionary) -> void:
 selection=d.selection
 state=d.state
 target=d.target
 card=d.card
 curse=d.curse
 revealed=d.get("revealed",false)
 remaining=0
 progress=0
 last_marker=-1
 integrity=100.0
