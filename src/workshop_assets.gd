extends RefCounted
## Existing V9 workshop art from codex/core-asset-integration.
const BAY=preload("res://assets/core/workshop/WorkshopBay.glb")
const SLAT=preload("res://assets/core/workshop/WorkshopSlat.glb")
const XP_BUTTON=preload("res://assets/core/workshop/WorkshopXPButton.glb")
const CARD_BADGE=preload("res://assets/core/workshop/WorkshopBadgeCards.glb")
const PRINT_BADGE=preload("res://assets/core/workshop/WorkshopBadgePrints.glb")
const SCALE:=0.68
const Style=preload("res://src/bunker_style.gd")

static func instance(parent: Node3D, packed: PackedScene, offset: Vector3=Vector3.ZERO) -> Node3D:
 var visual: Node3D=packed.instantiate()
 parent.add_child(visual)
 visual.position=offset
 return visual

static func plate(parent: Node3D, id: String, text: String, at: Vector3, size: float, tint: Color) -> Label3D:
 var label:=Label3D.new()
 label.name=id
 label.text=text
 label.position=at
 label.modulate=tint
 label.font_size=42
 label.pixel_size=size/42.0
 label.outline_size=3
 label.outline_modulate=Color("#292a21")
 parent.add_child(label)
 return label

static func preview_window(housing: Node3D, cards: bool) -> void:
 # The bay itself is the frame. Put one physical prop inside the recess.
 # No screen, backing plate, offer text, price or status attached to the face.
 var window:=Node3D.new()
 window.name="OfferWindow"
 housing.add_child(window)
 window.position=Vector3(-0.355,2.218,0.358)
 var preview:=Node3D.new()
 preview.name="Preview"
 window.add_child(preview)
 var paper:=Color("#cdc092") if cards else Color("#517582")
 var ink:=Color("#65533a") if cards else Color("#b4d2cc")
 var size:=Vector2(0.172,0.246) if cards else Vector2(0.352,0.233)
 var mount_prop:=Node3D.new()
 preview.add_child(mount_prop)
 mount_prop.rotation.z=0.035 if cards else -0.024
 var sheet:=Style.bevel_panel(mount_prop,Vector3.ZERO,Vector3(size.x,size.y,0.012),0.012,0.003,paper)
 sheet.name="Card" if cards else "Blueprint"
 for x in [-1,1]:
  for y in [-1,1]:
   Style.mesh(mount_prop,Vector3(x*(size.x*0.5-0.016),y*(size.y*0.5-0.018),0.008),Vector3(0.021,0.009,0.004),ink)
 if cards:
  Style.mesh(mount_prop,Vector3(0,0.016,0.007),Vector3(0.083,0.096,0.005),ink)
  Style.mesh(mount_prop,Vector3(0,0.016,0.011),Vector3(0.067,0.080,0.005),paper)
  Style.mesh(mount_prop,Vector3(0,0.016,0.016),Vector3(0.042,0.041,0.005),ink)
 else:
  # An abstract dossier mark, not a component drawing.
  Style.mesh(mount_prop,Vector3(-0.02,0.022,0.008),Vector3(0.166,0.032,0.006),ink)
  Style.mesh(mount_prop,Vector3(0.066,0.025,0.008),Vector3(0.077,0.016,0.006),ink)
  var grip:=Style.mesh(mount_prop,Vector3(-0.026,-0.011,0.008),Vector3(0.026,0.047,0.006),ink)
  grip.rotation.z=-0.20
 for row in range(2):
  Style.mesh(mount_prop,Vector3(0,-0.062-0.019*row,0.008),Vector3(size.x*(0.47-0.11*row),0.005,0.004),ink)
 for x in [-1,1]:
  Style.mesh(preview,Vector3(x*(size.x*0.5-0.025),-size.y*0.5-0.006,0.013),Vector3(0.026,0.020,0.043),Color("#585648"))

static func mount(body: StaticBody3D, group: String, cards: bool, yaw: float) -> void:
 # Visual meshes have no additional physics bodies. Interaction stays on the station.
 for child in body.get_children():
  if child is VisualInstance3D:
   child.hide()
 body.rotation.y=yaw
 body.set_meta("front_yaw",yaw)
 var collision:=body.get_child(1) as CollisionShape3D
 var shape:=BoxShape3D.new()
 shape.size=Vector3(2.07,3.00,0.86)*SCALE
 collision.shape=shape
 collision.position.y=shape.size.y*0.5-body.position.y
 var housing:=instance(body,BAY,Vector3.DOWN*body.position.y)
 housing.name="WorkshopV9"
 housing.scale=Vector3.ONE*SCALE
 instance(housing,XP_BUTTON)
 instance(housing,CARD_BADGE if cards else PRINT_BADGE,Vector3(0,0,0.36))
 preview_window(housing,cards)
 var shutter:=Node3D.new()
 shutter.name="Shutter"
 housing.add_child(shutter)
 for i in range(9):
  var slat:=instance(shutter,SLAT,Vector3(0,0.19+i*0.135,0.388))
  slat.rotation.x=-0.27
 plate(housing,"Category",group+" / 01",Vector3(0.24,2.77,0.455),0.108,Color("#f4e6cd"))

static func set_state(body: Node3D, available: bool, has_offer: bool) -> void:
 var housing:=body.get_node_or_null("WorkshopV9") as Node3D
 if housing==null:
  return
 (housing.get_node("Shutter") as Node3D).visible=not available
 (housing.get_node("OfferWindow/Preview") as Node3D).visible=available and has_offer
