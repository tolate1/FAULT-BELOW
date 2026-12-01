extends RefCounted
const Classes=preload("res://src/classes.gd")
var class_id: String="operator"
var cooldown: float=0.0
var active_left: float=0.0
var grenades: int=2
var grenade_capacity: int=2
func set_grenade_capacity(value: int) -> void:
 value=clampi(value,2,5)
 grenades=clampi(grenades+maxi(0,value-grenade_capacity),0,value)
 grenade_capacity=value
func refill_grenades(amount: int) -> void:
 grenades=mini(grenade_capacity,grenades+maxi(0,amount))
func _init(id: String="operator") -> void:
 class_id=id if Classes.DATA.has(id) else "operator"
func can_activate() -> bool:
 return cooldown<=0 and active_left<=0
func activate(cooldown_multiplier: float=1.0,duration_multiplier: float=1.0) -> bool:
 if not can_activate():
  return false
 var spec: Array=Classes.spec(class_id)
 cooldown=float(spec[4])*clampf(cooldown_multiplier,0.15,3.0)
 active_left=float(spec[5])*clampf(duration_multiplier,0.1,4.0)
 return true
func tick(delta: float) -> bool:
 var was_active:=active_left>0
 cooldown=maxf(0.0,cooldown-delta)
 active_left=maxf(0.0,active_left-delta)
 return was_active and active_left<=0
func spend_grenade() -> bool:
 if grenades<=0:
  return false
 grenades-=1
 return true
func leave_sector() -> void:
 active_left=0.0
