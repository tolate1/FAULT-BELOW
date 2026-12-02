extends Node3D
var weapon_id: String=""
var kick: float=0.0
var flash_left: float=0.0
var muzzle_flash_enabled: bool=true
var flash: MeshInstance3D
var reload_amount: float=0.0
func block(size: Vector3,pos: Vector3,color: Color) -> MeshInstance3D:
 var part:=MeshInstance3D.new()
 var shape:=BoxMesh.new()
 shape.size=size
 part.mesh=shape
 var mat:=StandardMaterial3D.new()
 mat.albedo_color=color
 mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 part.material_override=mat
 part.position=pos
 part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 add_child(part)
 return part
func equip(id: String) -> void:
 if id==weapon_id:
  return
 weapon_id=id
 flash_left=0.0
 for child in get_children():
  remove_child(child)
  child.queue_free()
 var pistol:=id in ["p9","heavy_pistol"]
 var heavy:=id in ["machinegun","heavy_machinegun","basic_shotgun","pump_shotgun","auto_shotgun"]
 var length:=0.26 if pistol else (0.50 if heavy else 0.42)
 var metal:=Color(0.20,0.24,0.25)
 block(Vector3(0.10 if pistol else 0.13,0.10,length),Vector3(0,0,-length*0.5),metal)
 block(Vector3(0.06,0.14,0.08),Vector3(0,-0.10,-0.07),Color(0.11,0.14,0.15))
 block(Vector3(0.045,0.045,0.16),Vector3(0,0.005,-length-0.05),Color(0.37,0.40,0.39))
 block(Vector3(0.022,0.035,0.035),Vector3(0,0.063,-length+0.03),Color(0.68,0.71,0.63))
 if not pistol:
  block(Vector3(0.065,0.17,0.10),Vector3(0,-0.105,-length*0.55),Color(0.13,0.17,0.18))
 flash=block(Vector3(0.09,0.09,0.11),Vector3(0,0,-length-0.16),Color(1.0,0.75,0.22))
 flash.visible=false
func shot(strength: float) -> void:
 kick=minf(0.09,kick+strength)
 flash_left=0.045 if muzzle_flash_enabled else 0.0
func apply_accessibility(reduce_motion: bool, disable_flashes: bool) -> void:
 muzzle_flash_enabled=not disable_flashes
 if disable_flashes:
  flash_left=0.0
  if is_instance_valid(flash):
   flash.hide()
 if reduce_motion:
  kick=0.0
func update(delta: float,aim: bool,reloading: bool) -> void:
 kick=move_toward(kick,0,delta*0.32)
 flash_left=maxf(0,flash_left-delta)
 if is_instance_valid(flash):
  flash.visible=flash_left>0
 reload_amount=move_toward(reload_amount,1.0 if reloading else 0.0,delta*5.0)
 var desired:=Vector3(0.0,-0.068,-0.38) if aim else Vector3(0.23,-0.21,-0.38)
 desired.y-=reload_amount*0.24
 desired.z+=kick
 position=position.lerp(desired,clampf(delta*14.0,0,1))
 rotation.x=-reload_amount*0.35
