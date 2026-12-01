extends RefCounted
const IDS=["operator","engineer","medic","phantom","conductor","bastion"]
# Display name, max HP, armor, walk speed, cooldown, duration, description, passive.
const DATA={
 "operator":["Operator",100,25,5.2,25.0,6.0,"Overdrive: +35% fire rate and reload speed","Sprint +10%"],
 "engineer":["Engineer",90,40,5.0,45.0,15.0,"Deploy automatic turret","Technology +20%"],
 "medic":["Medic",110,10,5.2,35.0,0.0,"Restore 35 HP","Healing +25%"],
 "phantom":["Phantom",80,15,5.8,18.0,0.0,"Phase dash (planned)","Pending"],
 "conductor":["Conductor",95,20,5.1,22.0,0.0,"Electric discharge (planned)","Pending"],
 "bastion":["Bastion",140,60,4.5,40.0,0.0,"Barrier (planned)","Pending"]
}
static func available(id: String) -> bool:
 return id in ["operator","engineer","medic"]
static func spec(id: String) -> Array:
 return DATA.get(id,DATA["operator"])
