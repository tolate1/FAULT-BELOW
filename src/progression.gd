extends RefCounted
const STAGES = [
 ["compact_smg", "basic_shotgun", "light_carbine"],
 ["heavy_pistol", "stable_smg", "pump_shotgun", "light_rifle"],
 ["rapid_smg", "auto_shotgun", "machinegun", "dmr"],
 ["assault_rifle", "sniper", "heavy_machinegun", "pulse"]
]
const COSTS = [50, 90, 140, 220]
var xp: int = 0
var selected_class: String="operator"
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
