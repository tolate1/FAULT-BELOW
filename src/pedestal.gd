extends StaticBody3D
var label: Label3D
var card: Node3D
var plate: MeshInstance3D
var time: float = 0.0
var hover_height: float=1.28
var model_kind: String=""
var detail: Node3D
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
 detail=Node3D.new()
 card.add_child(detail)
 label = Label3D.new()
 label.position.y = 2.0
 label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
 label.font_size = 28
 label.pixel_size = 0.0028
 label.outline_size = 4
 add_child(label)
func part(size: Vector3,pos: Vector3,color: Color) -> void:
 var mesh:=MeshInstance3D.new()
 var shape:=BoxMesh.new()
 shape.size=size
 mesh.mesh=shape
 var mat:=StandardMaterial3D.new()
 mat.albedo_color=color
 mesh.material_override=mat
 mesh.position=pos
 detail.add_child(mesh)
func rebuild_detail(kind: String) -> void:
 if model_kind==kind:
  return
 model_kind=kind
 for child in detail.get_children():
  detail.remove_child(child)
  child.queue_free()
 plate.visible=kind not in ["device","medical","bundle"] and not kind.begins_with("portable_")
 var dark:=Color(0.13,0.22,0.24)
 var light:=Color(0.79,0.87,0.84)
 match kind:
  "weapon":
   # A blueprint, not a second equipped weapon: engraved outline on both faces.
   for face in [-1,1]:
    var z: float=0.034*face
    part(Vector3(0.35,0.09,0.012),Vector3(-0.02,0.08,z),light)
    part(Vector3(0.12,0.033,0.012),Vector3(0.16,0.08,z),light)
    part(Vector3(0.075,0.16,0.012),Vector3(-0.06,-0.025,z),light)
    part(Vector3(0.36,0.014,0.012),Vector3(0,-0.24,z),light)
  "unknown":
   for face in [-1,1]:
    var z: float=0.034*face
    part(Vector3(0.22,0.048,0.012),Vector3(0,0.16,z),light)
    part(Vector3(0.048,0.18,0.012),Vector3(0.085,0.07,z),light)
    part(Vector3(0.11,0.048,0.012),Vector3(0.035,-0.02,z),light)
    part(Vector3(0.048,0.10,0.012),Vector3(0,-0.08,z),light)
    part(Vector3(0.05,0.05,0.012),Vector3(0,-0.21,z),light)
  "device","portable_turret":
   part(Vector3(0.57,0.10,0.45),Vector3(0,-0.28,0),dark)
   part(Vector3(0.19,0.30,0.19),Vector3(0,-0.10,0),Color(0.28,0.49,0.50))
   part(Vector3(0.34,0.24,0.34),Vector3(0,0.12,0),Color(0.25,0.68,0.66))
   part(Vector3(0.10,0.10,0.40),Vector3(0,0.12,-0.30),dark)
  "portable_barrier":
   part(Vector3(0.67,0.53,0.09),Vector3(0,0.04,0),Color(0.18,0.47,0.57))
   for side in [-1,1]:
    part(Vector3(0.06,0.57,0.13),Vector3(side*0.30,0.04,0),dark)
  "portable_scanner","portable_medic","portable_emp":
   var tint:=Color(0.24,0.8,0.64) if kind=="portable_scanner" else (Color(0.55,0.31,0.82) if kind=="portable_emp" else light)
   part(Vector3(0.48,0.10,0.48),Vector3(0,-0.23,0),dark)
   part(Vector3(0.29,0.40,0.29),Vector3.ZERO,tint)
   part(Vector3(0.47,0.10,0.18),Vector3(0,0.24,0),tint)
   if kind=="portable_medic":
    part(Vector3(0.20,0.055,0.02),Vector3(0,0,0.155),Color(0.65,0.15,0.16))
    part(Vector3(0.055,0.20,0.02),Vector3(0,0,0.155),Color(0.65,0.15,0.16))
  "medical","bundle":
   var color:=Color(0.73,0.81,0.70) if kind=="medical" else Color(0.58,0.46,0.26)
   part(Vector3(0.55,0.42,0.28),Vector3.ZERO,color)
   part(Vector3(0.24,0.07,0.10),Vector3(0,0.24,0),dark)
   for face in [-1,1]:
    var z: float=0.146*face
    if kind=="medical":
     part(Vector3(0.22,0.065,0.012),Vector3(0,0,z),dark)
     part(Vector3(0.065,0.22,0.012),Vector3(0,0,z),dark)
    else:
     part(Vector3(0.055,0.42,0.012),Vector3(-0.16,0,z),dark)
     part(Vector3(0.055,0.42,0.012),Vector3(0.16,0,z),dark)
  "card":
   for face in [-1,1]:
    part(Vector3(0.36,0.024,0.012),Vector3(0,0.26,0.034*face),dark)
    part(Vector3(0.29,0.014,0.012),Vector3(0,-0.26,0.034*face),dark)
const RARITY_COLORS=[Color(0.65,0.70,0.72),Color(0.35,0.75,0.48),Color(0.28,0.58,0.93),Color(0.66,0.36,0.88),Color(0.92,0.70,0.24)]
func present(text: String, kind: String,tier: int=-1) -> void:
 label.text = text
 card.visible = kind != "empty"
 rebuild_detail(kind)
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
 if has_meta("trade_display"):
  return
 time += delta
 var camera:=get_viewport().get_camera_3d()
 if is_instance_valid(camera):
  var distance:=camera.global_position.distance_to(label.global_position)
  label.pixel_size=clampf(distance*0.0012,0.0011,0.0038)
  label.visible=distance<9.5
 card.rotation.y = time*0.9
 card.position.y = hover_height+sin(time*2.0)*0.07
