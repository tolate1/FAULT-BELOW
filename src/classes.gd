extends RefCounted
const IDS=["operator","engineer","medic","phantom","conductor","bastion"]
const STARTERS=["operator","engineer","medic"]
# Name, HP, armor, speed, cooldown, duration, active, passive.
const DATA={
 "operator":["Operator",100,25,5.2,25.0,6.0,"Overdrive: +35% fire rate and reload speed","Sprint +10%"],
 "engineer":["Engineer",90,40,5.0,45.0,15.0,"Deploy automatic turret","Technology +20%"],
 "medic":["Medic",110,10,5.2,35.0,0.0,"Restore 35 HP","Healing +25%"],
 "phantom":["Phantom",80,15,5.8,18.0,0.0,"Dash up to 5 m; walls block movement","Jump velocity +10%"],
 "conductor":["Conductor",95,20,5.1,22.0,0.0,"Discharge at up to 3 visible enemies","Technology +15%"],
 "bastion":["Bastion",140,60,4.5,40.0,8.0,"Personal barrier: 60 shield for 8 seconds","Damage resistance +10%"]
}
# Prototype research requirements: cost and number of unlocked weapon blueprints.
const RESEARCH={"phantom":[75,3],"conductor":[100,5],"bastion":[125,7]}
static func available(id: String,unlocked: Array[String]=[]) -> bool:
 return id in STARTERS or (RESEARCH.has(id) and id in unlocked)
static func spec(id: String) -> Array:
 return DATA.get(id,DATA["operator"])
static func requirement(id: String) -> String:
 if not RESEARCH.has(id):
  return "Starter class"
 return "%d XP / %d researched blueprints" % [RESEARCH[id][0],RESEARCH[id][1]]
