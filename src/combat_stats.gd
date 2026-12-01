extends RefCounted
const Classes=preload("res://src/classes.gd")
const Effects=preload("res://src/effects.gd")
const Run=preload("res://src/run_state.gd")
static func combine(base: float,flat: float,additive: float,multipliers: Array,lower: float,upper: float) -> float:
 var value: float=(base+flat)*(1.0+additive)
 for multiplier in multipliers:
  value*=float(multiplier)
 return clampf(value,lower,upper)
static func snapshot(id: String,state: Run,overdrive: bool=false) -> Dictionary:
 var c: Array=Classes.spec(id)
 var boost: float=1.35 if id=="operator" and overdrive else 1.0
 return {
  "max_hp":int(c[1]),"start_armor":int(c[2]),"walk":float(c[3]),
  "sprint":1.1 if id=="operator" else 1.0,
  "move":Effects.speed(state),"damage":Effects.damage(state),
  "cadence":combine(1.0,0.0,0.15*int(state.cards.get("cadence",0)),[boost],0.1,20.0),
  "reload":combine(1.0,0.0,0.25*int(state.cards.get("quick_hands",0)),[boost],0.1,20.0),
  "technology":1.2 if id=="engineer" else 1.0,
  "healing":1.25 if id=="medic" else 1.0,
  "resistance":0.0,"luck":Effects.luck(state)
 }
static func absorb(amount: int,shield: int,armor: int,resistance: float) -> Dictionary:
 var incoming:=maxi(0,roundi(amount*(1.0-clampf(resistance,0.0,0.9))))
 var shield_used:=mini(maxi(0,shield),incoming)
 incoming-=shield_used
 var armor_used:=mini(maxi(0,armor),ceili(incoming*0.6))
 return {"shield":shield-shield_used,"armor":armor-armor_used,"hp_loss":incoming-armor_used}
