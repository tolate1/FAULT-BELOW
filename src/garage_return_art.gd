extends Node3D

const Art=preload("res://src/first_arena_art.gd")
const Terminal=preload("res://assets/tutorial/supply/models/RefillTerminal.glb")
const CREAM=Color(0.65,0.66,0.54)
const CHARCOAL=Color(0.16,0.22,0.23)
const METAL=Color(0.33,0.40,0.36)
const AMBER=Color(0.82,0.55,0.25)
const GREEN=Color(0.42,0.73,0.59)
const BLUE=Color(0.36,0.69,0.79)
const DIM=Color(0.34,0.40,0.39)
const CLAIM_POINT=Vector3(3,0.45,-1.5)
var gate_plates: Array[Label3D]=[]
var gate_lamps: Array[StandardMaterial3D]=[]
var pickup_label: Label3D
var pickup_lamp: StandardMaterial3D
var pickup_light: OmniLight3D
var research_label: Label3D
var research_lamp: StandardMaterial3D
var launch_label: Label3D
var launch_pilot: Label3D

func stripe(a: Vector3,b: Vector3,color: Color) -> void:
 var length:=a.distance_to(b)
 var marker:=Art.block(self,(a+b)*0.5+Vector3.UP*0.014,Vector3(0.12,0.014,length),color)
 marker.rotation.y=atan2(b.x-a.x,b.z-a.z)

func label_mount(parent: Node3D, where: Vector3, width: float,height: float) -> Label3D:
 Art.block(parent,where,Vector3(width,height,0.09),CHARCOAL)
 return Art.plate(parent,"",where+Vector3(0,0,0.052),minf(height*0.47,0.21))

func build(relaunch: Node3D) -> void:
 # Painted pedestrian lines turn clear of the briefing and archive colliders.
 stripe(Vector3(0.92,0,2.55),Vector3(2.93,0,0.93),BLUE)
 stripe(Vector3(2.93,0,0.93),Vector3(2.93,0,-0.78),BLUE)
 stripe(Vector3(3,0,-2.15),Vector3(3,0,-2.70),AMBER)
 stripe(Vector3(3,0,-2.70),Vector3(-7.5,0,-2.70),AMBER)
 stripe(Vector3(-7.5,0,-2.70),Vector3(-7.5,0,-7.0),AMBER)
 # The short left spur is visible even before the player collects the parcel.
 stripe(Vector3(-0.86,0,2.48),Vector3(-4.0,0,-0.12),AMBER)
 stripe(Vector3(-4.0,0,-0.12),Vector3(-6.0,0,-2.70),AMBER)

 var receiving:=Node3D.new()
 add_child(receiving)
 receiving.position=Vector3(CLAIM_POINT.x,0,CLAIM_POINT.z)
 Art.block(receiving,Vector3(0,0.017,0),Vector3(1.34,0.026,1.28),CHARCOAL)
 for x in [-0.63,0.63]:
  Art.block(receiving,Vector3(x,0.036,0),Vector3(0.073,0.012,1.27),BLUE)
 for x in [-0.62,0.62]:
  Art.block(receiving,Vector3(x,0.99,-0.55),Vector3(0.095,1.95,0.11),METAL)
 pickup_label=label_mount(receiving,Vector3(0,1.92,-0.55),1.68,0.45)
 pickup_lamp=Art.marker(receiving,Vector3(0,1.66,-0.493),Vector3(0.54,0.049,0.03),BLUE)
 pickup_light=OmniLight3D.new()
 pickup_light.light_color=BLUE
 pickup_light.light_energy=0.95
 pickup_light.omni_range=3.4
 receiving.add_child(pickup_light)
 pickup_light.position=Vector3(0,1.5,-0.22)

 var mount:=Node3D.new()
 relaunch.add_child(mount)
 (relaunch.get_child(0) as MeshInstance3D).material_override=Art.matte(CHARCOAL)
 (relaunch.get_child(2) as Label3D).hide()
 Art.block(mount,Vector3(0,0.08,0.405),Vector3(1.14,0.45,0.045),METAL)
 launch_label=Art.plate(mount,"",Vector3(0,0.08,0.434),0.165)
 launch_pilot=Art.plate(mount,"",Vector3(0,0.50,0.34),0.10,GREEN)

func dress_gate(gate: StaticBody3D,stage: int) -> void:
 var here:=Vector3(gate.position.x,0,gate.position.z)
 for side in [-1,1]:
  Art.block(self,here+Vector3(side*2.08,3.0,0.10),Vector3(0.23,6.0,0.51),METAL)
  Art.block(self,here+Vector3(side*2.08,0.30,0.382),Vector3(0.20,0.40,0.03),AMBER)
 Art.block(self,here+Vector3(0,3.17,0.10),Vector3(4.43,0.34,0.51),METAL)
 var sign:=label_mount(self,here+Vector3(0,2.89,0.411),2.91,0.53)
 sign.pixel_size=0.00218
 sign.set_meta("stage",stage)
 gate_plates.append(sign)
 gate_lamps.append(Art.marker(self,here+Vector3(-1.74,2.99,0.432),Vector3(0.16,0.12,0.028),DIM))
 (gate.get_child(0) as MeshInstance3D).material_override=Art.matte(CHARCOAL)
 for y in [-1.11,-0.54,0.03,0.60,1.14]:
  Art.block(gate,Vector3(0,y,0.159),Vector3(3.91,0.043,0.028),METAL)
 Art.block(gate,Vector3(0,-0.79,0.165),Vector3(1.21,0.12,0.03),AMBER)

func dress_first_station(station: Node3D) -> void:
 (station.get_child(0) as MeshInstance3D).hide()
 (station.get_child(2) as Label3D).hide()
 Art.block(station,Vector3(0,-0.59,0),Vector3(0.79,0.20,0.66),CHARCOAL)
 Art.block(station,Vector3(0,-0.15,-0.19),Vector3(0.47,0.94,0.25),METAL)
 Art.block(station,Vector3(0,0.39,-0.29),Vector3(0.88,0.91,0.15),CHARCOAL)
 var model:=Terminal.instantiate() as Node3D
 station.add_child(model)
 model.position=Vector3(0,-0.29,0)
 var marking:=model.find_child("A-04 marking",true,false) as Node3D
 if is_instance_valid(marking):
  marking.hide()
 research_label=label_mount(station,Vector3(0,0.79,0.332),1.64,0.38)
 research_label.pixel_size=0.00176
 research_lamp=Art.marker(station,Vector3(0,0.579,0.383),Vector3(0.22,0.041,0.027),DIM)

func set_gate_state(stage: int,text: String,color: Color) -> void:
 gate_plates[stage].text=text
 tint(gate_lamps[stage],color)

func set_pickup_state(text: String,pending: bool) -> void:
 pickup_label.text=text
 pickup_light.visible=pending
 tint(pickup_lamp,BLUE if pending else DIM)

func set_research_state(text: String,ready: bool) -> void:
 research_label.text=text
 tint(research_lamp,GREEN if ready else AMBER)

func tint(material: StandardMaterial3D,color: Color) -> void:
 material.albedo_color=color
 material.emission=color
