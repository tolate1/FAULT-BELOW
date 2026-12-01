extends StaticBody3D
var label: Label3D
var card: Node3D
var plate: MeshInstance3D
var time: float = 0.0
func _ready() -> void:
 var base := MeshInstance3D.new()
 var cylinder := CylinderMesh.new()
 cylinder.top_radius = 0.55
 cylinder.bottom_radius = 0.58
 cylinder.height = 0.65
 base.mesh = cylinder
 base.position.y = 0.325
 var mat := StandardMaterial3D.new()
 mat.albedo_color = Color(0.25,0.34,0.35)
 base.material_override = mat
 add_child(base)
 var collision := CollisionShape3D.new()
 var shape := BoxShape3D.new()
 shape.size = Vector3(1.05,1.65,0.8)
 collision.shape = shape
 collision.position.y = 0.825
 add_child(collision)
 card = Node3D.new()
 card.position.y = 1.28
 add_child(card)
 plate = MeshInstance3D.new()
 var box := BoxMesh.new()
 box.size = Vector3(0.55,0.78,0.055)
 plate.mesh = box
 card.add_child(plate)
 label = Label3D.new()
 label.position.y = 2.0
 label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
 label.font_size = 28
 label.pixel_size = 0.0028
 label.outline_size = 4
 add_child(label)
const RARITY_COLORS=[Color(0.65,0.70,0.72),Color(0.35,0.75,0.48),Color(0.28,0.58,0.93),Color(0.66,0.36,0.88),Color(0.92,0.70,0.24)]
func present(text: String, kind: String,tier: int=-1) -> void:
 label.text = text
 card.visible = kind != "empty"
 var material := StandardMaterial3D.new()
 material.albedo_color = Color(0.25,0.62,0.85) if kind == "weapon" else Color(0.78,0.66,0.31)
 if kind=="device":
  material.albedo_color=Color(0.25,0.68,0.66)
 elif kind=="medical":
  material.albedo_color=Color(0.73,0.81,0.70)
 elif kind=="unknown":
  material.albedo_color=Color(0.45,0.32,0.44)
 elif tier>=0 and tier<RARITY_COLORS.size():
  material.albedo_color=RARITY_COLORS[tier]
 plate.material_override = material
func _process(delta: float) -> void:
 time += delta
 var camera:=get_viewport().get_camera_3d()
 if is_instance_valid(camera):
  var distance:=camera.global_position.distance_to(label.global_position)
  label.pixel_size=clampf(distance*0.0012,0.0011,0.0038)
 card.rotation.y = time*0.9
 card.position.y = 1.28+sin(time*2.0)*0.07
