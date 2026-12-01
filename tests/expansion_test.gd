extends SceneTree
const Run=preload("res://src/run_state.gd")
const Effects=preload("res://src/effects.gd")
const Weapon=preload("res://src/weapon.gd")
func _initialize() -> void:
 var state:=Run.new()
 state.cards={"quick_hands":2,"vampirism":2,"investor":2}
 var gun:=Weapon.new()
 gun.reload_multiplier=Effects.reload_speed(state)
 gun.magazine=1
 if not gun.reload() or not is_equal_approx(gun.reload_left,1.3/1.5):
  push_error("Reload bonus")
  quit(1)
  return
 if Effects.kill_heal(state)!=6 or Effects.kill_credits(state,15)!=21:
  push_error("Kill bonuses")
  quit(1)
  return
 print("Expansion failures: 0")
 quit()
