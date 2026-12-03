extends Node3D

const Enemy=preload("res://src/enemy.gd")
const RUBBER=Color(0.11,0.13,0.12)
const HARDWARE=Color(0.34,0.37,0.34)
const GLASS=Color(0.13,0.22,0.23)
const TAPE=Color(0.64,0.54,0.35)

var foe: Enemy
var style: String
var materials: Dictionary={}
var torso: Node3D
var head: Node3D
var boots: Array[Node3D]=[]
var thighs: Array[Node3D]=[]
var upper_arms: Array[Node3D]=[]
var forearms: Array[Node3D]=[]
var weapon: Node3D
var sight: StandardMaterial3D
var stride:=0.0
var recovery:=0.0
var last_serial:=0

static func supports(kind: String) -> bool:
 return kind in ["guard","brute","infected","runner"]

func joint(parent: Node3D, at: Vector3) -> Node3D:
 var node:=Node3D.new()
 parent.add_child(node)
 node.position=at
 return node

func part(parent: Node3D, at: Vector3, shape: Mesh, color: Color) -> MeshInstance3D:
 if not materials.has(color):
  var surface:=StandardMaterial3D.new()
  surface.albedo_color=color
  surface.roughness=0.87
  materials[color]=surface
 var piece:=MeshInstance3D.new()
 piece.mesh=shape
 piece.material_override=materials[color]
 parent.add_child(piece)
 piece.position=at
 return piece

func slab(parent: Node3D, at: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
 var shape:=BoxMesh.new()
 shape.size=size
 return part(parent,at,shape,color)

func shell(parent: Node3D, at: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
 var shape:=SphereMesh.new()
 shape.radius=0.5
 shape.height=1.0
 shape.radial_segments=12
 shape.rings=6
 var piece:=part(parent,at,shape,color)
 piece.scale=size
 return piece

func sleeve(parent: Node3D, at: Vector3, length: float, top: float, hem: float, depth: float, color: Color) -> MeshInstance3D:
 var shape:=CylinderMesh.new()
 shape.top_radius=top
 shape.bottom_radius=hem
 shape.height=length
 shape.radial_segments=8
 var piece:=part(parent,at,shape,color)
 piece.scale.z=depth
 return piece

func build(enemy: Enemy) -> void:
 foe=enemy
 style=enemy.archetype
 foe.add_child(self)
 name="ExpeditionEnemyArt"
 var collider: CollisionShape3D=foe.get_child(0)
 var capsule: CapsuleShape3D=collider.shape
 scale=Vector3.ONE*(capsule.height/1.7)
 foe.mesh.hide()

 var guard:=style=="guard"
 var heavy:=style=="brute"
 var workwear:=Color(0.29,0.37,0.40) if guard else (Color(0.39,0.37,0.29) if heavy else Color(0.48,0.43,0.34))
 var trousers:=Color(0.22,0.28,0.28) if guard else Color(0.30,0.31,0.25)
 var coat:=Color(0.41,0.38,0.29) if heavy else Color(0.31,0.37,0.35)
 var width:=0.24 if heavy else (0.20 if guard else 0.17)
 torso=joint(self,Vector3(0,0.78,0))
 sleeve(torso,Vector3(0,0.25,0),0.48,width,width*0.83,0.76,workwear)
 sleeve(torso,Vector3(0,-0.06,0),0.13,0.17,0.16,0.67,trousers)
 sleeve(torso,Vector3(0,0.026,0),0.062,width*0.91,width*0.89,0.78,RUBBER)
 head=joint(torso,Vector3(0,0.61,0.035))
 sleeve(torso,Vector3(0,0.515,0.019),0.15,0.078,0.095,0.91,coat)
 if guard:
  security_kit()
 elif heavy:
  lifting_kit()
 else:
  maintenance_kit(workwear)

 for side in [-1,1]:
  var leg:=joint(self,Vector3(float(side)*(0.124 if heavy else 0.105),0.72,0))
  thighs.append(leg)
  sleeve(leg,Vector3(0,-0.166,0),0.34,0.091 if heavy else 0.077,0.069,1.04,trousers)
  var boot:=joint(leg,Vector3(0,-0.32,0))
  boots.append(boot)
  sleeve(boot,Vector3(0,-0.145,0),0.33,0.072,0.057,0.97,trousers)
  shell(boot,Vector3(0,-0.328,0.046),Vector3(0.16 if heavy else 0.14,0.13,0.245),RUBBER)
  if heavy or guard:
   shell(boot,Vector3(0,-0.025,0.065),Vector3(0.13,0.162,0.074),HARDWARE if heavy else RUBBER)

  var arm:=joint(torso,Vector3(side*(width+0.041),0.445,0))
  upper_arms.append(arm)
  sleeve(arm,Vector3(0,-0.134,0),0.282,0.088 if heavy else 0.071,0.060,0.97,workwear)
  if heavy:
   shell(arm,Vector3(side*0.025,-0.019,0.015),Vector3(0.214,0.147,0.28),coat)
  var lower:=joint(arm,Vector3(0,-0.265,0))
  forearms.append(lower)
  var cuff:=HARDWARE if heavy else (workwear if guard or side<0 else Color(0.51,0.38,0.29))
  sleeve(lower,Vector3(0,-0.112,0),0.214,0.064,0.049,1.04,cuff)
  shell(lower,Vector3(0,-0.238,0.008),Vector3(0.106,0.155,0.107),RUBBER if heavy or guard else cuff)

func security_kit() -> void:
 shell(head,Vector3(0,0.074,-0.022),Vector3(0.255,0.268,0.251),Color(0.29,0.35,0.37))
 shell(head,Vector3(0,-0.018,0.061),Vector3(0.18,0.176,0.143),Color(0.55,0.45,0.35))
 slab(head,Vector3(0,0.048,0.107),Vector3(0.206,0.062,0.051),GLASS)
 shell(head,Vector3(-0.128,0.018,-0.013),Vector3(0.042,0.11,0.085),RUBBER)
 shell(torso,Vector3(0,0.26,0.103),Vector3(0.375,0.34,0.155),Color(0.20,0.26,0.28))
 for x in [-0.11,0.0,0.11]:
  slab(torso,Vector3(x,0.15,0.173),Vector3(0.081,0.14,0.059),Color(0.29,0.34,0.34))
 slab(torso,Vector3(-0.10,0.37,0.159),Vector3(0.075,0.031,0.021),TAPE)

 weapon=joint(torso,Vector3(0.06,0.22,0.26))
 slab(weapon,Vector3(0,0,0.03),Vector3(0.075,0.095,0.35),RUBBER)
 slab(weapon,Vector3(0,-0.081,-0.025),Vector3(0.052,0.133,0.091),HARDWARE)
 slab(weapon,Vector3(0,0,-0.215),Vector3(0.064,0.086,0.168),RUBBER)
 slab(weapon,Vector3(0,0,0.252),Vector3(0.044,0.045,0.19),HARDWARE)
 var pilot:=slab(weapon,Vector3(0,0.061,0.164),Vector3(0.041,0.038,0.066),GLASS)
 sight=pilot.material_override.duplicate() as StandardMaterial3D
 pilot.material_override=sight
 sight.emission=Color(0.96,0.46,0.18)

func lifting_kit() -> void:
 shell(head,Vector3(0,0.049,-0.015),Vector3(0.275,0.264,0.26),RUBBER)
 shell(head,Vector3(0,0.043,0.09),Vector3(0.223,0.208,0.14),HARDWARE)
 slab(head,Vector3(0,0.072,0.153),Vector3(0.186,0.055,0.028),GLASS)
 shell(torso,Vector3(0,0.325,0.086),Vector3(0.49,0.253,0.27),Color(0.45,0.42,0.32))
 var apron:=slab(torso,Vector3(0,0.06,0.13),Vector3(0.31,0.37,0.083),Color(0.38,0.35,0.26))
 apron.rotation.x=-0.12
 for x in [-0.131,0.131]:
  slab(torso,Vector3(x,0.18,0.179),Vector3(0.026,0.21,0.021),RUBBER)
  shell(torso,Vector3(x,0.114,0.194),Vector3(0.038,0.038,0.021),HARDWARE)
 shell(torso,Vector3(0,0.23,-0.155),Vector3(0.31,0.37,0.229),HARDWARE)

func maintenance_kit(cloth: Color) -> void:
 shell(head,Vector3(0,0.024,-0.027),Vector3(0.231,0.275,0.242),cloth.darkened(0.16))
 shell(head,Vector3(0,0.014,0.063),Vector3(0.167,0.223,0.151),Color(0.48,0.36,0.29))
 shell(head,Vector3(0,-0.055,0.134),Vector3(0.154,0.124,0.09),RUBBER)
 for x in [-0.046,0.046]:
  shell(head,Vector3(x,-0.055,0.173),Vector3(0.049,0.073,0.031),HARDWARE)
 var strap:=slab(torso,Vector3(0,0.25,0.131),Vector3(0.055,0.451,0.028),Color(0.29,0.26,0.20))
 strap.rotation.z=-0.58
 shell(torso,Vector3(-0.12,0.12,0.14),Vector3(0.18,0.195,0.115),Color(0.46,0.34,0.24))
 slab(torso,Vector3(0.092,0.36,0.127),Vector3(0.093,0.047,0.023),TAPE)

func _process(delta: float) -> void:
 if not is_instance_valid(foe.target):
  return
 var warning:=foe.windup>0.0
 var facing:=foe.target.global_position-foe.global_position
 if warning and style=="guard":
  facing=foe.aim_direction
 if Vector2(facing.x,facing.z).length_squared()>0.001:
  rotation.y=lerp_angle(rotation.y,atan2(facing.x,facing.z),minf(delta*17.0,1.0))

 var speed:=Vector2(foe.velocity.x,foe.velocity.z).length()
 stride=fposmod(stride+delta*speed*(4.8 if style=="brute" else 5.9),TAU)
 var step:=sin(stride)*minf(speed*0.20,0.66)
 for i in range(2):
  var swing:=step*(1.0 if i==0 else -1.0)
  thighs[i].rotation.x=swing
  boots[i].rotation.x=maxf(0.0,-swing)*0.72
  upper_arms[i].rotation.x=-swing*0.64
  upper_arms[i].rotation.z=0.0
  forearms[i].rotation.x=-0.22

 if last_serial!=foe.attack_serial:
  last_serial=foe.attack_serial
  recovery=1.0
 recovery=move_toward(recovery,0.0,delta*5.5)
 var duration: float=Enemy.TYPES[foe.archetype][3]
 var progress:=1.0-clampf(foe.windup/duration,0.0,1.0) if warning else 0.0
 var wind:=smoothstep(0.0,0.52,progress) if warning else 0.0
 var release:=smoothstep(0.69,0.98,progress) if warning else 0.0

 torso.rotation.x=0.07 if style=="guard" else (0.13 if style=="brute" else 0.29)
 head.rotation.x=-torso.rotation.x*0.57
 torso.rotation.z=step*0.10
 head.rotation.z=0.0
 torso.position.y=0.78+absf(step)*0.05

 match style:
  "guard":
   weapon.rotation.x=lerpf(0.43,-asin(clampf(foe.aim_direction.y,-0.55,0.55)),wind)-recovery*0.16
   weapon.rotation.y=lerpf(-0.57,0.0,wind)
   weapon.position.y=0.21+wind*0.12
   upper_arms[0].rotation.x=-0.32-wind*0.41
   upper_arms[1].rotation.x=-0.45-wind*0.31
   upper_arms[0].rotation.z=0.20
   upper_arms[1].rotation.z=-0.18
   forearms[0].rotation.x=-1.09-wind*0.40
   forearms[1].rotation.x=-1.27-wind*0.16
   sight.emission_enabled=warning
  "brute":
   torso.rotation.x+=-wind*0.24+release*0.64+recovery*0.26
   torso.position.y-=wind*0.08
   for i in range(2):
    upper_arms[i].rotation.x=lerpf(upper_arms[i].rotation.x,-2.68,wind)+release*1.65
    upper_arms[i].rotation.z=(0.34 if i==0 else -0.34)*wind
    forearms[i].rotation.x-=wind*0.82
  _:
   torso.rotation.x+=wind*0.34+release*0.20+recovery*0.12
   torso.rotation.z-=0.09+wind*0.18
   head.rotation.z=0.13+wind*0.16
   upper_arms[1].rotation.x-=wind*1.29+release*0.43
   forearms[1].rotation.x-=wind*0.70
   upper_arms[0].rotation.x+=wind*0.37
