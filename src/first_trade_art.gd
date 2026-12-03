extends Node3D

const Art=preload("res://src/first_arena_art.gd")
const Layout=preload("res://src/floor_layout.gd")
const Shop=preload("res://src/shop.gd")
const Catalog=preload("res://src/card_catalog.gd")
const Effects=preload("res://src/effects.gd")
const Weapon=preload("res://src/weapon.gd")
const Devices=preload("res://src/device_catalog.gd")
const Locale=preload("res://src/ui_locale.gd")
const RUBBER=Color(0.12,0.17,0.17)
const ENAMEL=Color(0.34,0.43,0.40)
const CREAM=Color(0.67,0.64,0.51)
const METAL=Color(0.21,0.28,0.28)
const GREEN=Color(0.51,0.73,0.60)
const AMBER=Color(0.84,0.58,0.31)
const GREY=Color(0.42,0.46,0.44)
var offers: Array[Dictionary]=[]
var reroll_plate: Label3D
var signs: Array[Label3D]=[]
var previous: Array=[]
var three_lot_layout:=false
var shop_origin:=Vector3.ZERO

static func tr_source(source: String) -> String:
 return Locale.message(TranslationServer.get_locale(),source)

static func drum(parent: Node3D, pos: Vector3, top: float, base: float, height: float, color: Color) -> MeshInstance3D:
 var mesh:=CylinderMesh.new()
 mesh.top_radius=top
 mesh.bottom_radius=base
 mesh.height=height
 mesh.radial_segments=32
 var instance:=MeshInstance3D.new()
 instance.mesh=mesh
 instance.material_override=Art.matte(color)
 parent.add_child(instance)
 instance.position=pos
 return instance

func arrange(layout: Layout) -> void:
 var shop:=layout.center(5)
 shop_origin=shop
 Art.block(self,shop+Vector3(0,0.016,-0.6),Vector3(10.7,0.026,9.2),RUBBER)
 for side in [-1,1]:
  Art.block(self,shop+Vector3(side*5.28,0.034,-0.6),Vector3(0.082,0.013,9.1),CREAM)
 Art.block(self,shop+Vector3(0,3.48,-3.76),Vector3(10.5,0.29,1.03),METAL)
 for x in [-3.65,0.0,3.65]:
  Art.marker(self,shop+Vector3(x,3.31,-3.76),Vector3(2.85,0.027,0.14),Color(0.78,0.83,0.70))
 var light:=OmniLight3D.new()
 light.light_color=Color(0.96,0.91,0.72)
 light.light_energy=1.25
 light.omni_range=9
 add_child(light)
 light.position=shop+Vector3(0,3.05,-2.65)
 var register:=Node3D.new()
 add_child(register)
 register.position=shop+Vector3(0,0,-4.0)
 Art.block(register,Vector3(0,2.86,0.35),Vector3(3.35,0.43,0.095),METAL)
 signs.append(Art.plate(register,"",Vector3(0,2.86,0.403),0.27))
 for edge in layout.links:
  for room in [5,6]:
   if room not in [edge.x,edge.y]:
    continue
   var origin: int=edge.y if room==edge.x else edge.x
   if room==5 and origin==1:
    continue # The extraction room already marks this doorway.
   var direction: Vector3=(layout.center(room)-layout.center(origin)).normalized()
   var half: Vector2=layout.module(origin).half
   var sign:=Node3D.new()
   add_child(sign)
   sign.position=layout.center(origin)+direction*((half.x if absf(direction.x)>0.5 else half.y)-0.24)
   sign.rotation.y=atan2(-direction.x,-direction.z)
   Art.block(sign,Vector3(0,3.19,0),Vector3(3.0,0.39,0.10),METAL)
   Art.marker(sign,Vector3(-1.28,3.19,0.07),Vector3(0.115,0.085,0.028),AMBER if room==5 else GREEN)
   var label:=Art.plate(sign,"",Vector3(0,3.19,0.057),0.22)
   label.set_meta("legend","Fortune wheel" if room==6 else "Supplies")
   signs.append(label)

static func present_drum(stand: Node3D) -> void:
 stand.get_child(0).hide()
 drum(stand,Vector3(0,0.075,0),0.66,0.69,0.15,METAL)
 drum(stand,Vector3(0,0.49,0),0.60,0.65,0.83,ENAMEL)
 drum(stand,Vector3(0,0.80,0),0.64,0.64,0.055,METAL)
 var ring:=TorusMesh.new()
 ring.inner_radius=0.54
 ring.outer_radius=0.67
 ring.rings=24
 ring.ring_segments=10
 var marker:=MeshInstance3D.new()
 marker.mesh=ring
 marker.material_override=Art.matte(GREEN,0.43)
 stand.add_child(marker)
 marker.position.y=0.925
 for x in [-0.20,0.20]:
  Art.block(stand,Vector3(x,0.39,0.604),Vector3(0.048,0.46,0.014),CREAM)

func dress_offer(stand: Node3D, face_forward: bool, route:=false) -> void:
 if route:
  three_lot_layout=true
  present_drum(stand)
  stand.set_meta("trade_display",true)
  stand.label.hide()
  stand.card.position.y=1.63
  var face:=Art.block(stand,Vector3(0,1.08,0.46),Vector3(1.06,0.32,0.062),RUBBER)
  var title:=Art.plate(stand,"",Vector3(0,2.13,0.06),0.119)
  title.width=650
  title.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
  var price:=Art.plate(face,"",Vector3(0,0,0.036),0.19)
  var pilot:=Art.marker(stand,Vector3(0,0.945,0.655),Vector3(0.25,0.024,0.029),GREEN)
  offers.append({"stand":stand,"title":title,"price":price,"clip":pilot})
  return
 stand.set_meta("trade_display",true)
 stand.get_child(0).hide()
 stand.card.hide()
 stand.label.hide()
 var rack:=Node3D.new()
 stand.add_child(rack)
 rack.rotation.y=0.0 if face_forward else PI
 drum(rack,Vector3(0,0.075,0),0.53,0.55,0.15,METAL)
 drum(rack,Vector3(0,0.35,0),0.43,0.50,0.42,ENAMEL)
 drum(rack,Vector3(0,0.588,0),0.52,0.52,0.09,CREAM)
 var sleeve:=Art.block(rack,Vector3(0,1.198,0.07),Vector3(0.87,0.66,0.045),METAL)
 var face:=Art.block(sleeve,Vector3(0,0,0.027),Vector3(0.79,0.58,0.018),RUBBER)
 Art.block(rack,Vector3(0,0.74,-0.025),Vector3(0.105,0.24,0.10),METAL)
 var clip:=Art.marker(sleeve,Vector3(0,0.278,0.043),Vector3(0.62,0.022,0.012),GREEN)
 var title:=Art.plate(face,"",Vector3(0,0.064,0.01),0.087)
 title.width=545
 title.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 var price:=Art.plate(face,"",Vector3(0,-0.183,0.01),0.112)
 var back:=Art.plate(sleeve,"",Vector3(0,0,-0.027),0.106)
 back.rotation.y=PI
 back.width=480
 back.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 offers.append({"face":face,"title":title,"price":price,"clip":clip,"back":back})

func dress_reroll(body: Node3D) -> void:
 body.get_child(0).hide()
 body.get_child(2).hide()
 Art.block(body,Vector3(0,-0.35,0),Vector3(0.91,0.67,0.60),METAL)
 Art.block(body,Vector3(0,0.17,0),Vector3(1.12,0.46,0.67),ENAMEL)
 drum(body,Vector3(-0.30,0.43,0),0.19,0.21,0.15,CREAM)
 Art.block(body,Vector3(-0.30,0.53,0),Vector3(0.056,0.16,0.048),METAL)
 Art.block(body,Vector3(-0.23,0.63,0),Vector3(0.22,0.061,0.057),CREAM)
 Art.block(body,Vector3(0,0.1,-0.342),Vector3(0.97,0.29,0.035),RUBBER)
 reroll_plate=Art.plate(body,"",Vector3(0,0.1,-0.365),0.093)
 reroll_plate.rotation.y=PI

func dress_service(body: Node3D, id: String) -> void:
 var chassis:=body.get_child(0) as MeshInstance3D
 var skin:=Art.matte(METAL)
 chassis.material_override=skin
 var rack:=Node3D.new()
 body.add_child(rack)
 rack.rotation.y=PI*0.5 if id=="armory" else -PI*0.5
 Art.block(rack,Vector3(0,0.643,0),Vector3(0.83,0.145,1.33),ENAMEL)
 Art.block(rack,Vector3(0,0.32,0.67),Vector3(0.66,0.37,0.054),RUBBER)
 Art.block(rack,Vector3(0,-0.27,0.663),Vector3(0.675,0.19,0.055),ENAMEL)
 for x in [-0.322,0.322]:
  Art.block(rack,Vector3(x,-0.14,0.663),Vector3(0.05,0.54,0.067),CREAM)
 var panel:=Art.plate(rack,"",Vector3(0,0.32,0.702),0.095)
 panel.set_meta("legend",{"armory":"Armory","armor":"Armor counter","grenades":"Grenade counter"}[id])
 signs.append(panel)

static func offer_title(offer: Dictionary) -> String:
 match offer.kind:
  "weapon": return tr_source(Weapon.DATA[offer.id][0])
  "card": return tr_source(Catalog.DATA[offer.id][0])
  "mystery": return tr_source(Catalog.DATA[offer.id][0]) if offer.get("revealed",false) else tr_source("Unknown card")
  "device": return tr_source(Devices.spec(offer.id)[0])
  "bundle": return tr_source("Supply bundle")
  "medical": return tr_source("Medical kit")
 return tr_source("No stock")

static func unavailable(offer: Dictionary, model: Shop, full: bool) -> String:
 if offer.sold:
  return "SOLD"
 if offer.kind=="empty":
  return "Research required"
 if offer.kind=="medical" and full:
  return "Full health"
 if offer.kind=="device" and model.run.portable_charges>=1:
  return "Inventory full"
 if offer.kind in ["card","mystery"] and not Catalog.can_add(model.run.cards,offer.id):
  # Do not reveal the identity or stacking status of a concealed card.
  if offer.kind=="card" or offer.get("revealed",false):
   return "Copy limit reached"
 if model.run.credits<Effects.price(model.run,int(offer.price)):
  return "Insufficient credits"
 return ""

func sync(model: Shop, full: bool, force: bool=false) -> void:
 var stamp: Array=[model.run.credits,full,model.run.portable_charges,TranslationServer.get_locale()]
 if not force and previous==stamp:
  return
 previous=stamp
 for label in signs:
  label.text=tr_source(label.get_meta("legend","Supply counter")).to_upper()
 var displayed: Array[int]=[]
 if three_lot_layout:
  for i in range(model.offers.size()):
   if model.offers[i].kind!="empty" and displayed.size()<3:
    displayed.append(i)
  for i in range(model.offers.size()):
   if i not in displayed and displayed.size()<3:
    displayed.append(i)
 for i in range(offers.size()):
  var art:=offers[i]
  var offer:=model.offers[i]
  if three_lot_layout:
   var stand: Node3D=art.stand
   var slot:=displayed.find(i)
   stand.visible=slot>=0
   stand.get_child(1).set_deferred("disabled",slot<0)
   if slot<0:
    continue
   stand.position=shop_origin+Vector3((slot-1)*2.42,0,-4.10)
   stand.present("", "empty" if offer.sold else ("weapon" if offer.kind=="weapon" else "unknown" if offer.kind=="mystery" and not offer.get("revealed",false) else "card"))
  var reason:=unavailable(offer,model,full)
  var quoted: String="%d CR"%Effects.price(model.run,int(offer.price))
  art.title.text=offer_title(offer) if not offer.sold else tr_source("SOLD")
  art.price.text=tr_source(reason) if not reason.is_empty() and reason!="Insufficient credits" else quoted
  if offer.sold:
   art.price.text="—"
  if not three_lot_layout:
   art.back.text=art.title.text+"\n"+art.price.text
  var color:=GREEN if reason.is_empty() else (AMBER if reason=="Insufficient credits" else GREY)
  art.price.modulate=color
  art.clip.albedo_color=color
  art.clip.emission=color
  art.clip.emission_enabled=reason.is_empty()
 reroll_plate.text=tr_source("Reroll")+"\n"+("%d CR"%model.reroll_cost() if model.run.location_level>=3 else tr_source("Locked"))
