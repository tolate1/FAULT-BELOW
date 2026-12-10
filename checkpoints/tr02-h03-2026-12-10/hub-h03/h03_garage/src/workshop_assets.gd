extends RefCounted
## Existing V9 workshop art from codex/core-asset-integration.
const BAY=preload("res://h03_garage/assets/core/workshop/WorkshopBay.glb")
const H02_REEL_BAY=preload("res://h03_garage/assets/h02/h02_reel_shell.glb")
const SLAT=preload("res://h03_garage/assets/core/workshop/WorkshopSlat.glb")
const XP_BUTTON=preload("res://h03_garage/assets/core/workshop/WorkshopXPButton.glb")
const CARD_BADGE=preload("res://h03_garage/assets/core/workshop/WorkshopBadgeCards.glb")
const PRINT_BADGE=preload("res://h03_garage/assets/core/workshop/WorkshopBadgePrints.glb")
const SCALE:=0.68
const Style=preload("res://h03_garage/src/bunker_style.gd")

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

const H02_CARD_SCALE := 1.72

static func preview_window(housing: Node3D, cards: bool, h02_offer: bool=false) -> void:
 # The bay itself is the frame. Put one physical prop inside the recess.
 # No screen, backing plate, offer text, price or status attached to the face.
 var window:=Node3D.new()
 window.name="OfferWindow"
 housing.add_child(window)
 window.position=Vector3(-0.355,2.218,0.358)
 var preview:=Node3D.new()
 preview.name="Preview"
 window.add_child(preview)
 var mount_prop:=Node3D.new()
 mount_prop.name="OfferArt"
 preview.add_child(mount_prop)
 if cards and h02_offer: mount_prop.position.x=.045
 mount_prop.rotation.z=0.035 if cards else -0.024

static func mount(body: StaticBody3D, group: String, cards: bool, yaw: float, custom_offer: bool=false) -> void:
 # Visual meshes have no additional physics bodies. Interaction stays on the station.
 body.rotation.y=yaw
 body.set_meta("front_yaw",yaw)
 var collision:=body.get_node("CollisionShape3D") as CollisionShape3D
 var shape:=BoxShape3D.new()
 shape.size=Vector3(2.07,3.00,0.86)*SCALE
 collision.shape=shape
 collision.position.y=shape.size.y*0.5-body.position.y
 var housing:=instance(body,H02_REEL_BAY if custom_offer else BAY,Vector3.DOWN*body.position.y)
 housing.name="WorkshopV9"
 housing.scale=Vector3.ONE*SCALE
 if not custom_offer:
  instance(housing,XP_BUTTON)
 instance(housing,CARD_BADGE if cards else PRINT_BADGE,Vector3(0,0,0.36)).name="CategoryBadge"
 if not custom_offer:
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
