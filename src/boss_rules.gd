extends RefCounted
const NAMES=["WARDEN","COLONY","NULL SUBJECT"]
const OBJECTIVES=[3,2,2]
const DESCRIPTIONS=[
 "Destroy two power generators and their drone escort. In phase 3 the exposed core takes extra damage.",
 "Eliminate the brood, then move out of marked growth zones before they erupt.",
 "Break two spatial anchors. Watch the marked destination and dodge the anomaly fields."
]
var style: int
var max_hp: int
var phase: int=1
var objectives: int=0
var completed: Dictionary={}
func _init(kind: int,health: int) -> void:
 style=clampi(kind,1,3)
 max_hp=maxi(10,health)
func threshold(percent: float) -> int:
 return ceili(max_hp*percent)
func limit_damage(hp: int,amount: int) -> int:
 if amount<=0 or objectives>0: return 0
 if phase==1: return mini(amount,maxi(0,hp-threshold(0.7)))
 if phase==2: return mini(amount,maxi(0,hp-threshold(0.35)))
 return mini(hp,roundi(amount*1.2) if style==1 else amount)
func advance(hp: int) -> bool:
 if phase==1 and hp<=threshold(0.7):
  phase=2
  objectives=OBJECTIVES[style-1]
  return true
 if phase==2 and objectives==0 and hp<=threshold(0.35):
  phase=3
  return true
 return false
func complete_objective(index: int) -> bool:
 if phase!=2 or objectives<=0 or index<0 or index>=OBJECTIVES[style-1] or completed.has(index):
  return false
 completed[index]=true
 objectives-=1
 return true
func instructions() -> String:
 if objectives>0:
  return ["Destroy generators and drone","Eliminate summoned brood","Destroy spatial anchors"][style-1]+" (%d remaining)"%objectives
 return ["Core exposed / deal extra damage","Evade marked growth","Evade anomaly fields"][style-1] if phase==3 else "Attack the guardian"
