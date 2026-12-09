extends SceneTree
const Stack=preload("res://h03_garage/src/h02_card_cells.gd")
const XP=preload("res://h03_garage/src/h02_xp_showcase.gd")
const Garage=preload("res://h03_garage/garage.gd")
var out: String="user:/"
var g:Node
var cam:Camera3D
var completed:int=0
var bad: bool=false
func _initialize():
 call_deferred("run")
func ck(label:String,good:bool):
 if not good:
  print("FAIL ",label)
  bad=true
func shot(key:String):
 if DisplayServer.get_name()=="headless":return
 for i in range(2): await process_frame
 await RenderingServer.frame_post_draw
 ck("write "+key,root.get_texture().get_image().save_png(out+"/"+key+".png")==OK)
func aim(station:Node3D):
 cam.global_position=station.to_global(Vector3(.26,1.68,3.55))
 cam.look_at(station.to_global(Vector3(.12,1.72,0)))
func check_ring(h:Node3D,count:int):
 var groups: Array=h.get_meta("badge_lamps",[])
 ck("four physical ring groups",groups.size()==4)
 for i in range(groups.size()):
  ck("six physical segments group "+str(i),groups[i].size()==6)
  for material:StandardMaterial3D in groups[i]:
   ck("yellow emitted only in unlocked group",((material.emission_energy_multiplier>.1)==(i<count)) and material.emission.is_equal_approx(Color("#efb843")))
func check_operable(station:Node3D):
 var cross:Node3D=station.get_node("WorkshopV9/H02Cross")
 var face:=cross.to_global(Vector3(0,0,XP.ButtonFaceDepth))
 var view:=face+cross.global_basis.z.normalized()*1.60+Vector3.UP*.17
 return XP.cross_aimed(station,view,view.direction_to(face))
func buy(station:Node3D,prefix:String,index:int):
 var h:Node3D=station.get_node("WorkshopV9")
 var cross:Node3D=h.get_node("H02Cross")
 var y:float=cross.global_position.y
 ck("clickable before purchase "+prefix+str(index),check_operable(station))
 var previous_balance=int(g.wallet)
 var value=int(station.get_meta("price"))
 var previous_events=completed
 var phase=false
 var charged=false
 var passed_mid=false
 ck("buy "+prefix,g.buy_demo(station))
 var tween:=get_processed_tweens().back() as Tween
 tween.pause()
 var steps:=0
 while g.busy!=null and steps<780:
  steps+=1
  tween.custom_step(1.0/60.0)
  if not charged and g.wallet<previous_balance and station.get_meta("active_index")==index:
   charged=true
   if index==0:await shot(prefix+"-receipt")
  var turn:float=station.get_meta("h02_turn",-1.0)
  if h.has_meta("stack_transfer"):
   phase=true
   if turn>.40 and turn<.72 and not passed_mid:
    passed_mid=true
    var outgoing:Node3D=h.get_node("H02OutgoingFace")
    ck("moving cross snapshot",outgoing.has_node("H02Cross") and outgoing.has_node("H02XPColumn"))
    for source in h.get_node("OfferLightStrip").get_children():
     if source is Light3D: ck("no bleed onto shutters",is_zero_approx(source.light_energy))
    if index==0:await shot(prefix+"-turn")
 ck("one receipt and one event",charged and completed==previous_events+1)
 ck("exact once cost",g.wallet==previous_balance-value)
 ck("rotation sampled",phase and passed_mid)
 ck("old face freed",not h.has_node("H02OutgoingFace"))
 if station.get_meta("active_index")<4:
  ck("cross drops by same pitch",absf(cross.global_position.y-(y-Stack.STEP))<.035)
  ck("next row click",check_operable(station))
 if index==0:await shot(prefix+"-next")
func run():
 var hub:Node3D=load("res://h03_hub.tscn").instantiate()
 root.add_child(hub)
 hub.set_process(false)
 (hub.get("status") as Label).hide()
 hub.get_node("Player").process_mode=Node.PROCESS_MODE_DISABLED
 cam=hub.get_node("Player/Camera")
 g=hub.get("garage")
 g.purchased.connect(func(_a,_b,_c):completed+=1)
 ck("nine original reels",g.stations.size()==9)
 for station in g.stations:
  var h:Node3D=station.get_node("WorkshopV9")
  ck("four reachable cells above fixed garage grille",is_equal_approx(h.position.y,Garage.DEAD_BAY) and h.get_meta("stack_count")==4 and station.has_node("InactiveLowerGarageGrille"))
  ck("envelope follows newer art direction",is_equal_approx(station.get_node("CollisionShape3D").shape.size.y,3.108))
  ck("no control in grille",not station.get_node("InactiveLowerGarageGrille").has_node("H02Cross"))
 var paper:Node3D=g.stations[5]
 var paper_h:Node3D=paper.get_node("WorkshopV9")
 var sheet:=paper_h.find_child("H02_Scroll",true,false) as MeshInstance3D
 ck("original cream blueprint texture/all surfaces",sheet!=null and sheet.get_surface_override_material(0)==null and (sheet.get_active_material(0) as StandardMaterial3D).albedo_texture!=null)
 var card:Node3D=g.stations[0]
 var card_h:Node3D=card.get_node("WorkshopV9")
 aim(card)
 await shot("cards-top")
 check_ring(card_h,0)
 for index in range(4):
  await buy(card,"cards",index)
  check_ring(card_h,index+1)
  await shot("cards-ring-%02d"%(index+1))
 ck("half pitch lift",is_equal_approx(Garage.DEAD_BAY,Stack.STEP*.5))
 ck("all bottom grilles remain outside motion",card_h.get_meta("stack_count")==4 and card.get_node("InactiveLowerGarageGrille").position.y==0.0)
 aim(paper)
 ck("gold plaque fitted in paper station",paper_h.has_node("H02Cards01PhysicalSign/OriginalRelayArrayGoldEmblem"))
 await shot("white-paper-top")
 check_ring(paper_h,0)
 await buy(paper,"white-paper",0)
 check_ring(paper_h,1)
 if bad:print("H03_V15_QA FAIL")
 else:print("H03_V15_QA PASS moving cross four yellow stages full raised bay and original white paper")
 quit(2 if bad else 0)
