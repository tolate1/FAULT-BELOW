extends RefCounted
const Economy=preload("res://src/economy_rules.gd")
# name, description, base price, rarity (0..4), maximum copies
const DATA={
 "damage":["Calibration","+15% weapon damage",45,0,20],
 "cadence":["Accelerator","+15% fire rate",45,0,20],
 "fortune":["Lucky find","+25 luck",55,1,12],
 "quick_hands":["Quick hands","+25% reload speed",45,0,20],
 "vampirism":["Vampirism","+3 HP per kill",55,1,20],
 "investor":["Investor","Kill credits per copy",45,0,20],
 "fortification":["Fortification","+25 maximum HP",50,0,20],
 "composite":["Composite","+30 armor capacity",50,0,20],
 "extended_mag":["Extended magazine","+25% magazine capacity",50,0,20],
 "precision":["Precision","+10 percentage points critical chance",60,1,10],
 "iron_will":["Iron will","+10 percentage points damage resistance",65,2,9],
 "med_supply":["Medical supplies","+30% healing",50,0,20],
 "reset":["Reset","-15% ability cooldown",60,1,6],
 "tech":["Technician","+25% technology and ability duration",65,1,20],
 "steady_aim":["Steady aim","-10% spread",45,0,9],
 "red_deck":["Red deck","+12% weapon damage per curse",100,2,20],
 "heavy_caliber":["Heavy caliber","+35% damage / -15% fire rate",65,1,10],
 "last_round":["Last argument","Triple damage on last round",100,3,1],
 "fire_rounds":["Incendiary","20% hit chance to burn",65,1,5],
 "cryo_rounds":["Cryogenic charge","20% hit chance to slow",65,1,5],
 "conduction":["Conductor","15% hit chance: chain to 2 nearby enemies",95,2,5],
 "thermal_shock":["Thermal shock","Fire hits on chilled targets deal bonus damage",100,2,5],
 "overload":["Overload","Chain damage on burning targets increased",100,2,5],
 "contract":["Contract","-10% prices",50,0,7],
 "seeker":["Seeker","+15% non-common rarity weights",75,1,10],
 "synchrony":["Synchrony","Kills reduce ability cooldown by 1 second",75,1,10],
 "absorption":["Absorption","Taking damage reduces ability cooldown",80,2,10],
 "second_wind":["Second wind","Prevent one lethal hit per run; restore 25% HP",150,4,1],
 "glass_heart":["Glass heart","+50% critical damage / -20% healing",90,2,5],
 "fragility":["Fragility","+50% damage / -30% max HP",90,2,3],
 "dark_deal":["Dark deal","+25 luck / -20 armor capacity",75,2,5],
 "adrenaline":["Adrenaline","+30% damage below 35% HP",75,1,5],
 "reserve":["Reserve","+1 grenade capacity and charge",80,2,3],
 "recycler":["Recycler","CR when declining a card group per copy",55,1,3],
 "purifier":["Purifier","CR per removed curse per copy",65,1,3],
 "regeneration":["Regeneration","+1 HP per second outside combat after 5s",80,2,3],
 "epicenter":["Epicenter","Burning kills spread fire to 2 visible enemies",100,2,5],
 "scavenger":["Scavenger","+2 reserve ammunition per kill",50,0,10],
 "replenish":["Replenishment","+1 grenade per combat room cleared, up to capacity",100,3,2],
 "gambler":["Gambler","Adds one optional fortune room per copy in each subsequent sector (max 2)",100,2,2],
 "shopaholic":["Shopaholic","Adds one optional shop per copy in each subsequent sector (max 2)",100,2,2],
 "reroll_coupon":["Reroll coupon","-20% base reroll cost per copy, minimum 40% of base",75,1,3],
 "magnifier":["Magnifier","Reveal hidden shop cards, free card risks and sealed caches",95,2,1],
 "hoarder":["Hoarder","Adds a bonus loot cache to each combat room in subsequent sectors",100,2,1]
}
# Starter deck includes meaningful weapon, economy and elemental builds.
const STARTER=["damage","cadence","fortune","quick_hands","fortification","composite","med_supply","fire_rounds","cryo_rounds","conduction"]
const RESEARCH=[
 ["vampirism","iron_will","steady_aim","regeneration"],
 ["thermal_shock","overload","epicenter","tech"],
 ["extended_mag","precision","heavy_caliber","last_round","glass_heart","scavenger"],
 ["investor","contract","seeker","recycler","purifier","dark_deal"],
 ["reset","red_deck","synchrony","absorption","second_wind","fragility","adrenaline","reserve","replenish","gambler","shopaholic","reroll_coupon","magnifier","hoarder"]
]
const RESEARCH_NAMES=["Survival","Elements","Ballistics","Economy","Synergies"]
const RESEARCH_COSTS=[25,35,45,55,65]
const RESEARCH_TOTAL=34
const RARITIES=["Common","Uncommon","Rare","Epic","Legendary"]
const WEIGHTS=[50.0,28.0,15.0,6.0,1.0]
const SENSITIVITY=[0.0,0.25,1.0,1.5,2.0]
static func count(cards: Dictionary,id: String) -> int:
 return clampi(int(cards.get(id,0)),0,int(DATA.get(id,["","","",0,0])[4]))
static func can_add(cards: Dictionary,id: String) -> bool:
 return DATA.has(id) and count(cards,id)<int(DATA[id][4])
static func add(cards: Dictionary,id: String) -> bool:
 if not can_add(cards,id):
  return false
 cards[id]=count(cards,id)+1
 return true
static func weight(tier: int,luck: int,seeker: int) -> float:
 return float(WEIGHTS[tier])*maxf(0.1,1.0+float(SENSITIVITY[tier])*clampi(luck,-75,200)/100.0)*(1.0+0.15*seeker if tier>0 else 1.0)
static func pick(rng: RandomNumberGenerator,cards: Dictionary,luck: int,min_tier: int=0,max_tier: int=4,exclude: Array=[],allowed: Variant=null) -> String:
 var pools: Array=[[],[],[],[],[]]
 var weights: Array[float]=[]
 var total:=0.0
 for id in DATA:
  if can_add(cards,id) and not id in exclude and (allowed==null or id in allowed):
   pools[int(DATA[id][3])].append(id)
 for i in range(5):
  var w:=weight(i,luck,count(cards,"seeker")) if i>=min_tier and i<=max_tier and not pools[i].is_empty() else 0.0
  weights.append(w)
  total+=w
 if total<=0:
  return ""
 var draw:=rng.randf()*total
 for i in range(5):
  if weights[i]<=0:
   continue
  draw-=weights[i]
  if draw<=0:
   return pools[i][rng.randi_range(0,pools[i].size()-1)]
 for i in range(4,-1,-1):
  if weights[i]>0:
   return pools[i].back()
 return ""
static func describe(id: String) -> String:
 if not DATA.has(id):
  return "Unknown card"
 var d: Array=DATA[id]
 var description: String=str(d[1])
 if id=="recycler": description="+%d CR when declining a card group per copy"%Economy.RECYCLER_DECLINE_CREDITS_PER_COPY
 if id=="purifier": description="+%d CR per removed curse per copy"%Economy.PURIFIER_REWARD_PER_COPY
 if id=="investor": description="+%.0f%% kill credits per copy"%(Economy.INVESTOR_BONUS_PER_COPY*100.0)
 if id=="contract": description="-%d%% shop prices per copy"%roundi(Economy.CONTRACT_DISCOUNT_PER_COPY*100.0)
 if id=="purifier": description="+%d CR per removed curse per copy"%Economy.PURIFIER_REWARD_PER_COPY
 return "%s [%s]\n%s" % [d[0],RARITIES[d[3]],description]
