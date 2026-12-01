extends RefCounted
const Classes=preload("res://src/classes.gd")
const Effects=preload("res://src/effects.gd")
const Run=preload("res://src/run_state.gd")
const Catalog=preload("res://src/card_catalog.gd")
static func combine(base: float,flat: float,additive: float,multipliers: Array,lower: float,upper: float) -> float:
 var value: float=(base+flat)*(1.0+additive)
 for multiplier in multipliers:
  value*=float(multiplier)
 return clampf(value,lower,upper)
static func copies(state: Run,id: String) -> int:
 return Catalog.count(state.cards,id)
static func snapshot(id: String,state: Run,active: bool=false) -> Dictionary:
 var c: Array=Classes.spec(id)
 var boost: float=1.35 if id=="operator" and active else 1.0
 return {
  "max_hp":roundi(combine(float(c[1]),25.0*copies(state,"fortification"),0.0,[maxf(0.1,1.0-0.3*copies(state,"fragility"))],1,10000)),
  "start_armor":int(c[2]),"max_armor":maxi(0,int(c[2])+30*copies(state,"composite")-20*copies(state,"dark_deal")),
  "walk":float(c[3]),"sprint":1.1 if id=="operator" else 1.0,
  "move":Effects.speed(state),"jump":1.1 if id=="phantom" else 1.0,
  "damage":Effects.damage(state),
  "cadence":combine(1.0,0.0,0.15*(copies(state,"cadence")-copies(state,"heavy_caliber")),[boost],0.1,20.0),
  "reload":combine(1.0,0.0,0.25*copies(state,"quick_hands"),[boost],0.1,20.0),
  "magazine":combine(1.0,0.0,0.25*copies(state,"extended_mag"),[],1.0,10.0),
  "spread":combine(1.0,0.0,-0.1*copies(state,"steady_aim"),[],0.1,1.0),
  "critical_chance":clampf(0.1*copies(state,"precision"),0.0,1.0),
  "critical_multiplier":2.0+0.5*copies(state,"glass_heart"),
  "technology":combine(1.0,0.0,0.25*copies(state,"tech"),[1.2 if id=="engineer" else (1.15 if id=="conductor" else 1.0),maxf(0.1,1.0-0.2*Effects.count(state,"empty_mind"))],0.1,20.0),
  "healing":combine(1.0,0.0,0.3*copies(state,"med_supply"),[1.25 if id=="medic" else 1.0,maxf(0.1,1.0-0.2*(copies(state,"glass_heart")+Effects.count(state,"placebo")))],0.1,20.0),
  "resistance":clampf((0.1 if id=="bastion" else 0.0)+0.1*copies(state,"iron_will"),0.0,0.9),
  "cooldown":clampf(1.0-0.15*copies(state,"reset"),0.15,1.0),
  "duration":combine(1.0,0.0,0.25*copies(state,"tech"),[],0.1,4.0),
  "luck":Effects.luck(state),"kill_income":1.0+0.2*copies(state,"investor")
 }
static func absorb(amount: int,shield: int,armor: int,resistance: float) -> Dictionary:
 var incoming:=maxi(0,roundi(amount*(1.0-clampf(resistance,0.0,0.9))))
 var shield_used:=mini(maxi(0,shield),incoming)
 incoming-=shield_used
 var armor_used:=mini(maxi(0,armor),ceili(incoming*0.6))
 return {"shield":shield-shield_used,"armor":armor-armor_used,"hp_loss":incoming-armor_used}
