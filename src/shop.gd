extends RefCounted
const Run = preload("res://src/run_state.gd")
const Weapon = preload("res://src/weapon.gd")
const Effects = preload("res://src/effects.gd")
const CARDS = {
 "damage": ["Calibration", "+15% weapon damage", 45],
 "cadence": ["Accelerator", "+15% fire rate", 45],
 "fortune": ["Lucky find", "+25 luck", 55],
 "quick_hands": ["Quick hands","+25% reload speed",45],
 "vampirism": ["Vampirism","+3 HP per kill",55],
 "investor": ["Investor","+20% kill credits",45],
 "fortification":["Fortification","+25 maximum HP",50],
 "composite":["Composite","+30 armor capacity",50],
 "extended_mag":["Extended magazine","+25% magazine capacity",50],
 "precision":["Precision","+10 percentage points critical chance",60],
 "iron_will":["Iron will","+10 percentage points damage resistance",65],
 "med_supply":["Medical supplies","+30% healing",50],
 "reset":["Reset","-15% ability cooldown",60],
 "tech":["Technician","+25% technology and ability duration",65],
 "steady_aim":["Steady aim","-10% spread",45]
}
var run: Run
var rng := RandomNumberGenerator.new()
var offers: Array[Dictionary] = []
var revision: int = 0
var namespace_id: int=1
func _init(state: Run, seed_value: int, shop_namespace: int=1) -> void:
 run = state
 namespace_id=shop_namespace
 rng.seed = seed_value
 generate()
func card_pick() -> String:
 var chance := clampf(0.2+luck()*0.002,0.05,0.8)
 if rng.randf() < chance:
  return "fortune"
 var common := ["damage","cadence","quick_hands","vampirism","investor","fortification","composite","extended_mag","precision","iron_will","med_supply","reset","tech","steady_aim"]
 return common[rng.randi_range(0,common.size()-1)]
func luck() -> int:
 return Effects.luck(run)
func damage_multiplier() -> float:
 return Effects.damage(run)
func cadence_multiplier() -> float:
 return 1.0+0.15*int(run.cards.get("cadence",0))
func generate() -> void:
 offers.clear()
 var candidates: Array[String] = []
 for id in run.allowed:
  if id != run.weapon and Weapon.DATA.has(id):
   candidates.append(id)
 for i in range(2):
  if candidates.is_empty():
   offers.append({"kind":"empty","id":"","price":0,"sold":false})
  else:
   var index := rng.randi_range(0,candidates.size()-1)
   var id := candidates[index]
   candidates.remove_at(index)
   offers.append({"kind":"weapon","id":id,"price":80,"sold":false})
 for i in range(2):
  var id := card_pick()
  offers.append({"kind":"card","id":id,"price":int(CARDS[id][2]),"sold":false})
func reroll_cost() -> int:
 return Effects.price(run,20+15*revision)
func reroll() -> bool:
 if run.credits < reroll_cost():
  return false
 run.credits -= reroll_cost()
 revision += 1
 generate()
 return true
func buy(index: int, expected_revision: int) -> bool:
 if expected_revision != revision or index < 0 or index >= offers.size():
  return false
 var offer: Dictionary = offers[index]
 var price: int = Effects.price(run,int(offer.price))
 if offer.sold or offer.kind == "empty" or run.credits < price:
  return false
 if offer.kind == "weapon":
  if not run.buy_blueprint("%d:%d:%d" % [namespace_id,revision,index],offer.id,price):
   return false
 elif offer.kind == "card":
  if not CARDS.has(offer.id):
   return false
  run.credits -= price
  run.cards[offer.id] = int(run.cards.get(offer.id,0))+1
 else:
  return false
 offer.sold = true
 return true
func describe(index: int) -> String:
 var o: Dictionary = offers[index]
 if o.sold:
  return "SOLD"
 if o.kind == "empty":
  return "No new blueprint\nResearch in hub"
 if o.kind == "weapon":
  var s: Array = Weapon.DATA[o.id]
  return "%s\n%d damage x%d | %d RPM\n%d CR" % [s[0],s[1],s[7],s[2],Effects.price(run,int(o.price))]
 return "%s\n%s\n%d CR" % [CARDS[o.id][0],CARDS[o.id][1],Effects.price(run,int(o.price))]
