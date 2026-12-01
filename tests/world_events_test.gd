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
 var defense:=Event.new("defense",r,42)
 defense.interact(r)
 check(defense.tick(r,2,true,true,-1,2,1).is_empty() and is_equal_approx(defense.integrity,72.0),"Defense device pressure")
 check(defense.tick(r,1,true,true,-1,0,0).credits==100 and defense.interact(r).is_empty(),"Defense success once")
 var hunt:=Event.new("hunt",r,42)
 hunt.interact(r)
 check(hunt.tick(r,1,false,false,-1,1).state=="failed","Abandon optional hunt")
 var route_event:=Event.new("anomaly_path",r,42)
 route_event.interact(r)
 for marker in route_event.route():
  route_event.tick(r,1,false,true,marker)
 check(route_event.state=="success","Ordered anomaly path")
 var wrong:=Event.new("anomaly_path",r,42)
 wrong.interact(r)
 check(wrong.tick(r,1,false,true,(wrong.target+1)%3).state=="failed","Wrong anomaly pad fails")
 var trial:=Event.new("time_trial",r,42)
 trial.interact(r)
 check(trial.tick(r,1,true,true).is_empty(),"Trial cannot immediately complete")
 trial.tick(r,1,false,true,0)
 check(trial.tick(r,1,true,true).credits==80,"Trial return")
 var unknown:=Event.new("unknown_cache",r,42)
 check(not unknown.revealed and unknown.risky() and unknown.describe(r).contains("UNKNOWN"),"Unknown content concealed")
 r.cards["magnifier"]=1
 check(not unknown.describe(r).contains("UNKNOWN") and unknown.revealed,"Magnifier reveals cache")
 var old_kind:=Event.kind_for(42,1,0,1)
 check(old_kind=="reactor" and Event.kind_for(42,1,0,2)=="time_trial","Legacy event catalog stable")
 print("World event failures: ",failures)
 quit(1 if failures else 0)
