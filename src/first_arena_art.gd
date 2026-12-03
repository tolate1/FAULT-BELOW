extends Node3D

const Enemy=preload("res://src/enemy.gd")
const Cache=preload("res://src/reward_cache.gd")
const CrateModel=preload("res://assets/tutorial/supply/models/ServiceCrate.glb")
const RefillModel=preload("res://assets/tutorial/supply/models/RefillTerminal.glb")

const STEEL=Color(0.19,0.25,0.26)
const DARK=Color(0.10,0.15,0.16)
const ZINC=Color(0.47,0.51,0.47)
const OCHRE=Color(0.62,0.42,0.21)
const AMBER=Color(0.98,0.60,0.25)
const GREEN=Color(0.38,0.76,0.64)
const RED=Color(0.88,0.29,0.19)
var state_lamps: Array[StandardMaterial3D]=[]
var state_label: Label3D
var transit_label: Label3D
var supply_label: Label3D
var ammo_label: Label3D
var ammo_pilot: Node3D

class Suit extends Node3D:
 var foe: Enemy
 var legs: Array[Node3D]=[]
 var arms: Array[Node3D]=[]
 var stride:=0.0

 func _process(delta: float) -> void:
  var movement:=Vector2(foe.velocity.x,foe.velocity.z).length()
  var look:=foe.target.global_position-foe.global_position
  if Vector2(look.x,look.z).length_squared()>0.01:
   rotation.y=lerp_angle(rotation.y,atan2(look.x,look.z),minf(delta*12.0,1.0))
  stride=fposmod(stride+delta*movement*5.0,TAU)
  var swing:=sin(stride)*minf(movement*0.16,0.56)
  for i in range(2):
   var side:=1.0 if i==0 else -1.0
   legs[i].rotation.x=swing*side
   arms[i].rotation.x=-swing*side-0.13

static func matte(color: Color, emission: float=0.0) -> StandardMaterial3D:
 var material:=StandardMaterial3D.new()
 material.albedo_color=color
 material.roughness=0.86
 if emission>0.0:
  material.emission_enabled=true
  material.emission=color
  material.emission_energy_multiplier=emission
 return material

static func block(parent: Node3D, position: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
 var shape:=BoxMesh.new()
 shape.size=size
 var instance:=MeshInstance3D.new()
 instance.mesh=shape
 instance.material_override=matte(color)
 parent.add_child(instance)
 instance.position=position
 return instance

static func marker(parent: Node3D, position: Vector3, size: Vector3, color: Color) -> StandardMaterial3D:
 var lamp:=block(parent,position,size,color)
 var material:=matte(color,0.75)
 lamp.material_override=material
 return material

static func disk(parent: Node3D,position: Vector3,radius: float,depth: float,color: Color) -> void:
 var model:=CylinderMesh.new()
 model.top_radius=radius
 model.bottom_radius=radius
 model.height=depth
 model.radial_segments=20
 var instance:=MeshInstance3D.new()
 instance.mesh=model
 instance.material_override=matte(color)
 parent.add_child(instance)
 instance.position=position
 instance.rotation.x=PI/2.0

static func plate(parent: Node3D, text: String, position: Vector3, size: float, color: Color=Color(0.93,0.91,0.78)) -> Label3D:
 var label:=Label3D.new()
 label.text=text
 label.font_size=72
 label.outline_size=0
 label.pixel_size=size/72.0
 label.modulate=color
 parent.add_child(label)
 label.position=position
 return label

func build(half: Vector2, height: float) -> void:
 # Flush extraction bank spans the north wall alongside the existing passage.
 var bank:=Node3D.new()
 add_child(bank)
 bank.position=Vector3(-3.95,2.0,-half.y+0.12)
 block(bank,Vector3.ZERO,Vector3(3.65,3.04,0.23),ZINC)
 block(bank,Vector3(0,0.19,0.14),Vector3(3.36,2.10,0.08),STEEL)
 for x in [-0.81,0.81]:
  disk(bank,Vector3(x,0.17,0.20),0.75,0.16,ZINC)
  disk(bank,Vector3(x,0.17,0.29),0.67,0.08,DARK)
  disk(bank,Vector3(x,0.17,0.34),0.23,0.05,STEEL)
  for y in [-0.46,-0.31,-0.16,0.0,0.16,0.31,0.46]:
   block(bank,Vector3(x,0.17+y,0.38),Vector3(2.0*sqrt(0.42-y*y),0.025,0.028),ZINC)
 block(bank,Vector3(0,-1.14,0.17),Vector3(3.35,0.36,0.09),STEEL)
 plate(bank,"VNT 01",Vector3(-1.09,-1.14,0.225),0.23)
 block(bank,Vector3(0,height-2.36,-0.03),Vector3(3.05,0.48,0.49),STEEL)
 block(self,Vector3(0,height-0.32,-half.y+0.52),Vector3(half.x*2.0-0.9,0.43,0.60),STEEL)
 for x in [-4.9,-2.5,-0.8,0.8,2.5,4.9]:
  block(self,Vector3(x,height-0.32,-half.y+0.52),Vector3(0.09,0.49,0.66),ZINC)
 block(bank,Vector3(0,1.50,0.20),Vector3(2.87,0.10,0.12),DARK)
 marker(bank,Vector3(0,1.46,0.27),Vector3(2.76,0.026,0.045),Color(0.83,0.89,0.81))
 var task_light:=OmniLight3D.new()
 task_light.light_color=Color(0.76,0.89,0.81)
 task_light.light_energy=1.05
 task_light.omni_range=5.5
 add_child(task_light)
 task_light.position=bank.position+Vector3(0,0.77,1.5)
 state_label=plate(bank,"",Vector3(0.82,-1.14,0.225),0.20)
 state_lamps.append(marker(bank,Vector3(0.14,-1.14,0.23),Vector3(0.15,0.08,0.021),RED))

 # A sober central aisle leads from the airlock into the existing cover.
 block(self,Vector3(0,0.008,half.y*0.49),Vector3(2.7,0.012,half.y),STEEL)
 for side in [-1,1]:
  block(self,Vector3(side*1.37,0.017,half.y*0.49),Vector3(0.07,0.009,half.y),OCHRE)

static func dress_cover(body: StaticBody3D,size: Vector3) -> void:
 var base:=body.get_child(0) as MeshInstance3D
 base.material_override=matte(STEEL)
 block(body,Vector3(0,size.y*0.5-0.065,0),Vector3(size.x+0.022,0.12,size.z+0.022),ZINC)
 for side in [-1,1]:
  block(body,Vector3(side*size.x*0.36,0,size.z*0.5+0.013),Vector3(0.13,size.y*0.76,0.03),ZINC)
 block(body,Vector3(0,size.y*0.19,size.z*0.5+0.018),Vector3(size.x*0.53,0.11,0.025),OCHRE)
 for j in range(5):
  block(body,Vector3(0,-0.12-j*0.065,size.z*0.5+0.018),Vector3(size.x*0.33,0.021,0.02),DARK)

static func dress_landing(body: StaticBody3D, width: float, depth: float) -> void:
 (body.get_child(0) as MeshInstance3D).material_override=matte(STEEL)
 for side in [-1,1]:
  block(body,Vector3(side*(width*0.5-0.053),0.094,0),Vector3(0.074,0.009,depth),OCHRE)
  block(body,Vector3(side*width*0.5,-0.035,0),Vector3(0.043,0.10,depth),ZINC)
 for z in [-0.6,-0.3,0.0,0.3,0.6]:
  block(body,Vector3(0,0.092,z),Vector3(width-0.26,0.008,0.026),ZINC)

func passage(normal: Vector3, half: Vector2, supply: bool) -> void:
 var frame:=Node3D.new()
 add_child(frame)
 frame.position=normal*((half.x if absf(normal.x)>0.5 else half.y)-0.235)
 frame.rotation.y=atan2(-normal.x,-normal.z)
 var color:=OCHRE if supply else ZINC
 block(frame,Vector3(0,3.2,0),Vector3(3.55,0.45,0.12),DARK)
 var legend:=plate(frame,"",Vector3(0,3.20,0.074),0.30)
 for side in [-1,1]:
  var width:=0.28 if supply else 0.16
  var inset:=0.10 if supply else 0.06
  block(frame,Vector3(side*(1.70+width*0.5),1.48,0),Vector3(width,2.96,inset),color)
  if supply:
   for y in [0.42,0.61,0.80]:
    block(frame,Vector3(side*(1.70+width*0.5),y,0.058),Vector3(0.22,0.06,0.025),DARK)
 if supply:
  supply_label=legend
  marker(frame,Vector3(-1.39,3.2,0.08),Vector3(0.18,0.12,0.024),AMBER)
 else:
  transit_label=legend
  state_lamps.append(marker(frame,Vector3(1.36,3.2,0.08),Vector3(0.18,0.12,0.024),RED))

func update_signs(transit: String, supplies: String, ammunition: String) -> void:
 transit_label.text=transit
 if is_instance_valid(supply_label):
  supply_label.text=supplies
 if is_instance_valid(ammo_label):
  ammo_label.text=ammunition

func update_state(cleared: bool, text: String) -> void:
 var color:=GREEN if cleared else RED
 for lamp in state_lamps:
  lamp.albedo_color=color
  lamp.emission=color
 if is_instance_valid(state_label):
  state_label.text=text

func dress_cache(cache: Cache) -> void:
 cache.show_world_label=false
 cache.label.hide()
 for child in cache.get_children():
  if child is MeshInstance3D and child!=cache.lid:
   child.hide()
 cache.lid.mesh=null
 var model:=CrateModel.instantiate() as Node3D
 cache.add_child(model)
 model.scale=Vector3(1.24,1.22,1.24)
 var physical_lid:=model.get_node("Overlapping lid") as Node3D
 physical_lid.reparent(cache.lid,true)
 block(cache,Vector3(0,0.015,0),Vector3(1.22,0.028,0.90),DARK)
 var beacon:=OmniLight3D.new()
 beacon.light_color=AMBER
 beacon.light_energy=1.2
 beacon.omni_range=2.5
 cache.add_child(beacon)
 beacon.position=Vector3(0,1.25,0.12)
 var latch:=marker(cache,Vector3(0,0.43,0.40),Vector3(0.21,0.048,0.042),AMBER)
 cache.visual_changed.connect(func():
  var available:=not cache.claimed and not cache.declined
  beacon.visible=available
  latch.emission_enabled=available
  latch.albedo_color=AMBER if available else DARK
 )

func dress_ammo(body: Node3D, toward_entry: Vector3) -> void:
 (body.get_child(0) as MeshInstance3D).hide()
 var rack:=Node3D.new()
 body.add_child(rack)
 rack.rotation.y=atan2(toward_entry.x,toward_entry.z)
 block(rack,Vector3(0,-0.645,0),Vector3(0.73,0.11,0.69),DARK)
 block(rack,Vector3(0,-0.38,-0.20),Vector3(0.38,0.64,0.22),STEEL)
 block(rack,Vector3(0,0.29,-0.283),Vector3(0.78,0.86,0.11),STEEL)
 block(rack,Vector3(0,-0.132,0.015),Vector3(0.71,0.07,0.59),OCHRE)
 var model:=RefillModel.instantiate() as Node3D
 rack.add_child(model)
 model.position=Vector3(0,-0.38,-0.015)
 ammo_label=plate(rack,"",Vector3(0,-0.132,0.319),0.095,Color(0.10,0.14,0.12))
 ammo_pilot=model.find_child("Amber pilot",true,false) as Node3D

static func dress_enemy(foe: Enemy) -> void:
 var runner:=foe.archetype=="runner"
 var suit:=Suit.new()
 suit.foe=foe
 foe.add_child(suit)
 var body_shape: CapsuleShape3D=foe.get_child(0).shape
 suit.scale=Vector3.ONE*(body_shape.height/1.7)
 foe.mesh.hide()
 var fabric:=Color(0.42,0.42,0.32) if runner else Color(0.31,0.34,0.32)
 var torso:=block(suit,Vector3(0,1.02,-0.01),Vector3(0.39 if runner else 0.49,0.55,0.29),fabric)
 torso.rotation.x=0.18 if runner else 0.06
 block(suit,Vector3(0,0.74,-0.02),Vector3(0.39,0.17,0.27),DARK)
 block(suit,Vector3(0,1.47,0.07),Vector3(0.27,0.29,0.26),fabric.lightened(0.08))
 block(suit,Vector3(0,1.48,0.207),Vector3(0.23,0.09,0.032),DARK)
 block(suit,Vector3(0,1.36,0.19),Vector3(0.13,0.11,0.08),STEEL)
 var badge:=block(suit,Vector3(0.10,1.14,0.15),Vector3(0.13,0.08,0.037),RED)
 badge.material_override=foe.material
 if not runner:
  block(suit,Vector3(0,1.07,-0.21),Vector3(0.31,0.43,0.17),STEEL)
 for side in [-1,1]:
  var hip:=Node3D.new()
  suit.add_child(hip)
  hip.position=Vector3(side*0.12,0.72,0)
  block(hip,Vector3(0,-0.30,0.0),Vector3(0.17,0.62,0.21),fabric)
  block(hip,Vector3(0,-0.63,0.043),Vector3(0.20,0.15,0.29),DARK)
  suit.legs.append(hip)
  var shoulder:=Node3D.new()
  suit.add_child(shoulder)
  shoulder.position=Vector3(side*(0.26 if runner else 0.31),1.23,0.03)
  block(shoulder,Vector3(0,-0.19,0),Vector3(0.15,0.42,0.19),fabric)
  block(shoulder,Vector3(0,-0.43,0.027),Vector3(0.14,0.13,0.16),DARK)
  suit.arms.append(shoulder)
