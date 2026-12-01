extends RefCounted
const Run = preload("res://src/run_state.gd")
const CURSES = {
 "lock": ["Lock","Blocks removal of other curses"],
 "mirror": ["Broken mirror","-50 luck"],
 "burden": ["Burden","-15% movement speed"],
 "inflation": ["Inflation","+30% prices"],
 "weakness": ["Weakness","-20% weapon damage"],
 "rust": ["Rust","8% chance of weapon jam per copy"]
}
const CURSE_IDS = ["lock","mirror","burden","inflation","weakness","rust"]
static func count(state: Run, id: String) -> int:
 return int(state.curses.get(id,0))
static func total_curses(state: Run) -> int:
 var total := 0
 for n in state.curses.values():
  total += int(n)
 return total
static func luck(state: Run) -> int:
 return clampi(25*int(state.cards.get("fortune",0))-50*count(state,"mirror"),-75,200)
static func damage(state: Run) -> float:
 return maxf(0.2,1.0+0.15*int(state.cards.get("damage",0))+0.12*int(state.cards.get("red_deck",0))*total_curses(state)-0.2*count(state,"weakness"))
static func speed(state: Run) -> float:
 return maxf(0.35,1.0-0.15*count(state,"burden"))
static func price(state: Run, base: int) -> int:
 return ceili(base*(1.0+0.3*count(state,"inflation"))-0.00001)
static func curse_choices(state: Run) -> Array[String]:
 var ids: Array[String] = []
 for id in CURSE_IDS:
  if count(state,id)>0:
   ids.append(id)
 return ids
static func add_curse(state: Run, id: String) -> bool:
 if not CURSES.has(id):
  return false
 state.curses[id] = count(state,id)+1
 return true
static func cleanse(state: Run,id: String,free: bool=false) -> bool:
 if not CURSES.has(id):
  return false
 return state.remove_curse(id,0 if free else price(state,50))

static func reload_speed(state: Run) -> float:
 return 1.0+0.25*int(state.cards.get("quick_hands",0))
static func kill_heal(state: Run) -> int:
 return 3*int(state.cards.get("vampirism",0))
static func kill_credits(state: Run,base: int) -> int:
 return roundi(base*(1.0+0.20*int(state.cards.get("investor",0))))

static func jam_chance(state: Run) -> float:
 return clampf(0.08*count(state,"rust"),0.0,0.8)
