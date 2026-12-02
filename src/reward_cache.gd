extends StaticBody3D
const Run=preload("res://src/run_state.gd")
const Effects=preload("res://src/effects.gd")
const Catalog=preload("res://src/card_catalog.gd")
const Weapon=preload("res://src/weapon.gd")
const Economy=preload("res://src/economy_rules.gd")
var room_id: int=0
var reward: String="ammo"
var claimed: bool=false
var declined: bool=false
var card_id: String="damage"
var blueprint_id: String=""
var cache_id: String=""
var hidden: bool=false
var boss: bool=false
var label: Label3D
var lid: MeshInstance3D
var body: MeshInstance3D
var light_strip: MeshInstance3D
func configure(loot: Dictionary,id: String) -> void:
 reward=str(loot.reward)
 card_id=str(loot.card_id)
 blueprint_id=str(loot.blueprint_id)
 hidden=bool(loot.hidden)
 boss=bool(loot.boss)
 cache_id=id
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
 body=block(Vector3(1.2,0.65,0.8),Vector3.UP*0.325,Color(0.22,0.31,0.29))
 lid=block(Vector3(1.24,0.18,0.85),Vector3.UP*0.72,Color(0.53,0.60,0.39))
 for x in [-0.44,0.44]:
  block(Vector3(0.12,0.67,0.83),Vector3(x,0.335,0),Color(0.13,0.19,0.19))
 light_strip=block(Vector3(0.38,0.07,0.03),Vector3(0,0.54,0.42),Color(0.7,0.7,0.5))
 var shape:=BoxShape3D.new()
 shape.size=Vector3(1.24,1.35,0.85)
 var collider:=CollisionShape3D.new()
 collider.shape=shape
 collider.position.y=0.675
 add_child(collider)
 label=Label3D.new()
 label.position.y=1.5
 label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
 label.font_size=28
 label.pixel_size=0.003
 label.outline_size=4
 add_child(label)
 refresh_visual()
func _process(_delta: float) -> void:
 var camera:=get_viewport().get_camera_3d()
 if is_instance_valid(camera):
  var distance:=camera.global_position.distance_to(label.global_position)
  label.pixel_size=clampf(distance*0.0012,0.0011,0.0038)
  label.visible=distance<9.5
func reveal_information(state: Run) -> void:
 if hidden and Catalog.count(state.cards,"magnifier")>0:
  hidden=false
  refresh_visual()
func title() -> String:
 if hidden:
  return "SEALED CACHE"
 match reward:
  "credits": return "CREDIT CACHE"
  "card": return "CARD CACHE"
  "blueprint": return "BLUEPRINT CACHE"
  "trap": return "HAZARDOUS CACHE"
 return "SUPPLY CACHE"
func describe() -> String:
 if claimed:
  return "Empty cache"
 if declined:
  return "Cache declined"
 if hidden:
  return "SEALED / UNKNOWN\nMay contain supplies, credits, a card, a weapon replacement or a trap.\nE: Accept risk | T: Decline"
 var detail: String
 match reward:
  "credits": detail="+%d CR"%[Economy.CACHE_BOSS_CREDITS if boss else Economy.CACHE_REGULAR_CREDITS]
  "card": detail=Catalog.describe(card_id) if Catalog.DATA.has(card_id) else "+%d CR fallback"%Economy.CACHE_CARD_FALLBACK_CREDITS
  "blueprint": detail=("Replace weapon with "+str(Weapon.DATA[blueprint_id][0])) if Weapon.DATA.has(blueprint_id) else "+%d CR fallback"%Economy.CACHE_BLUEPRINT_FALLBACK_CREDITS
  "trap": detail="Electrical discharge: %d incoming damage"%Economy.CACHE_TRAP_DAMAGE
  _: detail="+%d HP / +%d ammo"%[Economy.CACHE_BOSS_HEAL,Economy.CACHE_BOSS_AMMO] if boss else "+%d HP / +%d ammo"%[Economy.CACHE_REGULAR_HEAL,Economy.CACHE_REGULAR_AMMO]
 return detail+"\nE: Open | T: Decline"
func requires_confirmation() -> bool:
 return hidden or reward in ["blueprint","trap"]
func refresh_visual() -> void:
 if not is_instance_valid(label):
  return
 label.text="EMPTY" if claimed else ("DECLINED" if declined else (("GUARDIAN / " if boss else "")+title()))
 var colors={"ammo":Color(0.42,0.64,0.48),"credits":Color(0.72,0.61,0.28),"card":Color(0.53,0.43,0.72),"blueprint":Color(0.36,0.65,0.82),"trap":Color(0.82,0.29,0.23)}
 var mat: StandardMaterial3D=light_strip.material_override
 mat.albedo_color=Color(0.45,0.50,0.48) if hidden else colors.get(reward,Color.WHITE)
 if claimed or declined:
  mat.albedo_color=Color(0.18,0.22,0.22)
func decline() -> bool:
 if claimed or declined:
  return false
 declined=true
 refresh_visual()
 return true
func claim(state: Run) -> Dictionary:
 if claimed or declined:
  return {}
 claimed=true
 var result: Dictionary={"heal":0,"ammo":0,"damage":0,"weapon":false,"text":""}
 match reward:
  "credits":
   var amount:=Economy.CACHE_BOSS_CREDITS if boss else Economy.CACHE_REGULAR_CREDITS
   state.credits+=amount
   result.text="+%d CR"%amount
  "card":
   if state.grant_card(card_id):
    result.text="Card: "+str(Catalog.DATA[card_id][0])
   else:
    state.credits+=Economy.CACHE_CARD_FALLBACK_CREDITS
    result.text="Card unavailable: +%d CR"%Economy.CACHE_CARD_FALLBACK_CREDITS
  "blueprint":
   if Weapon.DATA.has(blueprint_id) and state.buy_blueprint("cache:"+cache_id,blueprint_id,0):
    result.weapon=true
    result.text="Blueprint: "+str(Weapon.DATA[blueprint_id][0])
   else:
    state.credits+=Economy.CACHE_BLUEPRINT_FALLBACK_CREDITS
    result.text="Blueprint unavailable: +%d CR"%Economy.CACHE_BLUEPRINT_FALLBACK_CREDITS
  "trap":
   result.damage=Economy.CACHE_TRAP_DAMAGE
   result.text="Trap: electrical discharge"
  _:
   result.heal=Economy.CACHE_BOSS_HEAL if boss else Economy.CACHE_REGULAR_HEAL
   result.ammo=Economy.CACHE_BOSS_AMMO if boss else Economy.CACHE_REGULAR_AMMO
   result.text="+%d HP / +%d ammo"%[result.heal,result.ammo]
 hidden=false
 if is_instance_valid(lid):
  lid.rotation.x=-0.7
  lid.position.y=0.95
 refresh_visual()
 return result
