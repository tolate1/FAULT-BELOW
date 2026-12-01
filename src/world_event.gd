extends RefCounted
const Catalog=preload("res://src/card_catalog.gd")
const Effects=preload("res://src/effects.gd")
const Run=preload("res://src/run_state.gd")
const IDS=["reactor","power","treasure","anomaly","salvage","hazard"]
const NAMES=["Reactor stabilization","Power routing","Sealed treasury","Anomaly bargain","Salvage exchange","Hazardous salvage"]
const CHANNELS=["A","B","C"]
var kind: String
var selection: int=0
var state: String="idle"
var remaining: float=0
var target: int=0
var card: String=""
var curse: String=""
func _init(id: String,r: Run,seed_value: int) -> void:
 kind=id
 var rng:=RandomNumberGenerator.new()
 rng.seed=seed_value
 target=rng.randi_range(0,2)
 card=Catalog.pick(rng,r.cards,Effects.luck(r),0,4,[],r.allowed_cards)
 curse=Effects.CURSE_IDS[rng.randi_range(0,Effects.CURSE_IDS.size()-1)]
static func kind_for(seed_value: int,sector: int,index: int) -> String:
 return IDS[posmod(seed_value+(sector-1)*2+index,IDS.size())]
func choices(r: Run) -> Array[String]:
 match kind:
  "reactor": return ["Stabilize: remain within 2.5 m for 5 seconds / +80 CR","Decline"]
  "power": return ["Route channel A","Route channel B","Route channel C","Decline"]
  "treasure": return ["Take 65 CR","Take 36 reserve ammo + 20 HP","Decline"]
  "anomaly": return ["Accept "+(Catalog.describe(card) if Catalog.DATA.has(card) else "unavailable")+" / Curse: "+str(Effects.CURSES[curse][0]),"Decline"]
  "salvage": return ["Trade %d CR for 48 reserve ammo + 15 HP"%Effects.price(r,25),"Decline"]
  "hazard": return ["Accept 100 CR and 22 incoming damage","Decline"]
 return ["Decline"]
func describe(r: Run) -> String:
 if state=="active": return "STABILIZING %.1f s / Stay near terminal"%remaining
 if state!="idle": return state.to_upper()
 var list:=choices(r)
 return (("Required channel: "+CHANNELS[target]+"\n") if kind=="power" else "")+"T: cycle | E: "+list[selection]
func cycle(r: Run) -> void:
 if state=="idle": selection=(selection+1)%choices(r).size()
func risky() -> bool:
 return state=="idle" and kind in ["anomaly","hazard"] and selection==0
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
   return resolve(r,selection==target,70 if selection==target else 0)
  "treasure":
   return resolve(r,true,65 if selection==0 else 0,36 if selection==1 else 0,20 if selection==1 else 0)
  "anomaly":
   if not card in r.allowed_cards or Catalog.count(r.cards,card)>=int(Catalog.DATA[card][4]) or Effects.count(r,curse)>=20:
    return {}
   if not r.grant_card(card): return {}
   Effects.add_curse(r,curse)
   return resolve(r,true)
  "salvage":
   var price:=Effects.price(r,25)
   if r.credits<price: return {}
   return resolve(r,true,-price,48,15)
  "hazard": return resolve(r,true,100,0,0,22)
 return {}
func tick(r: Run,delta: float,near: bool) -> Dictionary:
 if state!="active": return {}
 if not near: return resolve(r,false)
 remaining=maxf(0,remaining-maxf(0,delta))
 return resolve(r,true,80) if remaining<=0 else {}
func snapshot() -> Dictionary:
 return {"kind":kind,"selection":selection,"state":state,"target":target,"card":card,"curse":curse}
static func valid(d: Variant,r: Run,expected: String) -> bool:
 if not d is Dictionary or d.get("kind")!=expected or not d.get("state") in ["idle","success","failed","declined"]:
  return false
 if typeof(d.get("selection"))!=TYPE_INT or d.selection<0 or d.selection>=(4 if expected=="power" else (3 if expected=="treasure" else 2)):
  return false
 return typeof(d.get("target"))==TYPE_INT and d.target>=0 and d.target<3 and d.get("card") in r.allowed_cards+[""] and d.get("curse") in Effects.CURSE_IDS
func restore(d: Dictionary) -> void:
 selection=d.selection
 state=d.state
 target=d.target
 card=d.card
 curse=d.curse
 remaining=0
