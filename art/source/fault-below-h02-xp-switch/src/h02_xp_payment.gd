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

const HOLD_SECONDS:=6.86
# Samples from the 2000 XP reference, normalized so the authored prices
# and actual saved debit remain unchanged.
const CURVE=[
 Vector2(0,0),Vector2(.40,0),Vector2(.45,.0005),Vector2(.56,.001),
 Vector2(.681,.0055),Vector2(.732,.0175),Vector2(.768,.026),Vector2(.797,.0395),
 Vector2(.826,.058),Vector2(.856,.0955),Vector2(.885,.1545),Vector2(.914,.253),
 Vector2(.943,.401),Vector2(.972,.639),Vector2(.993,.981),Vector2(1,1)]
const LATCH:=.645

static func seconds_for(_cost: int) -> float:
 return HOLD_SECONDS

static func ratio_at(t: float) -> float:
 var x:=clampf(t,0.0,1.0)
 for i in range(1,CURVE.size()):
  var upper:Vector2=CURVE[i]
  var lower:Vector2=CURVE[i-1]
  if x<=upper.x:
   return lerpf(lower.y,upper.y,inverse_lerp(lower.x,upper.x,x))
 return 1.0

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

const START_HZ:=.64
const READY_HZ:=1.62
const FAST_HZ:=2.08
const END_HZ:=5.65

func press_rate() -> float:
 var ready:=duration*LATCH
 if elapsed<ready:
  return lerpf(START_HZ,READY_HZ,clampf(elapsed/maxf(ready,.001),0,1))
 return lerpf(FAST_HZ,END_HZ,clampf((elapsed-ready)/maxf(duration-ready,.001),0,1))

func turns() -> float:
 # Integrate the mechanical speed; the cap must not jump in phase when
 # the last illuminated rib latches, even though its drive speeds up.
 var ready:=duration*LATCH
 var first:=minf(elapsed,ready)
 var after:=clampf(elapsed-ready,0.0,maxf(0.0,duration-ready))
 return START_HZ*first+.5*(READY_HZ-START_HZ)*first*first/maxf(ready,.001)+FAST_HZ*after+.5*(END_HZ-FAST_HZ)*after*after/maxf(duration-ready,.001)

func pulse() -> float:
 var phase:=fposmod(turns(),1.0)
 if phase<.19: return smoothstep(0.0,.19,phase)
 if phase<.29: return 1.0
 # The spring opens smoothly and stays at rest between strikes.
 return 1.0-smoothstep(.29,.70,phase)

func lamp_fill() -> float:
 # The channel starts pipelining before the XP meter reacts. Several fast
 # sweeps resolve into a solid outline during the numerical countdown.
 var t:=clampf(elapsed/maxf(duration,.001),0.0,1.0)
 if t>=LATCH: return 1.0
 var cycles:=.61*elapsed+.072*elapsed*elapsed
 return clampf((fposmod(cycles,1.0)+.025)/.965,0,1)

func consume_beat() -> bool:
 var beat:=floori(turns()-.19)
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
