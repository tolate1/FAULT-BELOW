extends RefCounted
const Classes=preload("res://src/classes.gd")
const Grenades=preload("res://src/grenade_catalog.gd")
const Catalog=preload("res://src/card_catalog.gd")
const Economy=preload("res://src/economy_rules.gd")
const Challenges=preload("res://src/challenges.gd")
var checkpoint: Dictionary={}
var history: Array[Dictionary]=[]
var discoveries: Dictionary={}
var challenge_progress: Dictionary={}
var challenge_claims: Array[String]=[]
func merge_challenges(counts: Dictionary) -> void:
 for id in counts:
  if Challenges.DATA.has(id):
   challenge_progress[id]=mini(int(Challenges.DATA[id][1]),int(challenge_progress.get(id,0))+int(counts[id]))
func claim_challenge(id: String, reward_xp: Callable=Callable()) -> bool:
 if not Challenges.DATA.has(id) or id in challenge_claims or int(challenge_progress.get(id,0))<int(Challenges.DATA[id][1]):
  return false
 if reward_xp.is_valid():
  reward_xp.call(int(Challenges.DATA[id][2]))
 else:
  xp+=int(Challenges.DATA[id][2])
 challenge_claims.append(id)
 return true
const STAGES = [
 ["compact_smg", "basic_shotgun", "light_carbine"],
 ["heavy_pistol", "stable_smg", "pump_shotgun", "light_rifle"],
 ["rapid_smg", "auto_shotgun", "machinegun", "dmr"],
 ["assault_rifle", "sniper", "heavy_machinegun", "pulse"]
]
const COSTS = [50, 90, 140, 220]
var xp: int = 0
var pending_xp: int = 0
var selected_class: String="operator"
var class_unlocks: Array[String]=[]
var grenade_level: int=1
var card_level: int=0
const ECONOMY_COSTS=Economy.ECONOMY_RESEARCH_COSTS
const LOCATION_COSTS=Economy.LOCATION_RESEARCH_COSTS
const LOCATION_NAMES=["Supply bundles","Bonus reward caches","Shop reroll","Extra supply cache","Assortment selection","Starting blueprint"]
var economy_level: int=0
var location_level: int=0
func research_economy() -> bool:
 if economy_level>=ECONOMY_COSTS.size() or xp<int(ECONOMY_COSTS[economy_level]):
  return false
 xp-=int(ECONOMY_COSTS[economy_level])
 economy_level+=1
 return true
func research_location() -> bool:
 if location_level>=LOCATION_COSTS.size() or xp<int(LOCATION_COSTS[location_level]):
  return false
 xp-=int(LOCATION_COSTS[location_level])
 location_level+=1
 return true
func starting_credits() -> int:
 return Economy.STARTING_CREDITS+Economy.STARTING_CREDITS_PER_ECONOMY_LEVEL*economy_level
var unlocked: Array[String] = ["p9"]
func level(stage: int) -> int:
 if stage < 0 or stage >= STAGES.size():
  return 0
 var count := 0
 for id in STAGES[stage]:
  if id in unlocked:
   count += 1
  else:
   break
 return count
func available(stage: int) -> bool:
 if stage < 0 or stage >= STAGES.size():
  return false
 return stage == 0 or level(stage - 1) == STAGES[stage - 1].size()
func purchase(stage: int) -> bool:
 if not available(stage):
  return false
 var index := level(stage)
 if index >= STAGES[stage].size() or xp < COSTS[stage]:
  return false
 var id: String = STAGES[stage][index]
 if id in unlocked:
  return false
 xp -= COSTS[stage]
 unlocked.append(id)
 return true

func class_available(id: String) -> bool:
 return Classes.available(id,Challenges.effective_classes(class_unlocks,challenge_claims))
func unlock_class(id: String) -> bool:
 if not Classes.RESEARCH.has(id) or class_available(id):
  return false
 var req: Array=Classes.RESEARCH[id]
 if xp<int(req[0]) or unlocked.size()<int(req[1]):
  return false
 xp-=int(req[0])
 class_unlocks.append(id)
 return true

func research_grenade() -> bool:
 if grenade_level>=Grenades.IDS.size() or xp<int(Grenades.COSTS[grenade_level]):
  return false
 xp-=int(Grenades.COSTS[grenade_level])
 grenade_level+=1
 return true

func card_stage_level(stage: int) -> int:
 if stage<0 or stage>=Catalog.RESEARCH.size():
  return 0
 var prior:=0
 for i in range(stage):
  prior+=Catalog.RESEARCH[i].size()
 return clampi(card_level-prior,0,Catalog.RESEARCH[stage].size())
func card_stage_available(stage: int) -> bool:
 return stage>=0 and stage<Catalog.RESEARCH.size() and (stage==0 or card_stage_level(stage-1)==Catalog.RESEARCH[stage-1].size())
func card_pool() -> Array:
 var pool: Array=Catalog.STARTER.duplicate()
 var left:=card_level
 for stage in Catalog.RESEARCH:
  for id in stage:
   if left<=0:
    return pool
   pool.append(id)
   left-=1
 return pool
func research_card(stage: int) -> bool:
 if not card_stage_available(stage):
  return false
 var index:=card_stage_level(stage)
 if index>=Catalog.RESEARCH[stage].size() or xp<int(Catalog.RESEARCH_COSTS[stage]):
  return false
 xp-=int(Catalog.RESEARCH_COSTS[stage])
 card_level+=1
 return true
