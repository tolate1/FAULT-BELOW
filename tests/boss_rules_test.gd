extends SceneTree
const Rules=preload("res://src/boss_rules.gd")
var failures:=0
func check(ok: bool,msg: String) -> void:
 if not ok:
  failures+=1
  push_error(msg)
func _initialize() -> void:
 for style in range(1,4):
  var rules:=Rules.new(style,360+120*(style-1))
  var hp:=rules.max_hp
  hp-=rules.limit_damage(hp,100000)
  check(hp==rules.threshold(0.7) and rules.advance(hp) and rules.phase==2,"Mandatory phase two")
  check(rules.limit_damage(hp,100000)==0 and not rules.advance(0),"Shield")
  var count:=rules.objectives
  check(not rules.complete_objective(-1) and not rules.complete_objective(count),"Invalid objectives")
  for i in range(count):
   check(rules.complete_objective(i) and not rules.complete_objective(i),"Unique objective")
  hp-=rules.limit_damage(hp,100000)
  check(hp==rules.threshold(0.35) and rules.advance(hp) and rules.phase==3,"Mandatory phase three")
  check(rules.limit_damage(hp,10)==(12 if style==1 else 10),"Phase three vulnerability")
  check(rules.limit_damage(hp,100000)==hp and not rules.advance(0),"Final death")
 print("Boss rules failures: ",failures)
 quit(1 if failures else 0)
