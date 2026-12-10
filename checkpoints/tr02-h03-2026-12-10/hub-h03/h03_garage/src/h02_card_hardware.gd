extends RefCounted
## Physical fixtures only. Do not fork the research logic or alter the axle.
const CradlePath := "res://h03_garage/assets/h02/cradle/H02_Card_Display_Cradle_R3.glb"
const SealedCradlePath := "res://h03_garage/assets/h02/cradle/H02_Card_Display_Cradle_Sealed.glb"
const AislePath := "res://h03_garage/assets/h02/aisle_sign/H02_Cards_Aisle_Sign_R3.glb"

static func make(path: String, parent: Node3D, id: String) -> Node3D:
 if not ResourceLoader.exists(path):
  return null
 var art:=load(path) as PackedScene
 if art==null:
  return null
 var node:=art.instantiate() as Node3D
 if node==null:
  return null
 node.name=id
 parent.add_child(node)
 return node

static func cradle(housing: Node3D, rolling: bool=false) -> void:
 var cassette:=housing.get_node_or_null("H02Cassette") as Node3D
 if cassette==null:
  return
 var file:=SealedCradlePath if rolling and ResourceLoader.exists(SealedCradlePath) else CradlePath
 var insert:=make(file,cassette,"H02BeigeCardCradle")
 if insert==null:
  return
 insert.position=Vector3(-.355,2.218,.24)
 # A closer, brighter powder-coated insert needs a broad bounce, not
 # the intense point spill used to lift the old recessed dark panel.
 var diffuser:=housing.get_node_or_null("OfferLightStrip") as Node3D
 if diffuser!=null:
  var bounce:=diffuser.get_node_or_null("CabinetBounce") as SpotLight3D
  if bounce!=null: bounce.light_energy*=.58
  var ret:=diffuser.get_node_or_null("CabinetReturn") as OmniLight3D
  if ret!=null:
   ret.position.x=-.28
   ret.position.z+=.18
   ret.light_energy*=.36
  for i in range(5):
   var wash:=diffuser.get_node_or_null("StripWash%d"%i) as SpotLight3D
   if wash!=null: wash.light_energy*=.62

 for name in ["DarkCassettePocket","FoldedItemTray"]:
  var legacy:=cassette.get_node_or_null(name) as Node3D
  if legacy!=null:
   legacy.hide()
 for name in ["OfferClipL","OfferClipR"]:
  var clip:=housing.get_node_or_null("OfferWindow/Preview/"+name) as Node3D
  if clip!=null:
   clip.hide()

static func aisle(shell: Node3D, ru: bool) -> bool:
 var sign:=make(AislePath,shell,"H02CardsAislePhysicalSign")
 if sign==null:
  return false
 sign.position=Vector3(-10.567,2.48,1.26)
 sign.rotation.y=PI*.5
 # A small bounced key confines the legibility lift to the badge, not the aisle.
 var relief_light:=SpotLight3D.new()
 relief_light.name="AisleBadgeReadability"
 sign.add_child(relief_light)
 relief_light.position=Vector3(-.44,.19,.32)
 relief_light.look_at(sign.to_global(Vector3(-.58,.0,.052)),Vector3.UP)
 relief_light.light_color=Color("#efddc1")
 relief_light.light_energy=.24
 relief_light.light_specular=0.0
 relief_light.spot_range=.68
 relief_light.spot_angle=32
 relief_light.spot_attenuation=1.6
 relief_light.spot_angle_attenuation=1.45
 relief_light.shadow_enabled=false

 for name in ["TitleRu","TitleEn"]:
  var letters:=sign.find_child(name,true,false) as Node3D
  if letters!=null:
   letters.visible=(name=="TitleRu")==ru
 return true
