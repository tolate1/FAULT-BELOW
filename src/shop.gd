extends RefCounted
const Run = preload("res://src/run_state.gd")
const Weapon = preload("res://src/weapon.gd")
const Effects = preload("res://src/effects.gd")
const Catalog=preload("res://src/card_catalog.gd")
const CARDS=Catalog.DATA
var run: Run
var rng := RandomNumberGenerator.new()
var offers: Array[Dictionary] = []
var revision: int = 0
var namespace_id: int=1
const CATEGORIES=["Balanced","Weapons","Cards"]
var category: int=0
func next_category() -> bool:
 if run.location_level<5:
  return false
 category=posmod(category+1,CATEGORIES.size())
 return true
func _init(state: Run, seed_value: int, shop_namespace: int=1) -> void:
 run = state
 namespace_id=shop_namespace
 rng.seed = seed_value
 generate()
func card_pick(exclude: Array=[]) -> String:
 return Catalog.pick(rng,run.cards,luck(),0,4,exclude,run.allowed_cards)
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
 var weapon_slots:=4 if category==1 else (0 if category==2 else 2)
 for i in range(weapon_slots):
  if candidates.is_empty():
   offers.append({"kind":"empty","id":"","price":0,"sold":false})
  else:
   var index := rng.randi_range(0,candidates.size()-1)
   var id := candidates[index]
   candidates.remove_at(index)
   offers.append({"kind":"weapon","id":id,"price":80,"sold":false})
 var used: Array=[]
 for i in range(4-weapon_slots):
  var id:=card_pick(used)
  if id.is_empty():
   offers.append({"kind":"empty","id":"","price":0,"sold":false})
  else:
   used.append(id)
   offers.append({"kind":"card","id":id,"price":int(CARDS[id][2]),"sold":false})
 if run.location_level>=1:
  offers.append({"kind":"bundle","id":"supply_bundle","price":45,"sold":false})
func reroll_cost() -> int:
 return Effects.price(run,20+15*revision)
func reroll() -> bool:
 if run.location_level<3 or run.credits < reroll_cost():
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
  if not run.grant_card(offer.id):
   return false
  run.credits -= price
 elif offer.kind=="bundle" and run.location_level>=1:
  run.credits-=price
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
 if o.kind=="bundle":
  return "Supply bundle\n+20 HP / +24 reserve ammo\n%d CR"%Effects.price(run,int(o.price))
 return "%s\n%d CR%s" % [Catalog.describe(o.id),Effects.price(run,int(o.price))," / MAX COPIES" if not Catalog.can_add(run.cards,o.id) else ""]
