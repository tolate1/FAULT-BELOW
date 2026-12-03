extends RefCounted

const BAY=preload("res://assets/core/workshop/WorkshopBay.glb")
const SLAT=preload("res://assets/core/workshop/WorkshopSlat.glb")
const BUTTON=preload("res://assets/core/workshop/WorkshopXPButton.glb")
const CARDS=preload("res://assets/core/workshop/WorkshopBadgeCards.glb")
const PRINTS=preload("res://assets/core/workshop/WorkshopBadgePrints.glb")
const LANE=preload("res://assets/core/sorting07/Sorting07-Lane.glb")
const CRT=preload("res://assets/core/sorting07/crt_workstation.glb")
const CRATE=preload("res://assets/core/sorting07/industrial_crate.glb")
const Art=preload("res://src/first_arena_art.gd")

static func model(parent: Node3D, scene: PackedScene, at: Vector3) -> Node3D:
 var visual: Node3D=scene.instantiate()
 parent.add_child(visual)
 visual.position=at
 return visual

static func workshop(station: StaticBody3D, cards: bool) -> void:
 for child in station.get_children():
  if child is Node3D and not child is CollisionShape3D:
   child.hide()
 var collision: CollisionShape3D=station.get_child(1)
 var shape:=BoxShape3D.new()
 shape.size=Vector3(2.07,2.99,0.82)
 collision.shape=shape
 collision.position=Vector3(0,0.80,0.035 if not cards else -0.035)
 var housing:=model(station,BAY,Vector3.DOWN*station.position.y)
 housing.name="WorkshopV9"
 housing.rotation.y=PI if cards else 0.0
 model(housing,BUTTON,Vector3.ZERO)
 model(housing,CARDS if cards else PRINTS,Vector3(0,0,0.36))
 var shutter:=Node3D.new()
 shutter.name="Shutter"
 housing.add_child(shutter)
 for i in range(9):
  var slat:=model(shutter,SLAT,Vector3(0,0.19+float(i)*0.135,0.388))
  slat.rotation.x=-0.27
 var panel_size:=Vector3(0.262,0.415,0.019) if cards else Vector3(0.415,0.262,0.019)
 var stock:=Art.block(housing,Vector3(-0.44,2.22,0.268),panel_size,Color(0.29,0.38,0.38))
 stock.name="ReplaceableOfferFace"
 var offer:=Art.plate(housing,"",Vector3(0.27,2.55,0.445),0.087,Color(0.87,0.90,0.78))
 offer.name="LiveOffer"
 offer.width=630
 offer.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 var price:=Art.plate(housing,"",Vector3(0.53,2.22,0.400),0.107,Color(0.91,0.91,0.67))
 price.name="LivePrice"
 var balance:=Art.plate(housing,"",Vector3(-0.18,1.99,0.400),0.079,Color(0.73,0.86,0.78))
 balance.name="LiveBalance"
 station.set_meta("workshop_v9",housing)

static func workshop_state(station: Node3D, title: String, cost: int, xp: int, available: bool) -> void:
 if not station.has_meta("workshop_v9"):
  return
 var housing: Node3D=station.get_meta("workshop_v9")
 var title_label: Label3D=housing.get_node("LiveOffer")
 var price: Label3D=housing.get_node("LivePrice")
 var balance: Label3D=housing.get_node("LiveBalance")
 title_label.text=title
 price.text=("%d XP"%cost) if cost>=0 else "—"
 balance.text="XP %d"%xp
 housing.get_node("Shutter").visible=not available
 housing.get_node("ReplaceableOfferFace").visible=available and cost>=0

static func sorting_prop(parent: Node3D, asset: PackedScene, local_y: float=0.0) -> void:
 var visual:=model(parent,asset,Vector3.UP*local_y)
 # Keep the near face readable without globally dropping trilinear filtering or mipmaps.
 var meshes:=visual.find_children("*","MeshInstance3D",true,false)
 if visual is MeshInstance3D:
  meshes.push_front(visual)
 for renderer: MeshInstance3D in meshes:
  for i in range(renderer.mesh.get_surface_count()):
   var original:=renderer.get_active_material(i) as BaseMaterial3D
   if original==null or (original.albedo_texture==null and original.emission_texture==null):
    continue
   var material:=original.duplicate() as BaseMaterial3D
   material.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
   renderer.set_surface_override_material(i,material)
