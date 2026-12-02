extends RefCounted

const Stats=preload("res://src/combat_stats.gd")
const Effects=preload("res://src/effects.gd")
const Run=preload("res://src/run_state.gd")
const Catalog=preload("res://src/card_catalog.gd")

const DISPLAY := {
 "max_hp":["Max HP","%d"],
 "max_armor":["Max armor","%d"],
 "walk":["Walk speed","%.1f m/s"],
 "sprint":["Sprint multiplier","×%.2f"],
 "move":["Movement multiplier","×%.2f"],
 "jump":["Jump multiplier","×%.2f"],
 "damage":["Shot damage multiplier","×%.2f"],
 "cadence":["Fire rate multiplier","×%.2f"],
 "reload":["Reload speed multiplier","×%.2f"],
 "magazine":["Magazine multiplier","×%.2f"],
 "spread":["Base spread multiplier","×%.2f"],
 "critical_chance":["Critical chance","%.0f%%"],
 "critical_multiplier":["Critical damage","×%.2f"],
 "technology":["Technology","×%.2f"],
 "healing":["Healing multiplier","×%.2f"],
 "resistance":["Damage resistance","%.0f%%"],
 "cooldown":["Ability cooldown multiplier","×%.2f"],
 "duration":["Ability duration multiplier","×%.2f"],
 "luck":["Luck","%+d"],
 "kill_income":["Kill credit multiplier","×%.2f"],
 "grenade_capacity":["Grenade capacity","%d"],
 "jam_chance":["Jam chance","%.0f%%"],
 "shop_price":["Price for a 100 CR item","%d CR"],
 "kill_heal":["Base healing per kill","%d HP"],
 "miss_cost":["Credits per missed shot","%d CR"],
 "miss_damage":["HP lost per missed shot","%d"],
 "active_blocked":["Ability disabled",""],
 "map_hidden":["Map hidden",""],
}
const PERCENTAGES := ["critical_chance","resistance","jam_chance"]

static func values(class_id: String,state: Run,active: bool) -> Dictionary:
 var stat:=Stats.snapshot(class_id,state,active)
 stat.grenade_capacity=clampi(2+Catalog.count(state.cards,"reserve"),2,5)
 stat.jam_chance=Effects.jam_chance(state)
 stat.shop_price=Effects.price(state,100)
 stat.kill_heal=Effects.kill_heal(state)
 stat.miss_cost=2*Effects.count(state,"leaky_pocket")
 stat.miss_damage=Effects.count(state,"boomerang")
 stat.active_blocked=Effects.count(state,"faceless")>0
 stat.map_hidden=Effects.count(state,"oblivion")>0
 return stat

static func compare(trace: Dictionary,label: String,baseline: Dictionary) -> void:
 for key in DISPLAY:
  if not is_equal_approx(float(trace[key].current),float(baseline[key])):
   trace[key].sources.append({"label":label,"without":baseline[key]})

static func inspect(class_id: String,state: Run,active: bool) -> Dictionary:
 var sandbox:=Run.new()
 var current:=values(class_id,state,active)
 var base:=values(class_id,sandbox,false)
 var trace: Dictionary={}
 for key in DISPLAY:
  trace[key]={"base":base[key],"current":current[key],"sources":[]}
 sandbox.cards=state.cards.duplicate()
 sandbox.curses=state.curses.duplicate()
 if active:
  compare(trace,"Active ability",values(class_id,sandbox,false))
 var card_ids:=sandbox.cards.keys()
 card_ids.sort()
 for id in card_ids:
  var count: int=sandbox.cards[id]
  sandbox.cards.erase(id)
  compare(trace,"%s ×%d"%[Catalog.DATA[id][0],count],values(class_id,sandbox,active))
  sandbox.cards[id]=count
 for id in Effects.curse_choices(state):
  var count: int=sandbox.curses[id]
  sandbox.curses.erase(id)
  compare(trace,"%s ×%d"%[Effects.CURSES[id][0],count],values(class_id,sandbox,active))
  sandbox.curses[id]=count
 return trace

static func display_value(key: String,value: Variant) -> String:
 if value is bool:
  return "Yes" if value else "No"
 var format: String=DISPLAY[key][1]
 return format%(float(value)*100.0 if key in PERCENTAGES else value)
