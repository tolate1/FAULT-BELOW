extends RefCounted
const Catalog=preload("res://src/card_catalog.gd")
const Effects=preload("res://src/effects.gd")
const Run=preload("res://src/run_state.gd")
const Economy=preload("res://src/economy_rules.gd")
var state: Run
var offers: Array[Dictionary]=[]
var resolved: bool=false
var selected: int=-1
func _init(run: Run,seed_value: int) -> void:
 state=run
 var rng:=RandomNumberGenerator.new()
 rng.seed=seed_value
 var used: Array=[]
 for i in range(3):
  var id:=Catalog.pick(rng,state.cards,Effects.luck(state),1 if i==2 else 0,4,used,state.allowed_cards)
  if id.is_empty() and i==2:
   id=Catalog.pick(rng,state.cards,Effects.luck(state),0,4,used,state.allowed_cards)
  if not id.is_empty():
   used.append(id)
  var curse: String=""
  if i==2 and not id.is_empty():
   var possible: Array[String]=[]
   for candidate in Effects.CURSE_IDS:
    if Effects.count(state,candidate)<20:
     possible.append(candidate)
   if not possible.is_empty():
    curse=possible[rng.randi_range(0,possible.size()-1)]
  offers.append({"id":id,"curse":curse,"hidden":not curse.is_empty()})
 reveal_information()
func reveal_information() -> void:
 if Catalog.count(state.cards,"magnifier")>0:
  for offer in offers:
   offer.hidden=false
func describe(index: int,short: bool=false) -> String:
 if resolved:
  return "CHOSEN" if index==selected else "CLOSED"
 if index<0 or index>=offers.size():
  return "Unavailable"
 var offer:=offers[index]
 if offer.hidden:
  return "UNKNOWN / RISK\nOne card + one curse" if short else "Unknown card (uncommon or better if available)\nTaking it also grants an unknown curse.\nE: Accept risk"
 if offer.id.is_empty() or not Catalog.can_add(state.cards,offer.id):
  return ("SUPPLY VOUCHER\n+%d CR"%Economy.CARD_VOUCHER_CREDITS) if short else "Card unavailable: +%d CR\nE: Take"%Economy.CARD_VOUCHER_CREDITS
 var d: Array=Catalog.DATA[offer.id]
 var risk: String="" if offer.curse.is_empty() else "\nCurse: "+str(Effects.CURSES[offer.curse][0])
 return "%s\n%s / FREE" % [d[0],Catalog.RARITIES[d[3]]]+risk if short else Catalog.describe(offer.id)+risk+("\n"+str(Effects.curse_description(offer.curse)) if not offer.curse.is_empty() else "")+"\nE: Take one free card"
func tier(index: int) -> int:
 if resolved or index<0 or index>=offers.size() or offers[index].hidden or offers[index].id.is_empty():
  return -1
 return int(Catalog.DATA[offers[index].id][3])
func claim(index: int) -> Dictionary:
 if resolved or index<0 or index>=offers.size():
  return {}
 var offer:=offers[index]
 var text: String
 if state.grant_card(offer.id):
  text="Card: "+str(Catalog.DATA[offer.id][0])
  if not offer.curse.is_empty() and Effects.add_curse(state,offer.curse):
   text+=" / Curse: "+str(Effects.CURSES[offer.curse][0])
 else:
  state.credits+=Economy.CARD_VOUCHER_CREDITS
  text="Card unavailable: +%d CR"%Economy.CARD_VOUCHER_CREDITS
 resolved=true
 selected=index
 return {"text":text}
func decline() -> Dictionary:
 if resolved:
  return {}
 resolved=true
 var reward:=Economy.RECYCLER_DECLINE_CREDITS_PER_COPY*Catalog.count(state.cards,"recycler")
 state.credits+=reward
 return {"text":"Card group declined"+(" / +%d CR"%reward if reward>0 else "")}
