extends RefCounted
const Classes=preload("res://src/classes.gd")
const Grenades=preload("res://src/grenade_catalog.gd")
const STAGES = [
 ["compact_smg", "basic_shotgun", "light_carbine"],
 ["heavy_pistol", "stable_smg", "pump_shotgun", "light_rifle"],
 ["rapid_smg", "auto_shotgun", "machinegun", "dmr"],
 ["assault_rifle", "sniper", "heavy_machinegun", "pulse"]
]
const COSTS = [50, 90, 140, 220]
var xp: int = 0
var selected_class: String="operator"
var class_unlocks: Array[String]=[]
var grenade_level: int=1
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
 return Classes.available(id,class_unlocks)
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
