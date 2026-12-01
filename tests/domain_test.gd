extends SceneTree
const Progression = preload("res://src/progression.gd")
const Run = preload("res://src/run_state.gd")
var failures := 0
func check(ok: bool, message: String) -> void:
 if not ok:
  failures += 1
  push_error(message)
func _initialize() -> void:
 var p = Progression.new()
 check(not p.purchase(0),"no free research")
 p.xp = 1000
 check(not p.purchase(1),"stage gate")
 for i in range(3):
  check(p.purchase(0),"stage 0 purchase")
 check(p.available(1),"stage 1 opens")
 check(not p.purchase(0),"completed stage")
 check(p.xp == 850,"correct XP debit")
 var r = Run.new()
 r.credits = 100
 r.allowed.append("compact_smg")
 r.cards["damage"] = 2
 check(r.buy_blueprint("a","compact_smg",50),"buy")
 check(r.weapon == "compact_smg" and r.credits == 50 and r.cards["damage"] == 2,"replacement preserves cards")
 check(not r.buy_blueprint("a","p9",10),"duplicate offer")
 check(not r.buy_blueprint("b","sniper",10),"locked blueprint")
 check(not r.buy_blueprint("b","p9",-1),"negative price")
 r.curses = {"lock":2,"rust":1}
 check(not r.remove_curse("rust",5),"lock blocks")
 check(r.remove_curse("lock",5),"remove first lock")
 check(not r.remove_curse("rust",5),"second lock blocks")
 check(r.remove_curse("lock",5) and r.remove_curse("rust",5),"cleanse")
 print("Domain failures: ", failures)
 quit(1 if failures else 0)
