extends RefCounted
const Run=preload("res://src/run_state.gd")
const Economy=preload("res://src/economy_rules.gd")
const Catalog=preload("res://src/card_catalog.gd")
const Effects=preload("res://src/effects.gd")
const Choice=preload("res://src/card_choice.gd")
const Weapon=preload("res://src/weapon.gd")
const IDS=["analyze","recycle","duplicate","transform","medical","armory","altar","ammo","armor","grenades"]
const NAMES=["Analyzer","Recycler","Duplicator","Transformer","Medical station","Blueprint exchange","Risk altar","Ammo counter","Armor counter","Grenade counter"]
const BASE=[Economy.ANALYZER_CREDITS,Economy.RECYCLER_CREDITS,Economy.DUPLICATOR_CREDITS,Economy.TRANSFORMER_CREDITS,Economy.HEAL_CREDITS,Economy.ARMORY_CREDITS,Economy.ALTAR_CREDITS,Economy.AMMO_RESTOCK_CREDITS,Economy.ARMOR_CREDITS,Economy.GRENADE_CREDITS]
var run: Run
var choice: Choice
var used: Dictionary={}
var selected: Dictionary={}
var transform_seed: int
var blueprint: String=""
var altar_card: String=""
var altar_curse: String=""
func _init(state: Run,group: Choice,seed_value: int) -> void:
 run=state
 choice=group
 transform_seed=seed_value+301
 var rng:=RandomNumberGenerator.new()
 rng.seed=seed_value
 var guns: Array[String]=[]
 for id in run.allowed:
  if id!=run.weapon and Weapon.DATA.has(id):
   guns.append(id)
 if not guns.is_empty():
  blueprint=guns[rng.randi_range(0,guns.size()-1)]
 var risks: Array[String]=[]
 for id in ["heavy_caliber","fragility","glass_heart","dark_deal"]:
  if id in run.allowed_cards and Catalog.can_add(run.cards,id):
   risks.append(id)
 if not risks.is_empty():
  altar_card=risks[rng.randi_range(0,risks.size()-1)]
 var curses: Array[String]=[]
 for id in Effects.CURSE_IDS:
  if Effects.count(run,id)<20:
   curses.append(id)
 if not curses.is_empty():
  altar_curse=curses[rng.randi_range(0,curses.size()-1)]
func cost(id: String) -> int:
 return Effects.price(run,int(BASE[IDS.find(id)])) if id in IDS else 0
func eligible(id: String) -> Array[String]:
 var result: Array[String]=[]
 for card in Catalog.DATA:
  if Catalog.count(run.cards,card)<=0:
   continue
  if id=="duplicate" and (not card in run.allowed_cards or not Catalog.can_add(run.cards,card)):
   continue
  if id=="transform" and replacement(card).is_empty():
   continue
  result.append(card)
 return result
func selection(id: String) -> String:
 var pool:=eligible(id)
 if pool.is_empty():
  return ""
 return pool[posmod(int(selected.get(id,0)),pool.size())]
func cycle(id: String) -> void:
 selected[id]=int(selected.get(id,0))+1
func replacement(card: String) -> String:
 if not Catalog.DATA.has(card):
  return ""
 var rng:=RandomNumberGenerator.new()
 rng.seed=transform_seed+card.hash()
 var tier:=int(Catalog.DATA[card][3])
 return Catalog.pick(rng,run.cards,Effects.luck(run),tier,tier,[card],run.allowed_cards)
func remove_copy(card: String) -> void:
 var n:=Catalog.count(run.cards,card)
 if n<=1:
  run.cards.erase(card)
 else:
  run.cards[card]=n-1
func describe(id: String,hp: int,max_hp: int,armor: int,max_armor: int,charges: int,capacity: int) -> String:
 if used.has(id):
  return "Service used this sector"
 var price:=cost(id)
 match id:
  "analyze":
   if choice.resolved or not choice.offers[2].hidden:
    return "No hidden card to analyze"
   return "E: Reveal hidden card and curse — %d CR"%price
  "recycle","duplicate","transform":
   var card:=selection(id)
   if card.is_empty():
    return "No eligible owned card"
   var title:=str(Catalog.DATA[card][0])
   if id=="recycle":
    return "T: Select | E: Recycle %s for %d CR"%[title,floori(float(Catalog.DATA[card][2])*Economy.RECYCLE_REFUND_FACTOR)]
   if id=="duplicate":
    return "T: Select | E: Duplicate %s — %d CR"%[title,price]
   return "T: Select | E: %s to %s — %d CR"%[title,Catalog.DATA[replacement(card)][0],price]
  "medical":
   return "Full health" if hp>=max_hp else "E: Restore up to %d HP — %d CR"%[Economy.HEAL_AMOUNT,price]
  "armory":
   if blueprint.is_empty() or blueprint==run.weapon:
    return "No alternate researched blueprint"
   return "E: Replace current weapon with %s — %d CR"%[Weapon.DATA[blueprint][0],price]
  "altar":
   if altar_card.is_empty() or altar_curse.is_empty() or not Catalog.can_add(run.cards,altar_card) or Effects.count(run,altar_curse)>=20:
    return "No eligible bargain"
   return "E: %s + %s curse — %d CR\n%s\n%s"%[Catalog.DATA[altar_card][0],Effects.CURSES[altar_curse][0],price,Catalog.DATA[altar_card][1],Effects.curse_description(altar_curse)]
  "ammo": return "E: +%d reserve ammunition — %d CR"%[Economy.AMMO_RESTOCK_AMOUNT,price]
  "armor": return "Armor full" if armor>=max_armor else "E: Restore up to %d armor — %d CR"%[Economy.ARMOR_AMOUNT,price]
  "grenades": return "Grenades full" if charges>=capacity else "E: +%d grenade — %d CR"%[Economy.GRENADE_AMOUNT,price]
 return "Unavailable"
func transact(id: String,hp: int,max_hp: int,armor: int,max_armor: int,charges: int,capacity: int) -> Dictionary:
 if not id in IDS or used.has(id):
  return {}
 var price:=cost(id)
 if run.credits<price:
  return {}
 var result: Dictionary={"text":NAMES[IDS.find(id)]+" complete"}
 match id:
  "analyze":
   if choice.resolved or not choice.offers[2].hidden:
    return {}
   choice.offers[2].hidden=false
  "recycle","duplicate","transform":
   var card:=selection(id)
   if card.is_empty():
    return {}
   if id=="recycle":
    remove_copy(card)
    run.credits+=floori(float(Catalog.DATA[card][2])*Economy.RECYCLE_REFUND_FACTOR)
   elif id=="duplicate":
    if not run.grant_card(card):
     return {}
   else:
    var next:=replacement(card)
    if next.is_empty() or not run.grant_card(next):
     return {}
    remove_copy(card)
  "medical":
   if hp>=max_hp:
    return {}
   result["heal"]=Economy.HEAL_AMOUNT
  "armory":
   if not run.buy_blueprint("service:armory:"+str(transform_seed),blueprint,price):
    return {}
   price=0
   result["weapon"]=true
  "altar":
   if altar_card.is_empty() or altar_curse.is_empty() or Effects.count(run,altar_curse)>=20 or not run.grant_card(altar_card):
    return {}
   Effects.add_curse(run,altar_curse)
  "ammo":
   result["ammo"]=Economy.AMMO_RESTOCK_AMOUNT
  "armor":
   if armor>=max_armor:
    return {}
   result["armor"]=Economy.ARMOR_AMOUNT
  "grenades":
   if charges>=capacity:
    return {}
   result["grenades"]=Economy.GRENADE_AMOUNT
 run.credits-=price
 used[id]=true
 return result
