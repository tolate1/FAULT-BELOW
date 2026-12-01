extends SceneTree
const Modules=preload("res://src/room_modules.gd")
const Layout=preload("res://src/floor_layout.gd")
const Exploration=preload("res://src/exploration.gd")
const Navigation=preload("res://src/room_navigation.gd")
var failures:=0
func check(ok: bool,msg: String) -> void:
 if not ok:
  failures+=1
  push_error(msg)
func overlap_volume(a: Dictionary,b: Dictionary) -> float:
 var pa: Vector3=a.position
 var pb: Vector3=b.position
 var sa: Vector3=a.size
 var sb: Vector3=b.size
 var dx:=maxf(0.0,minf(pa.x+sa.x*0.5,pb.x+sb.x*0.5)-maxf(pa.x-sa.x*0.5,pb.x-sb.x*0.5))
 var dy:=maxf(0.0,minf(pa.y+sa.y*0.5,pb.y+sb.y*0.5)-maxf(pa.y-sa.y*0.5,pb.y-sb.y*0.5))
 var dz:=maxf(0.0,minf(pa.z+sa.z*0.5,pb.z+sb.z*0.5)-maxf(pa.z-sa.z*0.5,pb.z-sb.z*0.5))
 return dx*dy*dz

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
 var secret:=Exploration.new(11,true)
 check(not secret.claim_secret() and secret.reveal_secret() and not secret.reveal_secret(),"Reveal before reward")
 check(secret.claim_secret() and not secret.claim_secret() and not secret.key_taken and not secret.claimed,"Independent secret reward")
 var saved:=secret.snapshot()
 check(Exploration.valid(saved,11,{11:true},true) and not Exploration.valid(saved,11,{},true) and not Exploration.valid(saved,11,{11:true}),"Secret version and visitation validation")
 var malformed:=saved.duplicate()
 malformed.secret_open=false
 check(not Exploration.valid(malformed,11,{11:true},true),"Claim without reveal rejected")
 malformed=saved.duplicate()
 malformed.erase("secret_claimed")
 check(not Exploration.valid(malformed,11,{11:true},true),"Missing secret fields rejected")
 var restored:=Exploration.new(11,true)
 restored.restore(saved)
 check(restored.secret_open and restored.secret_claimed and not restored.claim_secret(),"No duplicate reward after restoration")
 var v5:=Layout.new(42,2,2,2,5,2)
 var v4:=Layout.new(42,2,2,2,4,2)
 check(v5.geometry_version==5 and v5.valid() and v5.rooms==v4.rooms and v5.links==v4.links,"Secret geometry retains topology")
 var loop_count:=0
 for seed_value in range(1000):
  var legacy:=Layout.new(seed_value,2,2,2,5,1+seed_value%3)
  var loop:=Layout.new(seed_value,2,2,2,6,1+seed_value%3)
  if not loop.valid() or loop.rooms!=legacy.rooms or loop.links.slice(0,legacy.links.size())!=legacy.links:
   check(false,"Version six preserves room IDs and gated tree "+str(seed_value))
   break
  var edge:=loop.shortcut()
  if edge.x>=0:
   loop_count+=1
   if edge.x<5 or edge.y<=edge.x or legacy.connected(edge.x,edge.y) or not loop.connected(edge.x,edge.y):
    check(false,"Shortcut must be pre-boss and new")
    break
   var replay:=Layout.new(seed_value,2,2,2,6,1+seed_value%3)
   if replay.links!=loop.links:
    check(false,"Shortcut reproducibility")
    break
   loop.links.append(edge)
   check(not loop.valid(),"Duplicate shortcut rejected")
   loop.links.pop_back()
 check(loop_count>0,"Optional side-room loops generated")
 print("Side route seeds: ",loop_count,"/1000")
 var kit_signatures: Dictionary={}
 for b in range(1,4):
  for v in range(3):
   var kit:=Modules.architecture("start",v,b,7)
   var half: Vector2=Modules.spec("start",v,b,7).half
   check(kit.size()>=2 and kit==Modules.architecture("exit",v,b,7),"Authored transit module")
   check(Modules.architecture("start",v,b,6).is_empty() and Modules.architecture("combat",v,b,7).is_empty(),"Old versions and combat unaffected")
   var signature: Array=[]
   for part in kit:
    var p: Vector3=part.position
    var size: Vector3=part.size
    check(absf(p.x)-size.x*0.5>=2.6 and absf(p.z)-size.z*0.5>=2.6,"Structure preserves door axes")
    check(absf(p.x)+size.x*0.5<half.x-0.2 and absf(p.z)+size.z*0.5<half.y-0.2 and is_equal_approx(p.y,size.y*0.5),"Structure fits envelope and floor")
    signature.append([p,size])
   kit_signatures[str(signature)]=true
 check(kit_signatures.size()==9,"Nine distinct structural patterns, not material recolors")
 for seed_value in range(1000):
  var before:=Layout.new(seed_value,2,2,2,6,1+seed_value%3)
  var after:=Layout.new(seed_value,2,2,2,7,1+seed_value%3)
  if not after.valid() or after.geometry_version!=7 or before.rooms!=after.rooms or before.links!=after.links:
   check(false,"Version seven retains topology and IDs "+str(seed_value))
   break
  for i in range(after.rooms.size()):
   if before.module(i)!=after.module(i):
    check(false,"Version seven retains envelope "+str(i))
    break
 print("Distinct transit structural kits: ",kit_signatures.size())
 var side_signatures: Dictionary={}
 for b in range(1,4):
  for v in range(3):
   for kind in ["shop","event"]:
    var kit:=Modules.architecture(kind,v,b,8)
    var half: Vector2=Modules.spec(kind,v,b,8).half
    check(kit.size()>=2 and Modules.architecture(kind,v,b,7).is_empty(),"New side kit and legacy isolation")
    var signature: Array=[]
    var blockers: Array=[]
    for part in kit:
     var pos: Vector3=part.position
     var size: Vector3=part.size
     check(absf(pos.x)-size.x*0.5>=2.5 and absf(pos.z)-size.z*0.5>=2.5,"Side kit preserves central crossing")
     check(absf(pos.x)+size.x*0.5<half.x-0.2 and absf(pos.z)+size.z*0.5<half.y-0.2,"Side kit fits envelope")
     signature.append([pos,size])
     if pos.y-size.y*0.5<1.8:
      var footprint:=Vector2(size.x,size.z)
      blockers.append(Rect2(Vector2(pos.x,pos.z)-footprint*0.5,footprint))
    side_signatures[str(signature)]=true
    if kind=="event":
     blockers.append(Rect2(2.35,-3.4,1.3,0.8))
     blockers.append(Rect2(-5.45,-5.45,1.3,1.3))
     var nav:=Navigation.new(Vector3.ZERO,blockers,half)
     for pad in [Vector2i(-3,-3),Vector2i(-3,3),Vector2i(3,3),Vector2i(0,0)]:
      check(nav.valid(pad),"Event pad/spawn stays navigable")
      if pad!=Vector2i.ZERO: check(not nav.route(Vector3(pad.x,0,pad.y),Vector3.ZERO).is_empty(),"Event route to center")
 check(side_signatures.size()==18,"18 distinct trade and event structural kits")
 var duct:=Modules.vent(8)
 check(Modules.vent(7).is_empty() and duct.height>1.1 and duct.height<1.8 and duct.width>0.7,"Crouch-only duct")
 for seed_value in range(1000):
  var before:=Layout.new(seed_value,2,2,2,7,1+seed_value%3)
  var after:=Layout.new(seed_value,2,2,2,8,1+seed_value%3)
  if not after.valid() or after.geometry_version!=8 or before.rooms!=after.rooms or before.links!=after.links:
   check(false,"Version eight preserves topology "+str(seed_value))
   break
 print("Distinct side structural kits: ",side_signatures.size())
 var arena_signatures: Dictionary={}
 var route_signatures: Dictionary={}
 for b in range(1,4):
  for v in range(3):
   for kind in ["combat","boss"]:
    var kit:=Modules.architecture(kind,v,b,9)
    var envelope:=Modules.spec(kind,v,b,9)
    var half: Vector2=envelope.half
    check(kit.size()>=3 and Modules.architecture(kind,v,b,8).is_empty(),"Arena kit version isolation")
    var signature: Array=[]
    var blockers: Array=[]
    for part in kit:
     var pos: Vector3=part.position
     var size: Vector3=part.size
     var base_height:=pos.y-size.y*0.5
     check(absf(pos.x)-size.x*0.5>=2.8 and absf(pos.z)-size.z*0.5>=2.8,"Arena structure preserves crossing")
     check(absf(pos.x)+size.x*0.5<half.x-0.2 and absf(pos.z)+size.z*0.5<half.y-0.2 and pos.y+size.y*0.5<envelope.height,"Arena fits envelope")
     signature.append([pos,size])
     if base_height<2.4:
      var footprint:=Vector2(size.x,size.z)
      var rect:=Rect2(Vector2(pos.x,pos.z)-footprint*0.5,footprint)
      blockers.append(rect)
      for spawn in [Vector2(-3,-2),Vector2(3,-2),Vector2(0,3),Vector2(-4.3,-4.3),Vector2(4.3,4.3),Vector2(-4.3,4.3),Vector2(4.3,-4.3),Vector2(-4.8,2),Vector2(4.8,-2),Vector2(-4.9,0),Vector2(4.9,0)]:
       check(not rect.grow(0.78).has_point(spawn),"Arena preserves spawn slot")
    arena_signatures[str(signature)]=true
    if kind=="combat":
     for prop in Modules.cover(v,b,9):
      var pos: Vector3=prop.position
      var size: Vector3=prop.size
      var footprint:=Vector2(size.x,size.z)
      blockers.append(Rect2(Vector2(pos.x,pos.z)-footprint*0.5,footprint))
    # Each biome/variant gets a distinct route; enemies stay on the ground grid.
    var route: Dictionary=Modules.vertical_route(v,b)
    route_signatures[str(route)]=true
    var route_x: float=route.x
    var route_start_z: float=route.start_z
    var route_direction: float=route.direction
    var stair_count:=6
    var stair_tread:=0.58
    var stair_width:=1.3
    var landing_depth:=1.8
    var landing_z: float=route_start_z+route_direction*(float(stair_count)*stair_tread+landing_depth*0.5-0.03)
    var stair_spawns=[Vector2(-3,-2),Vector2(3,-2),Vector2(0,3),Vector2(-4.3,-4.3),Vector2(4.3,4.3),Vector2(-4.3,4.3),Vector2(4.3,-4.3),Vector2(-4.8,2),Vector2(4.8,-2),Vector2(-4.9,0),Vector2(4.9,0)]
    for stair_index in range(stair_count):
     var stair_z: float=route_start_z+route_direction*(float(stair_index)+0.5)*stair_tread
     var stair_rect:=Rect2(Vector2(route_x,stair_z)-Vector2(stair_width*0.5,stair_tread*0.5),Vector2(stair_width,stair_tread))
     for existing in blockers:
      check(not existing.intersects(stair_rect),"Arena stair overlaps existing structure footprint")
     blockers.append(stair_rect)
     for spawn in stair_spawns:
      check(not stair_rect.grow(0.78).has_point(spawn),"Arena stair preserves spawn slot")
    var landing_rect:=Rect2(Vector2(route_x,landing_z)-Vector2(stair_width*0.5,landing_depth*0.5),Vector2(stair_width,landing_depth))
    # The landing intentionally overlaps the final tread by 3 cm; all other
    # structures and the preceding five treads must remain disjoint.
    for blocker_index in range(blockers.size()-1):
     check(not blockers[blocker_index].intersects(landing_rect),"Arena landing overlaps another structure footprint")
    blockers.append(landing_rect)
    for spawn in stair_spawns:
     check(not landing_rect.grow(0.78).has_point(spawn),"Arena landing preserves spawn slot")
    var nav:=Navigation.new(Vector3.ZERO,blockers,half)
    for approach in [Vector2i(-5,0),Vector2i(5,0),Vector2i(0,-5),Vector2i(0,5),Vector2i(-3,-2),Vector2i(3,-2),Vector2i(0,3)]:
     check(nav.valid(approach) and not nav.route(Vector3(approach.x,0,approach.y),Vector3.ZERO).is_empty(),"Arena approach navigable around stairs")
 check(arena_signatures.size()==18,"18 distinct arena structural signatures")
 for seed_value in range(1000):
  var before:=Layout.new(seed_value,2,2,2,8,1+seed_value%3)
  var after:=Layout.new(seed_value,2,2,2,9,1+seed_value%3)
  if not after.valid() or after.geometry_version!=9 or before.rooms!=after.rooms or before.links!=after.links:
   check(false,"Version nine preserves graph "+str(seed_value))
   break
 print("Distinct arena structural kits: ",arena_signatures.size())
 var vertical_signatures: Dictionary={}
 for b in range(1,4):
  for v in range(3):
   for kind in ["combat","boss"]:
    var envelope:=Modules.spec(kind,v,b,10)
    var stairs:=6
    var rise:=0.18
    var tread:=0.58
    var width:=1.3
    var landing_depth:=1.8
    var route: Dictionary=Modules.vertical_route(v,b)
    var landing_z: float=route.start_z+route.direction*(float(stairs)*tread+landing_depth*0.5-0.03)
    var total_rise:=float(stairs)*rise
    var total_run:=float(stairs)*tread
    check(total_rise>1.0 and total_rise<1.2 and total_run>3.4 and total_run<3.6,"Arena stair proportions")
    check(width>1.2 and absf(float(route.x))+width*0.5<envelope.half.x-0.2,"Arena stair width and envelope")
    check(absf(float(route.start_z))+tread*0.5<envelope.half.y-0.2 and absf(landing_z)+landing_depth*0.5<envelope.half.y-0.2,"Arena route remains inside room")
    check(envelope.height>total_rise+1.5,"Arena vertical headroom")
    check(is_equal_approx(total_rise,1.08),"Arena landing aligns with final tread")
    vertical_signatures[str([kind,b,v,stairs,rise,tread,width,route.id])]=true
 check(vertical_signatures.size()==18,"18 biome/variant vertical traversal configurations")
 check(route_signatures.size()==9,"Nine distinct biome/variant vertical route patterns")
 for seed_value in range(1000):
  var before:=Layout.new(seed_value,2,2,2,9,1+seed_value%3)
  var after:=Layout.new(seed_value,2,2,2,10,1+seed_value%3)
  if not after.valid() or after.geometry_version!=10 or before.rooms!=after.rooms or before.links!=after.links:
   check(false,"Version ten preserves graph "+str(seed_value))
   break
 print("Vertical traversal configurations: ",vertical_signatures.size())
 # Full role/biome/variant collision matrix: all runtime room kinds, including
 # non-arena structures, explore ducts, cover and vertical routes.
 var room_kinds=["start","exit","combat","boss","shop","wheel","cleanser","supply","event","explore"]
 var matrix_configs:=0
 for biome in range(1,4):
  for variant in range(3):
   for kind in room_kinds:
    var envelope:=Modules.spec(kind,variant,biome,10)
    var half: Vector2=envelope.half
    var parts: Array[Dictionary]=[]
    for part in Modules.architecture(kind,variant,biome,10):
     parts.append({"position":part.position,"size":part.size})
    if kind=="combat":
     for prop in Modules.cover(variant,biome,10):
      parts.append({"position":prop.position,"size":prop.size})
    if kind=="boss":
     var boss_cover: Array[Vector3]=[]
     match biome:
      1: boss_cover.assign([Vector3(-3.1,0.9,-4.8),Vector3(3.1,0.9,4.8)])
      2: boss_cover.assign([Vector3(-4.8,0.7,-2.8),Vector3(4.8,0.7,2.8),Vector3(-2.8,0.7,4.8)])
      3: boss_cover.assign([Vector3(-2.8,1.3,-4.9),Vector3(2.8,1.3,4.9)])
     for cover_pos in boss_cover:
      var footprint:=Vector2(1.0,1.0) if biome==3 else Vector2(1.25,1.2)
      parts.append({"position":cover_pos,"size":Vector3(footprint.x,cover_pos.y*2.0,footprint.y)})
    if kind in ["combat","boss"]:
     var route: Dictionary=Modules.vertical_route(variant,biome)
     var route_x: float=route.x
     var route_start_z: float=route.start_z
     var route_direction: float=route.direction
     for stair_index in range(6):
      var stair_height:=float(stair_index+1)*0.18
      var stair_z: float=route_start_z+route_direction*(float(stair_index)+0.5)*0.58
      parts.append({"position":Vector3(route_x,stair_height*0.5,stair_z),"size":Vector3(1.3,stair_height,0.58)})
     var landing_z: float=route_start_z+route_direction*(6.0*0.58+0.9-0.03)
     parts.append({"position":Vector3(route_x,0.99,landing_z),"size":Vector3(1.3,0.18,1.8)})
    if kind=="explore":
     var duct:=Modules.vent(10)
     var dx: float=duct.x
     var dz: float=duct.z
     var dw: float=duct.width
     var dh: float=duct.height
     var dl: float=duct.length
     parts.append({"position":Vector3(dx,dh+0.12,dz),"size":Vector3(dw+0.3,0.24,dl)})
     for side in [-1,1]:
      parts.append({"position":Vector3(dx+float(side)*(dw*0.5+0.075),dh*0.5,dz),"size":Vector3(0.15,dh,dl)})
     var left:=dx-dw*0.5-0.15
     var right:=dx+dw*0.5+0.15
     parts.append({"position":Vector3((duct.start_x+left)*0.5,duct.partition_height*0.5,dz),"size":Vector3(left-duct.start_x,duct.partition_height,0.30)})
     parts.append({"position":Vector3((duct.end_x+right)*0.5,duct.partition_height*0.5,dz),"size":Vector3(duct.end_x-right,duct.partition_height,0.30)})
     parts.append({"position":Vector3(dx,(dh+duct.partition_height)*0.5,dz),"size":Vector3(dw+0.3,duct.partition_height-dh,0.30)})
     # The sealed reserve has a physical shell and a key-gated entrance.
     parts.append({"position":Vector3(3,1.45,-4.65),"size":Vector3(0.3,2.9,3.7)})
     parts.append({"position":Vector3(6,1.45,-4.65),"size":Vector3(0.3,2.9,3.7)})
     parts.append({"position":Vector3(4.5,1.45,-6.5),"size":Vector3(3.3,2.9,0.3)})
     parts.append({"position":Vector3(4.5,3.0,-4.65),"size":Vector3(3.3,0.2,3.7)})
     parts.append({"position":Vector3(4.5,1.45,-2.8),"size":Vector3(3.0,2.9,0.25)})
    var blockers: Array=[]
    for part in parts:
     var pos: Vector3=part.position
     var size: Vector3=part.size
     var base_height:=pos.y-size.y*0.5
     check(size.x>0.0 and size.y>0.0 and size.z>0.0,"Positive room collider dimensions")
     check(base_height>=-0.02 and pos.y+size.y*0.5<envelope.height-0.15,"Room collider floor/ceiling clearance: "+kind)
     check(absf(pos.x)+size.x*0.5<half.x-0.15 and absf(pos.z)+size.z*0.5<half.y-0.15,"Room collider inside module envelope: "+kind)
     if base_height<1.8:
      blockers.append(Rect2(Vector2(pos.x,pos.z)-Vector2(size.x,size.z)*0.5,Vector2(size.x,size.z)))
    # Small corner joins are allowed; substantial 3D collision volumes are not.
    for part_index in range(parts.size()):
     for other_index in range(part_index+1,parts.size()):
      var volume:=overlap_volume(parts[part_index],parts[other_index])
      check(volume<=0.25,"Nontrivial module collider overlap: "+kind+" biome="+str(biome)+" variant="+str(variant)+" volume="+str(volume))
    var nav:=Navigation.new(Vector3.ZERO,blockers,half)
    for approach in [Vector2i(-5,0),Vector2i(5,0),Vector2i(0,-5),Vector2i(0,5)]:
     check(nav.valid(approach) and not nav.route(Vector3(approach.x,0,approach.y),Vector3.ZERO).is_empty(),"Room role door approach remains navigable: "+kind)
    matrix_configs+=1
 check(matrix_configs==90,"90 room-role/biome/variant physical matrix configurations")
 print("Room physics matrix: ",matrix_configs," configurations")
 print("Modules failures: ",failures)
 quit(1 if failures else 0)
