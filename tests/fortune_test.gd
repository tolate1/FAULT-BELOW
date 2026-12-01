extends SceneTree
const Run = preload("res://src/run_state.gd")
const Fortune = preload("res://src/fortune.gd")
const Effects = preload("res://src/effects.gd")
var failures := 0
func check(ok: bool,message: String) -> void:
 if not ok:
  failures+=1
  push_error(message)
func _initialize() -> void:
 var state := Run.new()
 state.credits=500
 var f := Fortune.new(state,42)
 var baseline := f.weights[0]/f.total_weight()
 Effects.add_curse(state,"mirror")
 f.refresh()
 check(Effects.luck(state)==-50 and f.weights[0]/f.total_weight()<baseline,"negative luck")
 state.cards["fortune"]=4
 f.refresh()
 check(Effects.luck(state)==50 and f.weights[0]/f.total_weight()>baseline,"positive luck")
 Effects.add_curse(state,"lock")
 Effects.add_curse(state,"inflation")
 check(Effects.price(state,40)==52,"inflation")
 check(not Effects.cleanse(state,"mirror"),"lock")
 check(Effects.cleanse(state,"lock") and Effects.cleanse(state,"mirror"),"ordered cleanse")
 check(Effects.luck(state)==100,"recompute")
 state.cards["red_deck"]=1
 check(is_equal_approx(Effects.damage(state),1.12),"red deck")
 check(Effects.cleanse(state,"inflation") and is_equal_approx(Effects.damage(state),1.0),"red deck removes bonus")
 var before := state.credits
 check(f.start(),"spin")
 check(state.credits==before-40 and not f.start(),"atomic debit and busy")
 check(f.tick(1.0).is_empty(),"delay")
 var picked := f.pending
 var result := f.tick(4.0)
 check(result.index==picked and f.pending==-1,"settlement")
 var after := state.credits
 check(f.tick(4.0).is_empty() and state.credits==after,"no double reward")
 state.credits=0
 check(not f.start(),"insufficient")
 state.credits=10000
 while f.spins<Fortune.MAX_SPINS:
  if not f.start():
   check(false,"expected spin")
   break
  f.tick(4.0)
 check(not f.start(),"spin cap")
 print("Fortune failures: ",failures)
 quit(1 if failures else 0)
