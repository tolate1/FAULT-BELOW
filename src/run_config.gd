extends RefCounted
const IDS=["standard","high","anomaly"]
const NAMES=["Standard","High","Anomalous"]
const DETAILS=["Standard threat composition and rewards.","Stronger mixed enemy groups, extra elites, shorter boss recovery. +25% XP.","Elite-heavy groups, starting curse and more frequent boss patterns. +50% XP."]
const EXPEDITION="expedition"
const ENDLESS="endless"
const MODES=[EXPEDITION,ENDLESS]
const MODE_NAMES=["Expedition","Endless descent"]
const MODE_DETAILS=["Clear three sectors and evacuate.","Descend through repeating biomes with rising threat. Extract after a cleared floor to bank XP."]
const MAX_ENDLESS_DEPTH:=4096
const ENDLESS_BASE_XP_CAP:=300
const MAX_ENDLESS_XP:=450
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
static func valid_mode(value: Variant) -> bool:
 return value is String and value in MODES

static func mode_name(mode: String) -> String:
 return MODE_NAMES[MODES.find(mode)] if valid_mode(mode) else "Unknown"

static func max_depth(mode: String) -> int:
 return MAX_ENDLESS_DEPTH if mode==ENDLESS else 3

static func biome(depth: int) -> int:
 return posmod(depth-1,3)+1

static func floor_seed(seed_value: int,depth: int) -> int:
 return seed_value+(depth-1)*100003

static func threat_counts(mode: String,depth: int) -> Dictionary:
 return {1:2+int(mode==ENDLESS and depth>=4),2:3+int(mode==ENDLESS and depth>=7),3:1}

static func health_scale(mode: String,depth: int) -> float:
 return 1.0+0.07*clampi(depth-1,0,20) if mode==ENDLESS else 1.0

static func strike_scale(mode: String,depth: int) -> float:
 return 1.0+0.03*clampi(depth-1,0,20) if mode==ENDLESS else 1.0

static func endless_xp(completed: int,reason: String,difficulty: String) -> int:
 if reason=="abandoned":
  return 0
 var rate:=20 if reason=="extracted" else 10
 var multiplier:=1.5 if difficulty=="anomaly" else (1.25 if difficulty=="high" else 1.0)
 return roundi(mini(clampi(completed,0,MAX_ENDLESS_DEPTH)*rate,ENDLESS_BASE_XP_CAP)*multiplier)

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
