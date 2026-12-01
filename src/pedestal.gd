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
 label.font_size = 32
 label.pixel_size = 0.006
 label.outline_size = 6
 add_child(label)
func present(text: String, kind: String) -> void:
 label.text = text
 card.visible = kind != "empty"
 var material := StandardMaterial3D.new()
 material.albedo_color = Color(0.25,0.62,0.85) if kind == "weapon" else Color(0.78,0.66,0.31)
 plate.material_override = material
func _process(delta: float) -> void:
 time += delta
 card.rotation.y = time*0.9
 card.position.y = 1.28+sin(time*2.0)*0.07
