extends RefCounted
# name, damage per ray, RPM, magazine, reserve, reload, automatic, pellets, spread
const DATA = {
 "p9": ["P9",24,300,12,72,1.3,false,1,0.0],
 "compact_smg": ["Compact SMG",15,850,32,128,1.7,true,1,0.008],
 "basic_shotgun": ["Basic shotgun",12,90,6,30,2.1,false,8,0.085],
 "light_carbine": ["Light carbine",28,600,25,100,1.8,true,1,0.005],
 "heavy_pistol": ["Heavy pistol",52,150,7,42,1.6,false,1,0.003],
 "stable_smg": ["Stable SMG",18,720,30,120,1.6,true,1,0.004],
 "pump_shotgun": ["Pump shotgun",14,85,8,32,2.5,false,8,0.075],
 "light_rifle": ["Light rifle",32,500,24,96,1.9,true,1,0.005],
 "rapid_smg": ["Rapid SMG",13,1050,40,160,1.9,true,1,0.012],
 "auto_shotgun": ["Auto shotgun",9,230,10,40,2.6,true,7,0.09],
 "machinegun": ["Machinegun",25,750,75,225,3.8,true,1,0.014],
 "dmr": ["DMR",65,180,10,50,2.0,false,1,0.001],
 "assault_rifle": ["Assault rifle",32,600,30,120,2.0,true,1,0.006],
 "sniper": ["Sniper rifle",120,50,5,25,2.8,false,1,0.0],
 "heavy_machinegun": ["Heavy MG",38,540,60,180,4.0,true,1,0.018],
 "pulse": ["Pulse rifle",85,100,8,40,2.3,false,1,0.002]
}
const CAPACITY := 12
var id: String = "p9"
var magazine: int = CAPACITY
var reserve: int = 72
var cooldown: float = 0.0
var reload_left: float = 0.0
var cadence_multiplier: float = 1.0
var reload_multiplier: float=1.0
var capacity_multiplier: float=1.0
func spec() -> Array:
 return DATA[id]
func capacity() -> int:
 return maxi(1,roundi(float(spec()[3])*capacity_multiplier))
func set_capacity_multiplier(value: float) -> void:
 capacity_multiplier=clampf(value,1.0,10.0)
 if magazine>capacity():
  reserve+=magazine-capacity()
  magazine=capacity()
func equip(next: String) -> bool:
 if not DATA.has(next) or next == id:
  return false
 id = next
 magazine = capacity()
 reserve = int(spec()[4])
 reload_left = 0.0
 # Weapon replacement never shortens an existing fire lock.
 cooldown = maxf(cooldown,0.35)
 return true
func tick(delta: float) -> void:
 cooldown = maxf(0.0,cooldown-delta)
 if reload_left > 0.0:
  reload_left = maxf(0.0,reload_left-delta)
  if reload_left == 0.0:
   var amount := mini(capacity()-magazine,reserve)
   magazine += amount
   reserve -= amount
func reload() -> bool:
 if magazine >= capacity() or reserve <= 0 or reload_left > 0.0:
  return false
 reload_left = float(spec()[5])/maxf(0.1,reload_multiplier)
 return true
func fire() -> bool:
 if cooldown > 0.0 or reload_left > 0.0 or magazine <= 0:
  return false
 magazine -= 1
 cooldown = 60.0 / float(spec()[2]) / maxf(0.1,cadence_multiplier)
 return true
