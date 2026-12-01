extends RefCounted
# Name, cost, base lifetime, effect interval, radius, effect magnitude, HUD name.
const IDS=["portable_turret","portable_scanner","portable_medic","portable_barrier","portable_emp"]
const UNLOCK_LEVELS=[3,5,6,7,8]
const BARRIER_SIZE=Vector3(2.2,1.8,0.26)
const BARRIER_DISTANCE=1.8
const BARRIER_WALL_MARGIN=2.4
const DATA={
 "portable_turret":["Portable turret",70,10.0,0.45,9.0,9.0,"TURRET"],
 "portable_scanner":["Field scanner",55,10.0,1.0,10.0,2.5,"SCAN"],
 "portable_medic":["Medical beacon",65,12.0,1.5,3.5,5.0,"MED"],
 "portable_barrier":["Field barrier",80,9.0,0.0,0.0,0.0,"WALL"],
 "portable_emp":["Experimental EMP relay",90,8.0,2.0,6.0,14.0,"EMP"]
}
static func tier_for(grenade_level: int) -> int:
 var count:=0
 for level in UNLOCK_LEVELS:
  if grenade_level>=level: count+=1
 return maxi(1,count)
static func allowed(id: String,tier: int) -> bool:
 return id in IDS.slice(0,clampi(tier,1,IDS.size()))
static func offer_id(tier: int,shop_namespace: int,revision: int) -> String:
 return IDS[posmod(shop_namespace-1+revision,clampi(tier,1,IDS.size()))]
static func spec(id: String) -> Array:
 return DATA.get(id,DATA["portable_turret"])
static func description(id: String) -> String:
 match id:
  "portable_scanner": return "Reveal nearby hostiles in this room"
  "portable_medic": return "Heal while within 3.5 m in this room"
  "portable_barrier": return "Physical cover in combat arenas; blocks both sides"
  "portable_emp": return "Repeated line-of-sight damage and brief stun"
 return "Automatic line-of-sight fire"
