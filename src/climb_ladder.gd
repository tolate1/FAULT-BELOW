extends Node3D
const IOArt=preload("res://src/interactive_art.gd")
# The rails are visual; the player capsule is swept against the surrounding world.
const OFFSET:=0.65
const TOP_CLEARANCE:=0.12
var height: float=2.4
func _ready() -> void:
 add_to_group("climb_ladder")
 IOArt.mount(self,"ladder",AABB(Vector3(-0.52,0,-0.12),Vector3(1.04,height,0.23)),0.0,[],true)
func can_attach(pos: Vector3) -> bool:
 var p:=to_local(pos)
 var bottom:=absf(p.y)<0.25 and p.z>=0.0 and p.z<=1.35
 var top:=absf(p.y-height)<0.25 and p.z>=-0.8 and p.z<=1.35
 return absf(p.x)<0.65 and (bottom or top)
func attachment(pos: Vector3) -> Vector3:
 var p:=to_local(pos)
 return to_global(Vector3(0,height+TOP_CLEARANCE if p.y>height*0.5 else 0.06,OFFSET))
func upper_exit() -> Vector3:
 return to_global(Vector3(0,height+TOP_CLEARANCE,-0.75))
