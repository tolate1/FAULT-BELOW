extends RefCounted
const Catalog=preload("res://src/card_catalog.gd")
# Per-shot bounded proc budget. No secondary event can re-enter hit processing.
const MAX_PROCS:=8
var rng:=RandomNumberGenerator.new()
var serial:int=0
var budget:int=0
func _init(seed_value: int=0) -> void:
 rng.seed=seed_value
func begin_shot() -> void:
 serial+=1
 budget=MAX_PROCS
func roll(cards: Dictionary,id: String,chance: float) -> bool:
 var n:=Catalog.count(cards,id)
 if n<=0 or budget<=0 or rng.randf()>=minf(1.0,chance*n):
  return false
 budget-=1
 return true
func hit_effects(cards: Dictionary,was_slow: bool,base_damage: int,technology: float) -> Dictionary:
 var fire:=roll(cards,"fire_rounds",0.2)
 var cold:=roll(cards,"cryo_rounds",0.2)
 var chain:=roll(cards,"conduction",0.15)
 return {"fire":fire,"cold":cold,"chain":chain,"burn":maxi(1,roundi(6*technology)),
 "thermal":roundi(base_damage*0.25*Catalog.count(cards,"thermal_shock")*technology) if fire and was_slow else 0,
 "chain_damage":maxi(1,roundi(base_damage*0.35*technology)) if chain else 0}
