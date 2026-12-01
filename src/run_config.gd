extends RefCounted
const IDS=["standard","high","anomaly"]
const NAMES=["Standard","High","Anomalous"]
const DETAILS=["Standard threat composition and rewards.","Stronger mixed enemy groups, extra elites, shorter boss recovery. +25% XP.","Elite-heavy groups, starting curse and more frequent boss patterns. +50% XP."]
const HIGH=[
 [["runner","guard"],["guard","shooter","brute"]],
 [["shooter","support"],["carrier","support","brute"]],
 [["phantom","mimic"],["carrier","brute","shooter"]]
]
const ANOMALY=[
 [["guard","brute"],["carrier","support","brute"]],
 [["phantom","shooter"],["carrier","support","brute"]],
 [["phantom","brute"],["phantom","brute","support"]]
]
static func valid(id: Variant) -> bool:
 return typeof(id)==TYPE_STRING and id in IDS
static func name_for(id: String) -> String:
 return NAMES[IDS.find(id)] if valid(id) else "Unknown"
static func parse_seed(value: String) -> int:
 var clean:=value.strip_edges()
 if clean.is_empty(): return -1
 if clean.length()>10: return -2
 for ch in clean:
  if ch not in "0123456789": return -2
 var seed_value:=clean.to_int()
 return seed_value if seed_value>=0 and seed_value<=4294967295 else -2
static func xp(sectors: int,won: bool,id: String) -> int:
 var multiplier: float=1.5 if id=="anomaly" else (1.25 if id=="high" else 1.0)
 return roundi((25*clampi(sectors,0,3)+(150 if won else 0))*multiplier)
static func starting_curse(seed_value: int) -> String:
 return ["mirror","burden","inflation","weakness"][posmod(seed_value,4)]
static func pattern_scale(id: String) -> float:
 return 0.7 if id=="anomaly" else (0.85 if id=="high" else 1.0)
