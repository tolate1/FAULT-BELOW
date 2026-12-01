extends RefCounted
# Prototype compositions; five standard enemies and one guardian per sector.
const Config=preload("res://src/run_config.gd")
const ROSTERS=[
 [["infected","runner"],["guard","infected","brute"]],
 [["shooter","drone"],["carrier","support","guard"]],
 [["phantom","mimic"],["brute","support","shooter"]]
]
const ELITES=["swift","armored","regenerating","shielded","frenzied"]
static func roster(sector: int,room: int,difficulty: String="standard") -> Array:
 if room!=1 and room!=2:
  return []
 var pool: Array=Config.ANOMALY if difficulty=="anomaly" else (Config.HIGH if difficulty=="high" else ROSTERS)
 return pool[clampi(sector-1,0,2)][room-1].duplicate()
static func elite(sector: int,room: int,index: int,seed_value: int,difficulty: String="standard") -> String:
 if difficulty=="anomaly" and (index==0 or (room==2 and index==2)):
  return ELITES[posmod(posmod(seed_value,ELITES.size())+sector+room+index,ELITES.size())]
 if difficulty=="high" and ((room==2 and index==0) or (sector>=2 and room==1 and index==1)):
  return ELITES[posmod(posmod(seed_value,ELITES.size())+sector+room+index,ELITES.size())]
 if sector==1 or room!=2 or index!=0:
  return ""
 return ELITES[posmod(seed_value+sector,ELITES.size())]
