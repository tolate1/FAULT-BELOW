extends RefCounted
const Catalog=preload("res://src/card_catalog.gd")
const Events=preload("res://src/run_events.gd")
const Challenges=preload("res://src/challenges.gd")
var events: Events=Events.new()
var challenges: Challenges=Challenges.new()
const Metrics=preload("res://src/run_metrics.gd")
var metrics: Metrics=Metrics.new()
const Discoveries=preload("res://src/discoveries.gd")
var discoveries: Discoveries=Discoveries.new()
func _init() -> void:
 events.delivered.connect(challenges.observe)
 events.delivered.connect(metrics.observe)
 events.delivered.connect(discoveries.observe)
var credits: int = 0
var reward_sink: Callable
var loot_sink: Callable
var reward_origin:=Vector3.INF
func grant_credits(amount: int,origin: Vector3=Vector3.INF) -> void:
 if amount<=0:
  return
 if reward_sink.is_valid():
  reward_sink.call(amount,origin if origin.is_finite() else reward_origin)
 else:
  credits+=amount
func grant_loot_card(id: String, fallback: int) -> bool:
 if not id in allowed_cards or not Catalog.can_add(cards,id):
  return false
 if loot_sink.is_valid():
  loot_sink.call("card",fallback,id,"",reward_origin)
  return true
 return grant_card(id)

func grant_loot_blueprint(token: String,id: String,fallback: int) -> bool:
 if id==weapon or not id in allowed or sold.has(token):
  return false
 if loot_sink.is_valid():
  loot_sink.call("blueprint",fallback,id,token,reward_origin)
  return true
 return buy_blueprint(token,id,0)
var weapon: String = "p9"
var allowed: Array[String] = ["p9"]
var sold: Dictionary = {}
var cards: Dictionary = {}
var allowed_cards: Array=Catalog.STARTER.duplicate()
func grant_card(id: String) -> bool:
 if not id in allowed_cards or not Catalog.add(cards,id):
  return false
 events.publish("card_added",{"id":id,"copies":cards[id]})
 return true
var curses: Dictionary = {}
var second_wind_used: bool=false
var location_level: int=0
var starter_claimed: bool=false
var portable_unlocked: bool=false
var portable_charges: int=0
var portable_tier: int=1
var portable_id: String="portable_turret"
func claim_starter(id: String) -> bool:
 if location_level<6 or starter_claimed or id==weapon or not id in allowed:
  return false
 starter_claimed=true
 weapon=id
 events.publish("weapon_equipped",{"weapon":id})
 return true
func buy_blueprint(offer_id: String, id: String, price: int) -> bool:
 if offer_id.is_empty() or price < 0 or credits < price or sold.has(offer_id) or id == weapon or not id in allowed:
  return false
 credits -= price
 sold[offer_id] = true
 weapon = id
 events.publish("weapon_equipped",{"weapon":id})
 return true
func remove_curse(id: String, price: int) -> bool:
 if price < 0 or credits < price or not curses.has(id):
  return false
 if id != "lock" and int(curses.get("lock", 0)) > 0:
  return false
 var count := int(curses[id])
 if count <= 0:
  return false
 credits -= price
 if count == 1:
  curses.erase(id)
 else:
  curses[id] = count - 1
 events.publish("curse_removed",{"id":id,"price":price})
 return true
