extends StaticBody3D
const Run=preload("res://src/run_state.gd")
const Effects=preload("res://src/effects.gd")
const Catalog=preload("res://src/card_catalog.gd")
var room_id: int=0
var reward: String="ammo"
var claimed: bool=false
var card_id: String="damage"
var label: Label3D
var lid: MeshInstance3D
func block(size: Vector3,pos: Vector3,color: Color) -> MeshInstance3D:
 var mesh:=MeshInstance3D.new()
 var shape:=BoxMesh.new()
 shape.size=size
 mesh.mesh=shape
 var mat:=StandardMaterial3D.new()
 mat.albedo_color=color
 mesh.material_override=mat
 add_child(mesh)
 mesh.position=pos
 return mesh
func _ready() -> void:
 block(Vector3(1.2,0.65,0.8),Vector3.UP*0.325,Color(0.22,0.31,0.29))
 lid=block(Vector3(1.24,0.18,0.85),Vector3.UP*0.72,Color(0.53,0.60,0.39))
 var shape:=BoxShape3D.new()
 shape.size=Vector3(1.24,1.35,0.85)
 var collider:=CollisionShape3D.new()
 collider.shape=shape
 collider.position.y=0.675
 add_child(collider)
 label=Label3D.new()
 label.position.y=1.5
 label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
 label.font_size=36
 label.pixel_size=0.007
 label.text="REWARD CACHE"
 add_child(label)
func claim(state: Run) -> Dictionary:
 if claimed:
  return {}
 claimed=true
 var result: Dictionary={"heal":0,"ammo":0,"text":""}
 match reward:
  "credits":
   state.credits+=40
   result.text="+40 CR"
  "card":
   if Catalog.add(state.cards,card_id):
    result.text="Card: "+str(Catalog.DATA[card_id][0])
   else:
    state.credits+=25
    result.text="Card at limit: +25 CR"
  _:
   result.heal=15
   result.ammo=24
   result.text="+15 HP / +24 ammo"
 lid.rotation.x=-0.7
 lid.position.y=0.95
 label.text="EMPTY"
 return result
