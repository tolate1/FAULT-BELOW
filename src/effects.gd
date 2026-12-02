extends RefCounted
const Run = preload("res://src/run_state.gd")
const Catalog=preload("res://src/card_catalog.gd")
const Economy=preload("res://src/economy_rules.gd")
const CURSES = {
 "lock": ["Lock","Blocks removal of other curses"],
 "mirror": ["Broken mirror","-50 luck"],
 "burden": ["Burden","-15% movement speed"],
 "inflation": ["Inflation","+30% prices"],
 "weakness": ["Weakness","-20% weapon damage"],
 "rust": ["Rust","8% chance of weapon jam per copy"],
 "leaky_pocket":["Leaky pocket","Lose CR per missed shot per copy"],
 "boomerang":["Boomerang","Lose 1 HP per missed shot per copy"],
 "oblivion":["Oblivion","Disables the minimap"],
 "empty_mind":["Empty mind","-20% technology per copy"],
 "placebo":["Placebo","-20% healing per copy"],
 "faceless":["Faceless","Disables active ability"]
}
const CURSE_IDS = ["lock","mirror","burden","inflation","weakness","rust","leaky_pocket","boomerang","oblivion","empty_mind","placebo","faceless"]
static func count(state: Run, id: String) -> int:
 return int(state.curses.get(id,0))
static func total_curses(state: Run) -> int:
 var total := 0
 for n in state.curses.values():
  total += int(n)
 return total
static func curse_description(id: String) -> String:
 if not CURSES.has(id): return ""
 if id=="leaky_pocket": return "Lose %d CR per missed shot per copy"%Economy.LEAKY_POCKET_LOSS_PER_MISS
 if id=="inflation": return "+%d%% prices"%roundi(Economy.INFLATION_PER_COPY*100.0)
 return str(CURSES[id][1])

static func luck(state: Run) -> int:
 return clampi(25*(Catalog.count(state.cards,"fortune")+Catalog.count(state.cards,"dark_deal"))-50*count(state,"mirror"),-75,200)
static func damage(state: Run) -> float:
 return maxf(0.2,1.0+0.15*Catalog.count(state.cards,"damage")+0.12*Catalog.count(state.cards,"red_deck")*total_curses(state)+0.35*Catalog.count(state.cards,"heavy_caliber")+0.5*Catalog.count(state.cards,"fragility")-0.2*count(state,"weakness"))
static func speed(state: Run) -> float:
 return maxf(0.35,1.0-0.15*count(state,"burden"))
static func price(state: Run, base: int) -> int:
 return ceili(base*(1.0+Economy.INFLATION_PER_COPY*count(state,"inflation"))*maxf(Economy.MIN_PRICE_FACTOR,1.0-Economy.CONTRACT_DISCOUNT_PER_COPY*Catalog.count(state.cards,"contract"))-0.00001)
static func curse_choices(state: Run) -> Array[String]:
 var ids: Array[String] = []
 for id in CURSE_IDS:
  if count(state,id)>0:
   ids.append(id)
 return ids
static func add_curse(state: Run, id: String) -> bool:
 if not CURSES.has(id):
  return false
 if count(state,id)>=20:
  return false
 state.curses[id] = count(state,id)+1
 state.events.publish("curse_added",{"id":id})
 return true
static func cleanse(state: Run,id: String,free: bool=false) -> bool:
 if not CURSES.has(id):
  return false
 if not state.remove_curse(id,0 if free else price(state,Economy.CLEANSE_CREDITS)):
  return false
 state.credits+=Economy.PURIFIER_REWARD_PER_COPY*Catalog.count(state.cards,"purifier")
 return true

static func reload_speed(state: Run) -> float:
 return 1.0+0.25*int(state.cards.get("quick_hands",0))
static func kill_heal(state: Run) -> int:
 return 3*int(state.cards.get("vampirism",0))
static func kill_credits(state: Run,base: int) -> int:
 return roundi(base*(1.0+Economy.INVESTOR_BONUS_PER_COPY*int(state.cards.get("investor",0))))

static func jam_chance(state: Run) -> float:
 return clampf(0.08*count(state,"rust"),0.0,0.8)
