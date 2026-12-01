extends SceneTree
const Modules=preload("res://src/room_modules.gd")
const Layout=preload("res://src/floor_layout.gd")
const Exploration=preload("res://src/exploration.gd")
var failures:=0
func check(ok: bool,msg: String) -> void:
 if not ok:
  failures+=1
  push_error(msg)
func _initialize() -> void:
 var ids: Dictionary={}
 for b in range(1,4):
  for role in Modules.ROLES:
   for variant in range(3):
    var m:=Modules.spec(role,variant,b,2)
    ids[m.id]=true
    check(m.half.x>=7 and m.half.x<=8.2 and m.half.y>=7 and m.half.y<=8.2 and m.height>=4.0,"Module envelope")
 check(ids.size()==54,"Module descriptors")
 for b in range(1,4):
  for v in range(3):
   for prop in Modules.cover(v,b,3):
    var pos: Vector3=prop.position
    var size: Vector3=prop.size
    check(absf(pos.x)-size.x*0.5>3.0 and absf(pos.z)-size.z*0.5>3.0,"Cover leaves central axes and spawn area clear")
 check(Modules.cover(0,1,3)!=Modules.cover(0,2,3) and Modules.cover(0,2,3)!=Modules.cover(0,3,3),"Physical biome variation")
 for seed_value in range(10000):
  var layout:=Layout.new(seed_value,2,2,2,2,1+seed_value%3)
  if not layout.valid() or layout.rooms.size()!=16:
   check(false,"Exploration graph "+str(seed_value))
   break
  for edge in layout.links:
   var corridor:=Modules.corridor(layout.center(edge.x),layout.center(edge.y),layout.module(edge.x).half,layout.module(edge.y).half)
   if corridor.length<3.9 or corridor.length>6.5:
    check(false,"Invalid corridor")
    break
 var v2:=Layout.new(42,2,2,2,2,3)
 var v3:=Layout.new(42,2,2,2,3,3)
 check(v2.rooms==v3.rooms and v2.links==v3.links and Modules.cover(0,1,2)==Modules.cover(0,3,2),"Legacy v2 graph and cover preserved")
 for seed_value in range(1000):
  var before:=Layout.new(seed_value,2,2,2,3,2)
  var after:=Layout.new(seed_value,2,2,2,4,2)
  if after.geometry_version!=4 or not after.valid() or before.rooms!=after.rooms or before.links!=after.links:
   check(false,"Version four retains deterministic graph "+str(seed_value))
   break
  for i in range(after.rooms.size()):
   if before.module(i)!=after.module(i):
    check(false,"Version four retains envelope "+str(i))
    break
 var old:=Layout.new(42,0,0,2)
 check(old.rooms.size()==11 and old.module(0).half==Vector2(7,7),"Legacy geometry")
 var e:=Exploration.new(11)
 check(not e.claim() and e.take_key() and not e.take_key() and e.claim() and not e.claim(),"Key and one-time reserve")
 check(Exploration.valid(e.snapshot(),11,{11:true}) and not Exploration.valid(e.snapshot(),11,{}),"Exploration validation")
 print("Modules failures: ",failures)
 quit(1 if failures else 0)
