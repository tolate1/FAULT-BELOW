extends RefCounted
const CAPACITY := 12
const DAMAGE := 24
const INTERVAL := 0.2
const RELOAD_TIME := 1.3
var magazine: int = CAPACITY
var reserve: int = 72
var cooldown: float = 0.0
var reload_left: float = 0.0
func tick(delta: float) -> void:
 cooldown = maxf(0.0, cooldown - delta)
 if reload_left > 0.0:
  reload_left = maxf(0.0, reload_left - delta)
  if reload_left == 0.0:
   var amount := mini(CAPACITY - magazine, reserve)
   magazine += amount
   reserve -= amount
func reload() -> bool:
 if magazine >= CAPACITY or reserve <= 0 or reload_left > 0.0:
  return false
 reload_left = RELOAD_TIME
 return true
func fire() -> bool:
 if cooldown > 0.0 or reload_left > 0.0 or magazine <= 0:
  return false
 magazine -= 1
 cooldown = INTERVAL
 return true
