extends RefCounted
## A private progress meter for one offer, never the authoritative XP balance.
## The stock purchase methods own persistence and rollback at the final tick.
var station: Node3D
var action: String = ""
var quote: Dictionary = {}
var elapsed: float = 0.0
var duration: float = 0.0
var receipt: Node3D
var receipt_progress: float = 0.0
var last_beat: int = -1

static func seconds_for(cost: int) -> float:
 return clampf(1.48+float(cost)*.0036,1.55,2.28)

static func ratio_at(t: float) -> float:
 var x:=clampf(t,0.0,1.0)
 return .20*x+.80*x*x

func begin(target: Node3D, bind: String, offer: Dictionary) -> void:
 station=target
 action=bind
 quote=offer.duplicate()
 elapsed=0.0
 duration=seconds_for(int(offer.cost))
 last_beat=-1

func ratio() -> float:
 return ratio_at(elapsed/maxf(duration,.001))

func credited() -> int:
 return mini(int(quote.get("cost",0)),floori(float(quote.get("cost",0))*ratio()))

func turns() -> float:
 var t:=clampf(elapsed/maxf(duration,.001),0.0,1.0)
 return 3.0*elapsed+3.0*elapsed*t

func pulse() -> float:
 # 3 Hz initially, up to 9 Hz. Mechanical travel only, no strobe.
 return pow(maxf(0.0,sin(TAU*turns())),2.2)

func lamp_fill() -> float:
 # The perimeter is cumulative. Mechanical press pulses stay independent;
 # neither a pulse nor the start of the receipt clears the paid prefix.
 return ratio()

func consume_beat() -> bool:
 var beat:=floori(turns())
 if beat==last_beat: return false
 last_beat=beat
 return true

func clear() -> void:
 station=null
 action=""
 quote={}
 elapsed=0.0
 duration=0.0

func clear_receipt() -> void:
 receipt=null
 receipt_progress=0.0
