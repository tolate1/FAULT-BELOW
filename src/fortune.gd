extends RefCounted
const Run = preload("res://src/run_state.gd")
const Effects = preload("res://src/effects.gd")
const Catalog=preload("res://src/card_catalog.gd")
const Economy=preload("res://src/economy_rules.gd")
const NAMES = ["Rare card","Curse","Credits","25 HP","Empty","Credits","Cleanse","Card"]
const WEIGHTS = Economy.FORTUNE_WEIGHTS
const SENSITIVITY = Economy.FORTUNE_SENSITIVITY
const DURATION := Economy.FORTUNE_DURATION
const MAX_SPINS := Economy.FORTUNE_MAX_SPINS
var state: Run
var rng := RandomNumberGenerator.new()
var hidden: bool = false
var spins: int = 0
var pending: int = -1
var pending_id: String = ""
var remaining: float = 0.0
var weights: Array[float] = []
var last: String = "Ready"
func _init(run: Run, seed_value: int) -> void:
 state = run
 rng.seed = seed_value
 hidden = rng.randf()<0.35
 refresh()
func refresh() -> void:
 weights.clear()
 for i in range(WEIGHTS.size()):
  weights.append(WEIGHTS[i]*maxf(0.1,1.0+SENSITIVITY[i]*Effects.luck(state)/100.0))
func total_weight() -> float:
 var total := 0.0
 for w in weights:
  total += w
 return total
func center_angle(index: int) -> float:
 var prior := 0.0
 for i in range(index):
  prior += weights[i]
 return TAU*(prior+weights[index]*0.5)/total_weight()
func cost() -> int:
 return Effects.price(state,Economy.fortune_base_cost(spins))
static func outcome_name(index: int) -> String:
 if index==2: return "%d CR"%Economy.FORTUNE_SMALL_CREDITS
 if index==5: return "%d CR"%Economy.FORTUNE_JACKPOT_CREDITS
 return NAMES[index] if index>=0 and index<NAMES.size() else ""
func start() -> bool:
 if pending>=0 or spins>=MAX_SPINS or state.credits<cost():
  return false
 refresh()
 state.credits-=cost()
 spins+=1
 var draw := rng.randf()*total_weight()
 pending=weights.size()-1
 for i in range(weights.size()):
  draw-=weights[i]
  if draw<0:
   pending=i
   break
 pending_id=""
 if pending==1:
  pending_id=Effects.CURSE_IDS[rng.randi_range(0,Effects.CURSE_IDS.size()-1)]
 elif pending==0:
  pending_id=Catalog.pick(rng,state.cards,Effects.luck(state),2,4,[],state.allowed_cards)
 elif pending==7:
  pending_id=Catalog.pick(rng,state.cards,Effects.luck(state),0,1,[],state.allowed_cards)
 elif pending==6:
  var choices := Effects.curse_choices(state)
  if not choices.is_empty():
   pending_id=choices[0] # lock always first
 remaining=DURATION
 last="Spinning..."
 return true
func tick(delta: float) -> Dictionary:
 if pending<0:
  return {}
 remaining=maxf(0.0,remaining-maxf(0.0,delta))
 if remaining>0:
  return {}
 var result := pending
 var id := pending_id
 pending=-1
 pending_id=""
 var heal := 0
 last=outcome_name(result)
 match result:
  0,7:
   if state.grant_card(id):
    last="Card: "+str(Catalog.DATA[id][0])
   else:
    state.credits+=Economy.CARD_VOUCHER_CREDITS
    last="Card unavailable: +%d CR"%Economy.CARD_VOUCHER_CREDITS
  1:
   if Effects.add_curse(state,id):
    last="Curse: "+str(Effects.CURSES[id][0])
   else:
    last="Curse at limit"
  2: state.credits+=Economy.FORTUNE_SMALL_CREDITS
  3: heal=Economy.FORTUNE_HEAL_AMOUNT
  5: state.credits+=Economy.FORTUNE_JACKPOT_CREDITS
  6:
   if id.is_empty() or not Effects.cleanse(state,id,true):
    state.credits+=Economy.FORTUNE_CLEANSE_FALLBACK_CREDITS
    last="No eligible curse: +%d CR"%Economy.FORTUNE_CLEANSE_FALLBACK_CREDITS
   else:
    last="Cleansed "+str(Effects.CURSES[id][0])
 state.events.publish("spin",{"hidden":hidden,"index":result,"spin":spins})
 return {"index":result,"heal":heal,"text":last}
