extends SceneTree
const Weapon=preload("res://src/weapon.gd")
func _initialize() -> void:
 var gun:=Weapon.new()
 if gun.state_name()!="READY" or not gun.try_jam(0.08,0.01) or gun.fire() or gun.magazine!=12 or gun.state_name()!="JAMMED":
  push_error("Jam or ammo conservation")
  quit(1)
  return
 if not gun.reload() or gun.reload() or gun.state_name()!="CLEARING":
  push_error("Clear lock")
  quit(1)
  return
 gun.tick(1.0)
 if gun.jammed or not gun.fire() or gun.magazine!=11:
  push_error("Clear resumes fire")
  quit(1)
  return
 if not gun.equip("pulse") or gun.state_name()!="EQUIPPING" or gun.fire() or gun.ammo_type()!="CELL":
  push_error("Equip / ammo type")
  quit(1)
  return
 gun.tick(0.4)
 if not gun.fire() or gun.magazine!=7:
  push_error("Equip recovery")
  quit(1)
  return
 for id in Weapon.DATA:
  if not Weapon.AMMO_TYPES.has(id):
   push_error("Missing ammo type")
   quit(1)
   return
 print("Weapon state failures: 0")
 quit()
