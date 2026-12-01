extends SceneTree
const Layout=preload("res://src/floor_layout.gd")
const Event=preload("res://src/world_event.gd")
const Run=preload("res://src/run_state.gd")
var failures:=0
func check(ok: bool,msg: String) -> void:
 if not ok:
  failures+=1
  push_error(msg)
func _initialize() -> void:
 for seed_value in range(10000):
  var layout:=Layout.new(seed_value,2,2,2)
  if not layout.valid() or layout.rooms.size()!=15:
   check(false,"Event layout "+str(seed_value))
   break
  if seed_value%100==0:
   var duplicate:=Layout.new(seed_value,2,2,2)
   check(layout.rooms==duplicate.rooms and layout.links==duplicate.links,"Deterministic event layout")
 var r:=Run.new()
 r.credits=200
 var reactor:=Event.new("reactor",r,42)
 check(reactor.interact(r).state=="active" and reactor.tick(r,4,true).is_empty(),"Reactor delay")
 check(reactor.tick(r,1,true).credits==80 and r.credits==280 and reactor.interact(r).is_empty(),"Reactor once")
 var interrupted:=Event.new("reactor",r,42)
 interrupted.interact(r)
 check(interrupted.tick(r,1,false).state=="failed" and r.credits==280,"Interrupt fails")
 var power:=Event.new("power",r,42)
 power.selection=power.target
 check(power.interact(r).credits==70,"Power correct")
 var bad:=Event.new("power",r,42)
 bad.selection=(bad.target+1)%3
 check(bad.interact(r).state=="failed","Power incorrect")
 var treasure:=Event.new("treasure",r,42)
 treasure.selection=1
 check(treasure.interact(r).ammo==36 and treasure.interact(r).is_empty(),"Treasure choice")
 var anomaly:=Event.new("anomaly",r,42)
 check(anomaly.risky() and anomaly.interact(r).state=="success" and r.cards.has(anomaly.card) and r.curses.has(anomaly.curse),"Anomaly deal")
 var salvage:=Event.new("salvage",r,42)
 check(salvage.interact(r).ammo==48,"Salvage exchange")
 var hazard:=Event.new("hazard",r,42)
 check(hazard.interact(r).damage==22 and hazard.interact(r).is_empty(),"Hazard once")
 var saved:=hazard.snapshot()
 var restored:=Event.new("hazard",r,100)
 check(Event.valid(saved,r,"hazard"),"Snapshot valid")
 restored.restore(saved)
 check(restored.interact(r).is_empty(),"Snapshot cannot duplicate reward")
 saved.selection=100
 check(not Event.valid(saved,r,"hazard"),"Snapshot invalid")
 print("World event failures: ",failures)
 quit(1 if failures else 0)
