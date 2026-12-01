extends RefCounted
# Prototype compositions; five standard enemies and one guardian per sector.
const ROSTERS=[
 [["infected","runner"],["guard","infected","brute"]],
 [["shooter","drone"],["carrier","support","guard"]],
 [["phantom","mimic"],["brute","support","shooter"]]
]
const ELITES=["swift","armored","regenerating","shielded","frenzied"]
static func roster(sector: int,room: int) -> Array:
 if room!=1 and room!=2:
  return []
 return ROSTERS[clampi(sector-1,0,2)][room-1].duplicate()
static func elite(sector: int,room: int,index: int,seed_value: int) -> String:
 if sector==1 or room!=2 or index!=0:
  return ""
 return ELITES[posmod(seed_value+sector,ELITES.size())]
