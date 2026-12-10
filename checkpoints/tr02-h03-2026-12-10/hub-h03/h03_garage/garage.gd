extends Node
## H03 installer for the previously approved H02 hardware and archived inventory.
signal purchased(section: String, offer: String, cost: int)
signal notice(message: String)

const Style=preload("res://h03_garage/src/bunker_style.gd")
const XP=preload("res://h03_garage/src/h02_xp_showcase.gd")
const Payment=preload("res://h03_garage/src/h02_xp_payment.gd")
const Stack=preload("res://h03_garage/src/h02_card_cells.gd")
const Workshop=preload("res://h03_garage/src/workshop_assets.gd")
const Hardware=preload("res://h03_garage/src/h02_card_hardware.gd")
const Plaque=preload("res://h03_garage/src/h02_card_nameplate.gd")
const Offers=preload("res://h03_garage/src/offers.gd")
const DeckCard=preload("res://h03_garage/src/deck_card.gd")
const PapersPath="res://h03_garage/assets/papers/"
const RECEIPT=1.22
const RING_LEAD=.28
const DEAD_BAY=Stack.STEP*.5
const TURN=1.10
const PAPER_COUNTS=[9,9,8,8]
const DEMO_XP=8000

var graphics_brightness: float=.85
var graphics_shadows: bool=false
var wallet: int=DEMO_XP
var stations: Array[Node3D]=[]
var hovered: Node3D
var busy: Node3D

static func mount(host: Node, shell: Node3D) -> Node:
 var rig:=new()
 rig.name="GarageRuntime"
 host.add_child(rig)
 rig.install(shell)
 return rig

func install(shell: Node3D) -> void:
 var begin:=0
 for i in range(5):
  _station(shell,"cards_%02d"%(i+1),true,i,Offers.RESEARCH[i])
 for i in range(PAPER_COUNTS.size()):
  var end: int=begin+int(PAPER_COUNTS[i])
  _station(shell,"blueprints_%02d"%(i+1),false,i,Offers.PAPER_FILES.slice(begin,end))
  begin=end
 assert(stations.size()==9)

func _station(shell: Node3D, section: String, cards: bool, tier: int, ids: Array) -> void:
 var point:=shell.get_node_or_null(section) as Marker3D
 if point==null:
  push_error("H03 missing marker "+section)
  return
 var station:=StaticBody3D.new()
 station.name="ActiveReel"
 point.add_child(station)
 var collision:=CollisionShape3D.new()
 collision.name="CollisionShape3D"
 station.add_child(collision)
 var title: String="КАРТЫ" if cards else "ЧЕРТЕЖИ"
 Workshop.mount(station,title,cards,0.0,true)
 var h:=station.get_node("WorkshopV9") as Node3D
 h.scale=Vector3(.68,1.0,.76)
 h.position.y=DEAD_BAY
 _bottom_grille(station)
 var box:=collision.shape as BoxShape3D
 box.size=Vector3(1.38,2.85+DEAD_BAY,.73)
 collision.position=Vector3(0,box.size.y*.5,.045)
 _upper_header(h)
 var category:=h.get_node("Category") as Label3D
 category.text=title+" / %02d"%(tier+1)
 category.shaded=true
 category.outline_size=0
 category.modulate=Color("#b7ad88")
 XP.mount(self,station,h,cards,tier)
 if cards:
  Hardware.cradle(h,true)
 Plaque.fit(h,true,tier,not cards)
 h.get_node("Shutter").hide()
 var strip:=h.get_node("OfferLightStrip") as Node3D
 for child in strip.get_children():
  if child is Light3D:
   if str(child.name).begins_with("StripWash") and child.name!="StripWash2":
    child.hide()
   if not cards:
    child.light_specular=0.0
    child.light_energy*=.59
 if not cards:
  # Legacy badge fallback also uses warm yellow, with one lamp per purchase in this page.
  for lamp: MeshInstance3D in h.get_meta("badge_charge",[]):
   var m:=lamp.material_override.duplicate() as StandardMaterial3D
   m.albedo_color=Color("#694b21")
   m.emission=Color("#efb843")
   m.emission_energy_multiplier=.81
   lamp.material_override=m
 Stack.mount(h,ids.size())
 station.set_meta("section",section)
 station.set_meta("card",cards)
 station.set_meta("offer_ids",ids)
 station.set_meta("price",Offers.RESEARCH_COSTS[tier] if cards else Offers.PAPER_COSTS[tier])
 station.set_meta("active_index",0)
 stations.append(station)
 _refresh(station)

# Half a shutter pitch of extra height; the visible base stays purely decorative.
func _bottom_grille(station: Node3D) -> void:
 var bay:=Node3D.new()
 bay.name="InactiveLowerGarageGrille"
 station.add_child(bay)
 var back:=Style.bevel_panel(bay,Vector3(0,DEAD_BAY*.5,-.025),Vector3(1.36,DEAD_BAY,.69),.011,.005,Color("#2b2c26"),1)
 back.name="SolidBaseCasing"
 var inset:=Style.bevel_panel(bay,Vector3(0,.323,.325),Vector3(1.26,.536,.027),.009,.004,Color("#181a17"),1)
 inset.name="DarkStaticGrillePocket"
 for i in range(8):
  var y:=.101+float(i)*.070
  var slat:=Style.bevel_panel(bay,Vector3(0,y,.344),Vector3(1.22,.037,.036),.005,.002,Color("#3b3d33"),1)
  slat.name="FixedLowerSlat%02d"%i
  slat.rotation.x=-.30
 for side in [-1,1]:
  var rail:=Style.bevel_panel(bay,Vector3(side*.654,.323,.348),Vector3(.048,.566,.054),.006,.003,Color("#46483a"),1)
  rail.name="GrilleEdge"+str(side)
  for y in [.079,.57]:
   Style.bolt(bay,Vector3(side*.655,y,.38),.012,.008,Color("#55564b"))
 var sill:=Style.bevel_panel(bay,Vector3(0,.034,.348),Vector3(1.37,.063,.078),.008,.003,Color("#3a392e"),1)
 sill.name="GaragePlinthSill"

func _upper_header(housing: Node3D) -> void:
 var header:=Style.bevel_panel(housing,Vector3(0,2.691,-.037),Vector3(2.03,.22,.635),.030,.013,Color("#41443a"),1)
 header.name="V14UpperFoldedSteel"
 Style.bevel_panel(housing,Vector3(0,2.798,-.037),Vector3(2.05,.062,.652),.014,.008,Color("#656653"),1)

func _refresh(station: Node3D) -> void:
 var h:=station.get_node("WorkshopV9") as Node3D
 var offer_mount:=h.get_node("OfferWindow/Preview/OfferArt") as Node3D
 for old in offer_mount.get_children():
  offer_mount.remove_child(old)
  old.queue_free()
 var idx: int=station.get_meta("active_index")
 var ids: Array=station.get_meta("offer_ids")
 var active:=idx<ids.size()
 if active:
  var id: String=ids[idx]
  if station.get_meta("card"):
   var art:=DeckCard.new() as Node3D
   art.set("card_id",id)
   art.name="ApprovedCardArt"
   art.scale=Vector3.ONE*1.72
   art.position.z=.010
   offer_mount.add_child(art)
  else:
   var paper:=load(PapersPath+id) as PackedScene
   assert(paper!=null,"Missing original H02 blueprint "+id)
   if paper!=null:
    var art:=paper.instantiate() as Node3D
    art.name="ApprovedBlueprintArt"
    art.scale=Vector3.ONE*1.57
    art.position.z=.014
    offer_mount.add_child(art)
  station.set_meta("h02_cost",int(station.get_meta("price")))
 else:
  if station.has_meta("h02_cost"): station.remove_meta("h02_cost")
 station.set_meta("h02_balance",wallet)
 h.get_node("OfferWindow/Preview").visible=active
 Stack.set_row(h,idx)
 _badge(station,idx)
 XP.payment_visual(station,0.0,0.0,0)

func _badge(station: Node3D, index: int) -> void:
 var housing:=station.get_node("WorkshopV9") as Node3D
 if housing.has_meta("badge_lamps"):
  XP.badge_progress(station,index)
  return
 var lit:=0 if index==0 else posmod(index-1,4)+1
 var lamps: Array=housing.get_meta("badge_charge",[])
 for i in range(lamps.size()):
  (lamps[i] as MeshInstance3D).visible=i<lit

func credit_xp(amount: int) -> void:
 wallet=maxi(0,wallet+amount)

func _target(origin: Vector3,direction: Vector3) -> Node3D:
 for station in stations:
  if XP.cross_aimed(station,origin,direction): return station
 return null

func aim_at(origin: Vector3,direction: Vector3) -> void:
 var target:=_target(origin,direction)
 if target==hovered: return
 if is_instance_valid(hovered): XP.focus_visual(hovered,false)
 hovered=target
 if is_instance_valid(hovered) and busy==null: XP.focus_visual(hovered,true)

func try_interact(origin: Vector3,direction: Vector3) -> bool:
 var target:=_target(origin,direction)
 if target==null: return false
 if busy!=null: return true
 if not target.has_meta("h02_cost"):
  notice.emit("Секция пройдена")
  return true
 var quote:=int(target.get_meta("h02_cost"))
 if wallet<quote:
  notice.emit("Не хватает пробных XP")
  return true
 buy_demo(target)
 return true

func buy_demo(station: Node3D) -> bool:
 if busy!=null or not stations.has(station) or not station.has_meta("h02_cost"): return false
 var cost: int=station.get_meta("h02_cost")
 if wallet<cost: return false
 busy=station
 var duration: float=Payment.seconds_for(cost)
 var watcher:=Payment.new()
 watcher.begin(station,"interact",{"cost":cost})
 var t:=create_tween()
 t.tween_method(func(r:float):
  watcher.elapsed=r*duration
  var ratio:float=watcher.ratio()
  if watcher.consume_beat(): XP.click_sound(station)
  XP.payment_visual(station,ratio,watcher.pulse(),watcher.credited(),false,watcher.lamp_fill(),wallet)
 ,0.0,1.0,duration)
 t.tween_callback(func():
  wallet-=cost
  XP.payment_visual(station,1.0,0.0,cost,true,1.0,wallet)
  XP.click_sound(station,true)
 )
 t.tween_interval(RECEIPT-RING_LEAD)
 t.tween_callback(func(): _badge(station,int(station.get_meta("active_index"))+1))
 t.tween_interval(RING_LEAD)
 t.tween_callback(func():
  var h:=station.get_node("WorkshopV9") as Node3D
  var before: int=station.get_meta("active_index")
  var ids: Array=station.get_meta("offer_ids")
  XP.focus_visual(station,false)
  XP.capture_outgoing_face(station)
  Stack.begin(h,before+1)
  station.set_meta("active_index",before+1)
  _refresh(station)
  purchased.emit(str(station.get_meta("section")),str(ids[before]),cost)
 )
 t.tween_method(func(r:float): XP.cassette_pose(station,r),0.0,1.0,TURN)
 t.tween_callback(func():
  busy=null
 )
 return true
