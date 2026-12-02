extends RefCounted
const Run = preload("res://src/run_state.gd")
const Economy=preload("res://src/economy_rules.gd")
const Weapon = preload("res://src/weapon.gd")
const Effects = preload("res://src/effects.gd")
const Catalog=preload("res://src/card_catalog.gd")
const CARDS=Catalog.DATA
const Devices=preload("res://src/device_catalog.gd")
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
   offers.append({"kind":"weapon","id":id,"price":Economy.SHOP_BLUEPRINT_CREDITS,"sold":false})
 var used: Array=[]
 for i in range(4-weapon_slots):
  var id:=card_pick(used)
  if id.is_empty():
   offers.append({"kind":"empty","id":"","price":0,"sold":false})
  else:
   used.append(id)
   offers.append({"kind":"card","id":id,"price":int(CARDS[id][2]),"sold":false})
 if run.location_level>=1:
  offers.append({"kind":"bundle","id":"supply_bundle","price":Economy.SHOP_SUPPLY_BUNDLE_CREDITS,"sold":false})
 var mystery:=card_pick(used)
 offers.append({"kind":"mystery" if not mystery.is_empty() else "empty","id":mystery,"price":Economy.SHOP_MYSTERY_CREDITS,"sold":false,"revealed":Catalog.count(run.cards,"magnifier")>0})
 var device_id: String=Devices.offer_id(run.portable_tier,namespace_id,revision) if run.portable_unlocked else "portable_turret"
 offers.append({"kind":"device" if run.portable_unlocked else "empty","id":device_id,"price":int(Devices.spec(device_id)[1]),"sold":false})
 offers.append({"kind":"medical","id":"medical_kit","price":Economy.SHOP_MEDICAL_CREDITS,"sold":false})
func reveal_information() -> void:
 if Catalog.count(run.cards,"magnifier")<=0:
  return
 for offer in offers:
  if offer.kind=="mystery":
   offer["revealed"]=true
func reroll_cost() -> int:
 return Effects.price(run,Economy.reroll_base_cost(revision,Catalog.count(run.cards,"reroll_coupon")))
func reroll(expected_revision: int=-1, expected_price: int=-1) -> bool:
 var price:=reroll_cost()
 # Scene interactions pass the confirmed quote. Internal immediate callers use live terms.
 if (expected_revision!=-1 or expected_price!=-1) and (expected_revision!=revision or expected_price!=price):
  return false
 if run.location_level<3 or run.credits<price:
  return false
 run.credits -= price
 revision += 1
 generate()
 run.events.publish("reroll",{"shop":namespace_id,"revision":revision,"price":price})
 return true
func buy(index: int, expected_revision: int,resources: Dictionary={}) -> bool:
 if expected_revision != revision or index < 0 or index >= offers.size():
  return false
 var offer: Dictionary = offers[index]
 var price: int = Effects.price(run,int(offer.price))
 if offer.sold or offer.kind == "empty" or run.credits < price:
  return false
 if offer.kind == "weapon":
  if not run.buy_blueprint("%d:%d:%d" % [namespace_id,revision,index],offer.id,price):
   return false
 elif offer.kind in ["card","mystery"]:
  if not run.grant_card(offer.id):
   return false
  run.credits -= price
 elif offer.kind=="bundle" and run.location_level>=1:
  run.credits-=price
 elif offer.kind=="device":
  if not run.portable_unlocked or run.portable_charges>=1 or not Devices.allowed(offer.id,run.portable_tier) or offer.price!=int(Devices.spec(offer.id)[1]):
   return false
  run.portable_id=offer.id
  run.portable_charges+=1
  run.credits-=price
 elif offer.kind=="medical":
  if int(resources.get("hp",0))>=int(resources.get("max_hp",0)):
   return false
  run.credits-=price
 else:
  return false
 offer.sold = true
 run.events.publish("purchase",{"shop":namespace_id,"revision":revision,"index":index,"kind":offer.kind,"id":offer.id,"price":price})
 return true
func describe(index: int) -> String:
 var o: Dictionary = offers[index]
 if o.sold:
  return "SOLD"
 if o.kind == "empty":
  return "LOCKED / EMPTY\nResearch in hub"
 if o.kind == "weapon":
  var s: Array = Weapon.DATA[o.id]
  var current: Array=Weapon.DATA[run.weapon]
  return "%s — %d CR\nDMG %d x%d → %d x%d | RPM %d → %d\nMAG %d → %d | replaces %s"%[s[0],Effects.price(run,int(o.price)),current[1],current[7],s[1],s[7],current[2],s[2],current[3],s[3],current[0]]
 if o.kind=="mystery":
  if o.get("revealed",false):
   return Catalog.describe(o.id)+"\n%d CR / REVEALED"%Effects.price(run,int(o.price))
  return "UNKNOWN CARD — %d CR\nOne researched card, identity revealed after purchase"%Effects.price(run,int(o.price))
 if o.kind=="device":
  var d: Array=Devices.spec(o.id)
  return "%s — %d CR\nJ / %.0f seconds / %s%s"%[d[0],Effects.price(run,int(o.price)),d[2],Devices.description(o.id)," / INVENTORY FULL" if run.portable_charges>=1 else ""]
 if o.kind=="medical":
  return "Medical kit — %d CR\nRestores %d HP (before modifiers)"%[Effects.price(run,int(o.price)),Economy.HEAL_AMOUNT]
 if o.kind=="bundle":
  return "Supply bundle\n+%d HP / +%d reserve ammo\n%d CR"%[Economy.BUNDLE_HEAL_AMOUNT,Economy.BUNDLE_AMMO_AMOUNT,Effects.price(run,int(o.price))]
 return "%s\n%d CR%s" % [Catalog.describe(o.id),Effects.price(run,int(o.price))," / MAX COPIES" if not Catalog.can_add(run.cards,o.id) else ""]
