extends RefCounted
const IDS=["frag","flash","smoke","fire","scan","cryo","emp","gravity"]
const COSTS=[0,50,65,80,95,110,125,140]
const DATA={
 "frag":["FRAG","Blast damage",4.0,Color(0.72,0.52,0.18)],
 "flash":["FLASH","Interrupt and stun visible foes",5.0,Color(0.92,0.90,0.72)],
 "smoke":["SMOKE","Block enemy vision and aimed fire",3.0,Color(0.46,0.53,0.55)],
 "fire":["FIRE","Burn visible foes over time",4.0,Color(0.92,0.35,0.10)],
 "scan":["SCAN","Reveal nearby enemies through walls",7.0,Color(0.24,0.8,0.64)],
 "cryo":["CRYO","Slow and damage visible foes",4.5,Color(0.34,0.66,0.92)],
 "emp":["EMP","Interrupt attacks; stronger against drones",5.0,Color(0.62,0.43,0.9)],
 "gravity":["GRAVITY","Pull visible enemies toward impact",5.0,Color(0.72,0.38,0.76)]
}
static func spec(id: String) -> Array:
 return DATA.get(id,DATA["frag"])
