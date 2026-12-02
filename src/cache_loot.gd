extends RefCounted
const Catalog=preload("res://src/card_catalog.gd")
const Effects=preload("res://src/effects.gd")
const Run=preload("res://src/run_state.gd")
const Weapon=preload("res://src/weapon.gd")
const Economy=preload("res://src/economy_rules.gd")
const KINDS=["ammo","credits","card","blueprint","trap"]
static func weights(luck: int,has_weapon: bool=true,boss: bool=false) -> Array[float]:
 var l:=clampf(luck/100.0,-0.75,2.0)
 return [Economy.CACHE_LOOT_BASE_WEIGHTS[0],Economy.CACHE_LOOT_BASE_WEIGHTS[1],Economy.CACHE_LOOT_BASE_WEIGHTS[2]*maxf(0.1,1.0+l),Economy.CACHE_LOOT_BASE_WEIGHTS[3]*maxf(0.1,1.0+l)*(Economy.CACHE_BLUEPRINT_BOSS_MULTIPLIER if boss else 1.0) if has_weapon else 0.0,0.0 if boss else Economy.CACHE_LOOT_BASE_WEIGHTS[4]*maxf(0.1,1.0-l)]
static func generate(state: Run,seed_value: int,boss: bool=false) -> Dictionary:
 var rng:=RandomNumberGenerator.new()
 rng.seed=seed_value
 var guns: Array[String]=[]
 for id in state.allowed:
  if id!=state.weapon and Weapon.DATA.has(id):
   guns.append(id)
 var w:=weights(Effects.luck(state),not guns.is_empty(),boss)
 var total:=0.0
 for n in w:
  total+=n
 var draw:=rng.randf()*total
 var kind: String="ammo"
 for i in range(w.size()):
  draw-=w[i]
  if draw<0:
   kind=KINDS[i]
   break
 var card:=Catalog.pick(rng,state.cards,Effects.luck(state),0,4,[],state.allowed_cards)
 var gun: String="" if guns.is_empty() else guns[rng.randi_range(0,guns.size()-1)]
 # Identity and visibility are fixed on spawn; no draws in claim.
 return {"reward":kind,"card_id":card,"blueprint_id":gun,"hidden":not boss and rng.randf()<Economy.CACHE_HIDDEN_CHANCE and Catalog.count(state.cards,"magnifier")==0,"boss":boss}
