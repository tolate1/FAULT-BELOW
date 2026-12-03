extends Node3D
const IOArt=preload("res://src/interactive_art.gd")
const Catalog=preload("res://src/card_catalog.gd")
const Weapon=preload("res://src/weapon.gd")
## A pending world reward. Save its resting point, so a half-finished flight
## can restart safely after Continue without settling the reward twice.
const CREDITS_MODEL=preload("res://assets/core/loot/Credits.glb")
const XP_MODEL=preload("res://assets/core/loot/XP.glb")
const HEALTH_MODEL=preload("res://assets/core/loot/Health.glb")
const RADIUS:=2.5
const REACH:=0.30
const SPEED:=6.0
var kind: String
var amount: int
var heal: int
var item: String
var token: String
var home: Vector3
var combat_id:=Vector3i.ZERO
var retry_left:=0.0

func _init(reward: Dictionary) -> void:
 kind=reward.kind
 amount=reward.amount
 heal=reward.get("heal",0)
 item=reward.get("item","")
 token=reward.get("token","")
 home=reward.position
 position=home

func attach_model(scene: PackedScene, tilt: float, offset: Vector3, visual_scale: float=1.0) -> void:
 var model: Node3D=scene.instantiate()
 add_child(model)
 model.position=offset
 model.rotation.x=tilt
 model.scale=Vector3.ONE*visual_scale
 model.set_meta("physical_pickup_visual",kind)

func _ready() -> void:
 var visual:=MeshInstance3D.new()
 var material:=StandardMaterial3D.new()
 var color:=Color(0.33,0.87,0.46) if kind=="cr" else (Color(0.55,0.75,1.0) if kind=="xp" else Color(0.98,0.63,0.30))
 material.albedo_color=color
 material.emission_enabled=true
 material.emission=color*0.42
 visual.material_override=material
 if kind=="cr":
  attach_model(CREDITS_MODEL,0.68,Vector3.ZERO)
 elif kind=="xp":
  attach_model(XP_MODEL,0.94,Vector3.ZERO,1.65)
 elif kind=="supplies" and heal>0:
  attach_model(HEALTH_MODEL,0.86,Vector3(0.17 if amount>0 else 0.0,0.06,0),1.46)
  if amount>0:
   IOArt.mount(self,"ammo_pickup",AABB(Vector3(-0.19,-0.035,-0.08),Vector3(0.22,0.19,0.16)))
 elif kind=="supplies":
  IOArt.mount(self,"ammo_pickup",AABB(Vector3(-0.16,-0.04,-0.11),Vector3(0.32,0.22,0.22)))
 elif kind=="blueprint":
  var drawing:=BoxMesh.new()
  drawing.size=Vector3(0.96,0.54,0.042)
  visual.mesh=drawing
  visual.position.y=0.44
  material.albedo_color=Color(0.20,0.39,0.47)
  material.emission=Color(0.07,0.13,0.17)
  var ink:=StandardMaterial3D.new()
  ink.albedo_color=Color(0.73,0.85,0.85)
  for trace in [Vector3(0.68,0.018,0),Vector3(0.43,0.025,0.115),Vector3(0.28,0.014,-0.083)]:
   var mark:=MeshInstance3D.new()
   var line:=BoxMesh.new()
   line.size=Vector3(trace.x,trace.y,0.009)
   mark.mesh=line
   mark.material_override=ink
   visual.add_child(mark)
   mark.position=Vector3(-0.06,trace.z,0.025)
 else:
  var pack:=BoxMesh.new()
  pack.size=Vector3(0.32,0.14,0.21)
  visual.mesh=pack
  visual.rotation.y=0.35
 if visual.mesh!=null:
  add_child(visual)
 else:
  visual.free()
 var sign:=Label3D.new()
 sign.text="+%d %s"%[amount,kind.to_upper()] if kind!="supplies" else "+%d ammo / +%d HP"%[amount,heal]
 if kind=="card": sign.text=str(Catalog.DATA[item][0])
 if kind=="blueprint": sign.text=str(Weapon.DATA[item][0])
 sign.modulate=Color(0.57,0.98,0.76) if kind=="supplies" and heal>0 else color
 sign.position.y=0.86 if kind=="blueprint" else (0.32 if kind=="xp" or (kind=="supplies" and heal>0) else 0.26)
 sign.pixel_size=0.0025
 sign.font_size=32
 sign.billboard=BaseMaterial3D.BILLBOARD_ENABLED
 add_child(sign)

func snapshot() -> Dictionary:
 return {"kind":kind,"amount":amount,"heal":heal,"position":home,"item":item,"token":token}

func approaches(target: CharacterBody3D,delta: float) -> bool:
 retry_left=maxf(0.0,retry_left-delta)
 var destination:=target.global_position+Vector3.UP*0.6
 if retry_left>0 or global_position.distance_to(destination)>RADIUS:
  return false
 var query:=PhysicsRayQueryParameters3D.create(global_position,destination)
 query.exclude=[target.get_rid()]
 if not get_world_3d().direct_space_state.intersect_ray(query).is_empty():
  return false
 global_position=global_position.move_toward(destination,SPEED*delta)
 return global_position.distance_to(destination)<=REACH

static func valid_run_rewards(value: Variant) -> bool:
 if not value is Array or value.size()>2048:
  return false
 for reward in value:
  if not reward is Dictionary or not reward.get("kind") in ["cr","supplies","card","blueprint"]:
   return false
  var pos: Variant=reward.get("position")
  var units: Variant=reward.get("amount")
  var healing: Variant=reward.get("heal",0)
  if not valid_position(pos):
   return false
  if not units is int or units<0 or units>100000000 or not healing is int or healing<0 or healing>1000000:
   return false
  if reward.kind=="card" and not Catalog.DATA.has(reward.get("item","")):
   return false
  if reward.kind=="blueprint" and (not Weapon.DATA.has(reward.get("item","")) or not reward.get("token") is String or not reward.token.begins_with("cache:")):
   return false
  if (reward.kind=="cr" and (units==0 or healing!=0)) or (reward.kind=="supplies" and units==0 and healing==0):
   return false
 return true

static func valid_position(pos: Variant) -> bool:
 return pos is Vector3 and pos.is_finite() and absf(pos.x)<=300 and absf(pos.z)<=300 and absf(pos.y)<=10
