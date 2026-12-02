extends SubViewportContainer

const PALETTE := {
 "operator": Color(0.27,0.52,0.42),
 "engineer": Color(0.70,0.49,0.23),
 "medic": Color(0.68,0.75,0.74),
 "phantom": Color(0.34,0.28,0.53),
 "conductor": Color(0.30,0.54,0.66),
 "bastion": Color(0.48,0.38,0.30),
}
var viewport: SubViewport
var figure: Node3D
var visible_class: String=""
var visible_locked: bool=false

func _ready() -> void:
 custom_minimum_size=Vector2(184,142)
 size_flags_horizontal=Control.SIZE_SHRINK_CENTER
 mouse_filter=Control.MOUSE_FILTER_IGNORE
 stretch=true
 viewport=SubViewport.new()
 viewport.own_world_3d=true
 viewport.transparent_bg=true
 viewport.render_target_update_mode=SubViewport.UPDATE_ONCE
 add_child(viewport)
 resized.connect(refresh)
 var camera:=Camera3D.new()
 viewport.add_child(camera)
 camera.projection=Camera3D.PROJECTION_ORTHOGONAL
 camera.size=2.65
 camera.position=Vector3(2.6,1.8,4.2)
 camera.look_at(Vector3(0,0.98,0))
 camera.make_current()
 var light:=DirectionalLight3D.new()
 viewport.add_child(light)
 light.rotation_degrees=Vector3(-37,-34,0)
 var fill:=DirectionalLight3D.new()
 viewport.add_child(fill)
 fill.rotation_degrees=Vector3(-8,125,0)
 fill.light_energy=0.55
 fill.light_color=Color(0.71,0.88,1.0)

func refresh() -> void:
 viewport.render_target_update_mode=SubViewport.UPDATE_ONCE

func present(id: String,locked: bool) -> void:
 if visible_class==id and visible_locked==locked:
  return
 visible_class=id
 visible_locked=locked
 if is_instance_valid(figure):
  viewport.remove_child(figure)
  figure.queue_free()
 figure=Node3D.new()
 viewport.add_child(figure)
 var armor_color: Color=PALETTE[id] if not locked else Color(0.24,0.27,0.28)
 var fabric:=Color(0.17,0.20,0.23)
 var visor:=Color(0.41,0.87,0.92) if not locked else Color(0.37,0.40,0.42)
 var wide:=1.19 if id=="bastion" else (0.87 if id=="phantom" else 1.0)
 add_block(Vector3(0.62*wide,0.63,0.36),Vector3(0,1.24,0),armor_color)
 add_block(Vector3(0.38,0.38,0.39),Vector3(0,1.80,0),armor_color)
 add_block(Vector3(0.29,0.09,0.04),Vector3(0,1.82,0.21),visor)
 for side in [-1.0,1.0]:
  add_block(Vector3(0.19,0.53,0.26),Vector3(side*0.43*wide,1.23,0),fabric)
  add_block(Vector3(0.26*wide,0.20,0.36),Vector3(side*0.42*wide,1.47,0),armor_color)
  add_block(Vector3(0.24,0.60,0.27),Vector3(side*0.17,0.56,0),fabric)
  add_block(Vector3(0.24,0.18,0.41),Vector3(side*0.17,0.22,0.08),armor_color)
 match id:
  "engineer": add_block(Vector3(0.41,0.38,0.22),Vector3(0,1.36,-0.27),armor_color.lightened(0.18))
  "medic": add_block(Vector3(0.23,0.23,0.07),Vector3(0.12,1.29,0.20),Color(0.40,0.22,0.22))
  "conductor": add_block(Vector3(0.14,0.34,0.07),Vector3(0,1.29,0.20),visor)
  "bastion": add_block(Vector3(0.63,0.29,0.09),Vector3(0,1.32,0.22),armor_color.lightened(0.12))
  "phantom": add_block(Vector3(0.46,0.14,0.41),Vector3(0,1.59,0.02),fabric)
 refresh()

func add_block(dimensions: Vector3,point: Vector3,color: Color) -> void:
 var part:=MeshInstance3D.new()
 var shape:=BoxMesh.new()
 shape.size=dimensions
 part.mesh=shape
 var material:=StandardMaterial3D.new()
 material.albedo_color=color
 part.material_override=material
 figure.add_child(part)
 part.position=point
