extends RefCounted

const PATH="res://assets/interactive/"
const STATIONS={
 -1:"deployment",-3:"reroll",-5:"cleanser",-6:"cache",-8:"character",-9:"research",
 -23:"decline",105:"research",106:"research",107:"archive",108:"training",
 -900:"access_key",-901:"reserve",-903:"reserve",
}
const OFFERS={
 "unknown":"mystery_offer","medical":"medical_offer","bundle":"ammo_pickup",
 "portable_scanner":"portable_scanner","portable_medic":"portable_medic",
 "portable_barrier":"portable_barrier","portable_emp":"portable_emp","portable_turret":"portable_turret",
}
const LEAF: Array[String]=["Door leaf","Kick panel"]

static func mount(parent: Node3D,id: String,space: AABB,yaw: float=0.0,parts: Array[String]=[],stretch: bool=false) -> Node3D:
 var scene:=load(PATH+id+".glb") as PackedScene
 var visual:=scene.instantiate() as Node3D
 var meshes:=visual.find_children("*","MeshInstance3D",true,false)
 var basis:=Basis(Vector3.UP,yaw)
 var bounds:=AABB()
 var has_mesh:=false
 for mesh: MeshInstance3D in meshes:
  var keep:=parts.is_empty()
  for prefix in parts:
   if String(mesh.name).begins_with(prefix):
    keep=true
    break
  if not keep:
   mesh.hide()
   continue
  var transform:=mesh.transform
  var ancestor:=mesh.get_parent_node_3d()
  while ancestor!=visual:
   transform=ancestor.transform*transform
   ancestor=ancestor.get_parent_node_3d()
  var extent:=Transform3D(basis,Vector3.ZERO)*transform*mesh.get_aabb()
  bounds=bounds.merge(extent) if has_mesh else extent
  has_mesh=true
 assert(has_mesh and bounds.has_volume(),"Missing usable model geometry for "+id)
 var fit:=space.size/bounds.size
 if not stretch:
  fit=Vector3.ONE*minf(fit.x,minf(fit.y,fit.z))
 var anchor:=Node3D.new()
 anchor.name="InteractiveArt_"+id
 parent.add_child(anchor,false,Node.INTERNAL_MODE_BACK)
 anchor.scale=fit
 anchor.position=Vector3(space.get_center().x,space.position.y,space.get_center().z)-Vector3(bounds.get_center().x,bounds.position.y,bounds.get_center().z)*fit
 anchor.set_meta("model",id)
 anchor.add_child(visual)
 visual.rotation.y=yaw
 return anchor

static func replace_box(body: StaticBody3D,id: String,yaw: float=0.0,parts: Array[String]=[],stretch: bool=false) -> Node3D:
 var collider:=body.get_child(1) as CollisionShape3D
 var size: Vector3=collider.shape.size
 var visual:=mount(body,id,AABB(collider.position-size*0.5,size),yaw,parts,stretch)
 body.get_child(0).hide()
 return visual

static func fit_case(parent: Node3D,id: String,space: AABB) -> void:
 var closed:=mount(parent,id,space)
 var opened:=mount(parent,id+"_open",space)
 parent.set_meta("case_visuals",[closed,opened])
 opened.hide()

static func show_open(parent: Node3D,is_open: bool) -> void:
 if parent.has_meta("case_visuals"):
  var visuals: Array=parent.get_meta("case_visuals")
  visuals[0].visible=not is_open
  visuals[1].visible=is_open
